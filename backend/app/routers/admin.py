"""Admin & support panel API (use it from Flutter Web, React, or the built-in Swagger UI at /docs)."""
import csv
import io
from collections import Counter, defaultdict
from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import StreamingResponse
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from ..config import settings
from ..database import get_db
from ..models import (
    Booking, BookingStatus, Dispute, Event, Payout, Guide, Hotel, Notification, Place, PlacePost, PromoCode,
    Region, Review, RoadStatus, Role, SOSAlert, SearchLog, Status, TourPackage, Trek, User, Vehicle, utcnow,
)
from ..schemas import (
    BadgesIn, BroadcastIn, DecisionIn, DisputeResolveIn, EventIn, GuideIn, PayoutIn, PlaceIn, PromoIn, RegionIn,
    RoadReportIn, TrekIn, UserAdminUpdate,
)
from ..security import admin_only, staff_only
from ..utils import get_or_404, notify, to_dict

router = APIRouter(prefix="/api/admin", tags=["admin"])


# ------------------------------------------------ dashboard & analytics
@router.get("/dashboard")
def dashboard(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    today = date.today()
    start = utcnow().replace(hour=0, minute=0, second=0, microsecond=0)
    count = lambda stmt: db.scalar(stmt) or 0
    revenue = db.scalar(select(func.sum(Booking.commission)).where(
        Booking.status.in_((BookingStatus.completed, BookingStatus.checked_in, BookingStatus.confirmed)))) or 0
    top_places = db.execute(select(SearchLog.query, func.count()).group_by(SearchLog.query)
                            .order_by(func.count().desc()).limit(5)).all()
    return {
        "date": today.isoformat(),
        "bookings_today": count(select(func.count()).select_from(Booking).where(Booking.created_at >= start)),
        "bookings_total": count(select(func.count()).select_from(Booking)),
        "commission_revenue": round(revenue, 2),
        "users": count(select(func.count()).select_from(User)),
        "active_users_7d": count(select(func.count(func.distinct(Booking.user_id))).where(
            Booking.created_at >= utcnow() - timedelta(days=7))),
        "pending_hotels": count(select(func.count()).select_from(Hotel).where(Hotel.approval == Status.pending)),
        "pending_vehicles": count(select(func.count()).select_from(Vehicle).where(Vehicle.approval == Status.pending)),
        "pending_tours": count(select(func.count()).select_from(TourPackage).where(TourPackage.approval == Status.pending)),
        "pending_partners": count(select(func.count()).select_from(User).where(User.verification == Status.pending)),
        "pending_road_reports": count(select(func.count()).select_from(RoadStatus).where(RoadStatus.approval == Status.pending)),
        "pending_places": count(select(func.count()).select_from(Place).where(Place.approval == Status.pending)),
        "pending_posts": count(select(func.count()).select_from(PlacePost).where(PlacePost.approval == Status.pending)),
        "open_disputes": count(select(func.count()).select_from(Dispute).where(Dispute.status == "open")),
        "open_sos": count(select(func.count()).select_from(SOSAlert).where(SOSAlert.status == "open")),
        "top_searches": [{"query": q, "count": n} for q, n in top_places],
    }


@router.get("/analytics")
def analytics(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    """Busiest months and cities to plan pricing and marketing."""
    by_month, by_type, by_city = defaultdict(lambda: {"bookings": 0, "gross": 0.0}), Counter(), Counter()
    today = utcnow().date()
    first_day = today - timedelta(days=29)
    by_day = {(first_day + timedelta(days=i)).isoformat(): {"bookings": 0, "gross": 0.0} for i in range(30)}
    for b in db.scalars(select(Booking).where(Booking.status != BookingStatus.rejected)):
        m = b.created_at.strftime("%Y-%m")
        by_month[m]["bookings"] += 1
        by_month[m]["gross"] += b.amount - b.discount
        d = b.created_at.date().isoformat()
        if d in by_day:
            by_day[d]["bookings"] += 1
            by_day[d]["gross"] += b.amount - b.discount
        by_type[b.type.value] += 1
        if b.hotel_id:
            h = db.get(Hotel, b.hotel_id)
            if h and h.city:
                by_city[h.city] += 1
    return {"by_month": [{"month": k, **v} for k, v in sorted(by_month.items())],
            "by_day": [{"day": k, **v} for k, v in by_day.items()],
            "by_type": dict(by_type), "top_cities": by_city.most_common(10)}


# ------------------------------------------------ users
@router.get("/users")
def users(q: str | None = None, role: str | None = None, verification: str | None = None,
          _: User = Depends(staff_only), db: Session = Depends(get_db)):
    stmt = select(User).order_by(User.created_at.desc())
    if q:
        stmt = stmt.where(User.full_name.ilike(f"%{q}%") | User.email.ilike(f"%{q}%") | User.phone.ilike(f"%{q}%"))
    if role:
        stmt = stmt.where(User.role == Role(role))
    if verification:
        stmt = stmt.where(User.verification == Status(verification))
    return [to_dict(u) for u in db.scalars(stmt.limit(500))]


@router.patch("/users/{user_id}")
def update_user(user_id: int, data: UserAdminUpdate, admin: User = Depends(admin_only), db: Session = Depends(get_db)):
    u = get_or_404(db, User, user_id)
    if u.id == admin.id and data.is_active is False:
        raise HTTPException(400, "You can't block yourself")
    vals = data.model_dump(exclude_unset=True)
    if "role" in vals:
        u.role = Role(vals["role"])
    if "verification" in vals:
        u.verification = Status(vals["verification"])
        if u.verification == Status.approved and "verified" not in (u.badges or []):
            u.badges = (u.badges or []) + ["verified"]
        notify(db, u.id, "Account " + vals["verification"], "Your partner account was " + vals["verification"])
    if "is_active" in vals:
        u.is_active = vals["is_active"]
    db.commit()
    return to_dict(u)


@router.put("/users/{user_id}/badges")
def set_user_badges(user_id: int, data: BadgesIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    u = get_or_404(db, User, user_id)
    u.badges = data.badges
    db.commit()
    return to_dict(u)


# ------------------------------------------------ approvals
APPROVABLE = {"hotels": Hotel, "vehicles": Vehicle, "tours": TourPackage, "roads": RoadStatus, "posts": PlacePost, "places": Place}


@router.get("/pending/{kind}")
def pending(kind: str, _: User = Depends(staff_only), db: Session = Depends(get_db)):
    model = APPROVABLE.get(kind)
    if not model:
        raise HTTPException(404, f"Use one of {list(APPROVABLE)}")
    return [to_dict(x) for x in db.scalars(select(model).where(model.approval == Status.pending))]


@router.post("/approve/{kind}/{item_id}")
def decide(kind: str, item_id: int, data: DecisionIn, _: User = Depends(staff_only), db: Session = Depends(get_db)):
    model = APPROVABLE.get(kind)
    if not model:
        raise HTTPException(404, f"Use one of {list(APPROVABLE)}")
    obj = get_or_404(db, model, item_id)
    obj.approval = Status(data.status)
    owner = getattr(obj, "owner_id", None) or getattr(obj, "driver_id", None) or getattr(obj, "guide_id", None) \
        or getattr(obj, "user_id", None) or getattr(obj, "reported_by_id", None)
    if owner:
        notify(db, owner, f"Your {kind[:-1]} was {data.status}", getattr(obj, "name", None)
               or getattr(obj, "title", None) or getattr(obj, "make_model", None) or getattr(obj, "road_name", "") or "")
    if kind == "roads" and data.status == "approved" and obj.status in ("closed", "landslide", "snow"):
        notify(db, None, f"⚠️ {obj.road_name}: {obj.status}", obj.note or "Plan another route.")
    db.commit()
    return to_dict(obj)


@router.put("/hotels/{hotel_id}/feature")
def feature_hotel(hotel_id: int, featured: bool = True, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    h = get_or_404(db, Hotel, hotel_id)
    h.is_featured = featured
    db.commit()
    return to_dict(h)


@router.put("/{kind}/{item_id}/badges")
def set_badges(kind: str, item_id: int, data: BadgesIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    model = {"hotels": Hotel, "tours": TourPackage}.get(kind)
    if not model:
        raise HTTPException(404, "Use hotels or tours")
    obj = get_or_404(db, model, item_id)
    obj.badges = data.badges
    db.commit()
    return to_dict(obj)


# ------------------------------------------------ bookings, disputes, sos
@router.get("/bookings")
def all_bookings(status: str | None = None, _: User = Depends(staff_only), db: Session = Depends(get_db)):
    stmt = select(Booking).order_by(Booking.created_at.desc())
    if status:
        stmt = stmt.where(Booking.status == BookingStatus(status))
    from .bookings import booking_out
    return [booking_out(db, b) for b in db.scalars(stmt.limit(500))]


@router.get("/disputes")
def disputes(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    out = []
    for d in db.scalars(select(Dispute).order_by(Dispute.created_at.desc())):
        b, u = db.get(Booking, d.booking_id), db.get(User, d.raised_by_id)
        out.append({**to_dict(d), "booking_code": b.code if b else None, "booking_amount": (b.amount - b.discount) if b else None,
                    "raised_by_name": u.full_name if u else None})
    return out


@router.post("/disputes/{dispute_id}/resolve")
def resolve_dispute(dispute_id: int, data: DisputeResolveIn, _: User = Depends(staff_only), db: Session = Depends(get_db)):
    d = get_or_404(db, Dispute, dispute_id)
    d.status, d.resolution = data.status, data.resolution
    b = db.get(Booking, d.booking_id)
    if data.status == "refunded":
        b.status, b.payment_status = BookingStatus.cancelled, "refunded"
    for uid in (b.user_id, b.partner_id):
        notify(db, uid, f"Dispute {data.status}", data.resolution, {"booking_id": b.id})
    db.commit()
    return to_dict(d)


@router.get("/sos")
def sos_list(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    rows = db.execute(select(SOSAlert, User).join(User, User.id == SOSAlert.user_id).order_by(SOSAlert.created_at.desc()))
    return [{**to_dict(a), "user_name": u.full_name, "phone": u.phone, "emergency_contact": u.emergency_contact}
            for a, u in rows]


@router.post("/sos/{alert_id}/handled")
def sos_handled(alert_id: int, _: User = Depends(staff_only), db: Session = Depends(get_db)):
    a = db.get(SOSAlert, alert_id)
    if not a:
        raise HTTPException(404, "Not found")
    a.status = "handled"
    db.commit()
    return to_dict(a)


# ------------------------------------------------ content CRUD (places, regions, treks, roads, guides, events)
def _crud(model, schema, name: str):
    @router.post(f"/{name}", status_code=201, name=f"create_{name}")
    def create(data: schema, _: User = Depends(admin_only), db: Session = Depends(get_db)):
        obj = model(**data.model_dump())
        if model is RoadStatus:
            obj.approval = Status.approved
        db.add(obj)
        db.commit()
        return to_dict(obj)

    @router.patch(f"/{name}/{{item_id}}", name=f"update_{name}")
    def update(item_id: int, data: schema, _: User = Depends(admin_only), db: Session = Depends(get_db)):
        obj = get_or_404(db, model, item_id)
        for k, v in data.model_dump(exclude_unset=True).items():
            setattr(obj, k, v)
        db.commit()
        return to_dict(obj)

    @router.delete(f"/{name}/{{item_id}}", status_code=204, name=f"delete_{name}")
    def delete(item_id: int, _: User = Depends(admin_only), db: Session = Depends(get_db)):
        obj = get_or_404(db, model, item_id)
        if hasattr(obj, "is_deleted"):
            obj.is_deleted = True  # soft delete so offline apps learn about it in /api/sync
        else:
            db.delete(obj)
        db.commit()


_crud(Place, PlaceIn, "places")
_crud(Region, RegionIn, "regions")
_crud(Trek, TrekIn, "treks")
_crud(RoadStatus, RoadReportIn, "roads")
_crud(Guide, GuideIn, "guides")
_crud(Event, EventIn, "events")


# ------------------------------------------------ promo codes & notifications & settings
@router.get("/promo")
def promos(_: User = Depends(admin_only), db: Session = Depends(get_db)):
    return [to_dict(p) for p in db.scalars(select(PromoCode))]


@router.post("/promo", status_code=201)
def create_promo(data: PromoIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    if db.scalar(select(PromoCode).where(PromoCode.code == data.code.upper())):
        raise HTTPException(400, "Code exists")
    p = PromoCode(**{**data.model_dump(), "code": data.code.upper()})
    db.add(p)
    db.commit()
    return to_dict(p)


@router.post("/notify")
def broadcast(data: BroadcastIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    if data.user_id:
        notify(db, data.user_id, data.title, data.body)
        sent = 1
    elif data.role:
        ids = db.scalars(select(User.id).where(User.role == Role(data.role))).all()
        for i in ids:
            notify(db, i, data.title, data.body)
        sent = len(ids)
    else:
        notify(db, None, data.title, data.body)
        sent = db.scalar(select(func.count()).select_from(User))
    db.commit()
    return {"sent_to": sent}


@router.get("/settings")
def get_settings(_: User = Depends(admin_only)):
    return {"commission_percent": settings.COMMISSION_PERCENT}


@router.put("/settings")
def put_settings(commission_percent: float, _: User = Depends(admin_only)):
    """Runtime change; put it in .env too so it survives restarts."""
    if not 0 <= commission_percent <= 50:
        raise HTTPException(400, "0 to 50")
    settings.COMMISSION_PERCENT = commission_percent
    return {"commission_percent": settings.COMMISSION_PERCENT}


# ------------------------------------------------ reports (CSV opens in Excel)
@router.get("/reports/bookings.csv")
def bookings_csv(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    buf = io.StringIO()
    w = csv.writer(buf)
    w.writerow(["id", "code", "type", "status", "user_id", "partner_id", "amount", "discount", "commission",
                "payment_method", "payment_status", "created_at"])
    for b in db.scalars(select(Booking).order_by(Booking.created_at)):
        w.writerow([b.id, b.code, b.type.value, b.status.value, b.user_id, b.partner_id, b.amount, b.discount,
                    b.commission, b.payment_method.value, b.payment_status, b.created_at.isoformat()])
    buf.seek(0)
    return StreamingResponse(iter([buf.getvalue()]), media_type="text/csv",
                             headers={"Content-Disposition": "attachment; filename=bookings.csv"})


@router.get("/reports/payouts")
def payouts(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    """What you owe each partner for completed bookings not yet paid out (see POST /payouts/{partner_id}/paid)."""
    out = defaultdict(lambda: {"bookings": 0, "gross": 0.0, "commission": 0.0})
    for b in _unpaid_completed(db):
        o = out[b.partner_id]
        o["bookings"] += 1
        o["gross"] += b.amount - b.discount
        o["commission"] += b.commission
    rows = []
    for pid, o in out.items():
        u = db.get(User, pid)
        rows.append({"partner_id": pid, "name": u.full_name, "payout_account": u.payout_account, **o,
                     "net": round(o["gross"] - o["commission"], 2)})
    return rows


def _unpaid_completed(db: Session, partner_id: int | None = None) -> list[Booking]:
    paid: set[int] = set()
    for p in db.scalars(select(Payout)):
        paid.update(p.booking_ids or [])
    stmt = select(Booking).where(Booking.status == BookingStatus.completed)
    if partner_id is not None:
        stmt = stmt.where(Booking.partner_id == partner_id)
    return [b for b in db.scalars(stmt) if b.id not in paid]


@router.post("/payouts/{partner_id}/paid", status_code=201)
def mark_payout_paid(partner_id: int, data: PayoutIn | None = None, _: User = Depends(admin_only),
                     db: Session = Depends(get_db)):
    """Record that every completed, not-yet-paid booking of this partner has been paid out."""
    get_or_404(db, User, partner_id)
    todo = _unpaid_completed(db, partner_id)
    if not todo:
        raise HTTPException(400, "Nothing owed to this partner")
    amount = round(sum(b.amount - b.discount - b.commission for b in todo), 2)
    p = Payout(partner_id=partner_id, amount=amount, booking_ids=[b.id for b in todo], note=(data.note if data else None))
    db.add(p)
    notify(db, partner_id, "Payout sent", f"Rs {amount:,.0f} for {len(todo)} booking(s)", {"payout": True})
    db.commit()
    return to_dict(p)


@router.get("/payouts")
def payout_history(_: User = Depends(staff_only), db: Session = Depends(get_db)):
    rows = db.execute(select(Payout, User.full_name).join(User, User.id == Payout.partner_id)
                      .order_by(Payout.created_at.desc()).limit(200))
    return [{**to_dict(p), "name": n} for p, n in rows]


# ------------------------------------------------ full management of listings (owner / admin of the app)
from ..models import FixedRoute, Offer, Room  # noqa: E402
from ..schemas import (  # noqa: E402
    AdminHotelIn, AdminTourIn, AdminUserIn, AdminVehicleIn, FixedRouteIn, HotelUpdate, PlaceUpdate, RoomIn,
    RoomUpdate, TourUpdate, VehicleUpdate,
)
from ..security import hash_password  # noqa: E402
from ..utils import referral_code  # noqa: E402

MANAGED = {"hotels": Hotel, "vehicles": Vehicle, "tours": TourPackage, "places": Place, "routes": FixedRoute,
           "offers": Offer, "rooms": Room}


@router.get("/list/{kind}")
def list_all(kind: str, q: str | None = None, status: str | None = None, include_deleted: bool = False,
             _: User = Depends(staff_only), db: Session = Depends(get_db)):
    """Every hotel / vehicle / tour / place / route / offer / room, including pending and rejected."""
    model = MANAGED.get(kind)
    if not model:
        raise HTTPException(404, f"Use one of {list(MANAGED)}")
    stmt = select(model).order_by(model.id.desc())
    if hasattr(model, "is_deleted") and not include_deleted:
        stmt = stmt.where(model.is_deleted.is_(False))
    if status and hasattr(model, "approval"):
        stmt = stmt.where(model.approval == Status(status))
    if q:
        col = next((getattr(model, c) for c in ("name", "title", "make_model", "from_name") if hasattr(model, c)), None)
        if col is not None:
            stmt = stmt.where(col.ilike(f"%{q}%"))
    return [to_dict(x) for x in db.scalars(stmt.limit(1000))]


@router.post("/hotels", status_code=201)
def admin_create_hotel(data: AdminHotelIn, admin: User = Depends(admin_only), db: Session = Depends(get_db)):
    vals = data.model_dump(exclude={"owner_id", "approved"})
    owner = data.owner_id or admin.id
    get_or_404(db, User, owner)
    h = Hotel(**vals, owner_id=owner, approval=Status.approved if data.approved else Status.pending)
    db.add(h)
    db.commit()
    return to_dict(h)


@router.patch("/hotels/{hotel_id}")
def admin_update_hotel(hotel_id: int, data: HotelUpdate, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    h = get_or_404(db, Hotel, hotel_id)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(h, k, v)
    db.commit()
    return to_dict(h)


@router.post("/hotels/{hotel_id}/rooms", status_code=201)
def admin_add_room(hotel_id: int, data: RoomIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    get_or_404(db, Hotel, hotel_id)
    r = Room(**data.model_dump(), hotel_id=hotel_id)
    db.add(r)
    db.commit()
    return to_dict(r)


@router.patch("/rooms/{room_id}")
def admin_update_room(room_id: int, data: RoomUpdate, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    r = get_or_404(db, Room, room_id)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(r, k, v)
    db.commit()
    return to_dict(r)


@router.post("/vehicles", status_code=201)
def admin_create_vehicle(data: AdminVehicleIn, admin: User = Depends(admin_only), db: Session = Depends(get_db)):
    owner = data.driver_id or admin.id
    get_or_404(db, User, owner)
    v = Vehicle(**data.model_dump(exclude={"driver_id", "approved"}), driver_id=owner,
                approval=Status.approved if data.approved else Status.pending)
    db.add(v)
    db.commit()
    return to_dict(v)


@router.patch("/vehicles/{vehicle_id}")
def admin_update_vehicle(vehicle_id: int, data: VehicleUpdate, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    v = get_or_404(db, Vehicle, vehicle_id)
    for k, val in data.model_dump(exclude_unset=True).items():
        setattr(v, k, val)
    db.commit()
    return to_dict(v)


@router.post("/fixed-routes", status_code=201)
def admin_create_route(data: FixedRouteIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    v = get_or_404(db, Vehicle, data.vehicle_id)
    r = FixedRoute(**data.model_dump(), driver_id=v.driver_id)
    db.add(r)
    db.commit()
    return to_dict(r)


@router.post("/tours", status_code=201)
def admin_create_tour(data: AdminTourIn, admin: User = Depends(admin_only), db: Session = Depends(get_db)):
    guide = data.guide_id or admin.id
    get_or_404(db, User, guide)
    t = TourPackage(**data.model_dump(exclude={"guide_id", "approved"}), guide_id=guide,
                    approval=Status.approved if data.approved else Status.pending)
    db.add(t)
    db.commit()
    return to_dict(t)


@router.patch("/tours/{tour_id}")
def admin_update_tour(tour_id: int, data: TourUpdate, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    t = get_or_404(db, TourPackage, tour_id)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(t, k, v)
    db.commit()
    return to_dict(t)


@router.patch("/places-edit/{place_id}")
def admin_update_place(place_id: int, data: PlaceUpdate, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    p = get_or_404(db, Place, place_id)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(p, k, v)
    db.commit()
    return to_dict(p)


@router.delete("/manage/{kind}/{item_id}", status_code=204)
def admin_delete(kind: str, item_id: int, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    """Delete any hotel / vehicle / tour / place / route / offer / room."""
    model = MANAGED.get(kind)
    if not model:
        raise HTTPException(404, f"Use one of {list(MANAGED)}")
    obj = get_or_404(db, model, item_id)
    if model is Offer:
        from .marketplace import remove_offer
        return remove_offer(db, obj)
    if model is Room:
        from ..models import Booking as _B
        if db.scalar(select(_B.id).where(_B.room_id == obj.id).limit(1)):
            obj.quantity = 0  # keep for old bookings, but nothing can be booked
            db.commit()
            return
    if hasattr(obj, "is_deleted"):
        obj.is_deleted = True  # soft delete keeps old bookings readable and syncs the removal to phones
    else:
        db.delete(obj)
    db.commit()


@router.post("/users", status_code=201)
def admin_create_user(data: AdminUserIn, _: User = Depends(admin_only), db: Session = Depends(get_db)):
    if not data.email and not data.phone:
        raise HTTPException(400, "Email or phone is required")
    if data.email and db.scalar(select(User).where(User.email == data.email.lower())):
        raise HTTPException(400, "Email already registered")
    if data.phone and db.scalar(select(User).where(User.phone == data.phone)):
        raise HTTPException(400, "Phone already registered")
    u = User(full_name=data.full_name, email=data.email.lower() if data.email else None, phone=data.phone,
             role=Role(data.role), password_hash=hash_password(data.password), referral_code=referral_code(db),
             verification=Status.approved)
    db.add(u)
    db.commit()
    return to_dict(u)


@router.delete("/users/{user_id}", status_code=204)
def admin_delete_user(user_id: int, admin: User = Depends(admin_only), db: Session = Depends(get_db)):
    """Blocks the account and hides its listings (bookings history is kept)."""
    u = get_or_404(db, User, user_id)
    if u.id == admin.id:
        raise HTTPException(400, "You can't delete yourself")
    u.is_active = False
    for model, col in ((Hotel, "owner_id"), (Vehicle, "driver_id"), (TourPackage, "guide_id")):
        for obj in db.scalars(select(model).where(getattr(model, col) == u.id)):
            obj.is_deleted = True
    db.commit()
