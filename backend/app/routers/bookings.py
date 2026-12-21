from datetime import date, datetime, timedelta
from collections import defaultdict

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import (
    Booking, BookingStatus, BookingType, Dispute, FixedRoute, Hotel, PaymentMethod, PromoCode,
    RideRequest, Role, Room, Status, TourPackage, User, Vehicle, utcnow,
)
from ..schemas import BookingIn, CheckInIn, DisputeIn, ProofIn
from ..security import current_user, require_roles
from ..services import commission_for
from ..utils import booking_code, get_or_404, notify, to_dict
from .hotels import ACTIVE, room_available, stay_price

router = APIRouter(prefix="/api", tags=["bookings"])
partner_only = require_roles(Role.host, Role.driver, Role.guide)


def booking_title(db: Session, b: Booking) -> str:
    if b.type == BookingType.hotel and b.hotel_id:
        h, r = db.get(Hotel, b.hotel_id), db.get(Room, b.room_id)
        return f"{h.name} · {r.name}" if h and r else "Hotel stay"
    if b.type == BookingType.ride:
        if b.fixed_route_id:
            fr = db.get(FixedRoute, b.fixed_route_id)
            return f"{fr.from_name} → {fr.to_name}" if fr else "Ride"
        if b.ride_request_id:
            rr = db.get(RideRequest, b.ride_request_id)
            return f"{rr.pickup_name} → {rr.drop_name}" if rr else "Ride"
    if b.type == BookingType.tour and b.tour_id:
        t = db.get(TourPackage, b.tour_id)
        return t.title if t else "Tour"
    if b.type == BookingType.rental and b.vehicle_id:
        v = db.get(Vehicle, b.vehicle_id)
        return f"Rent {v.make_model}" if v else "Car rental"
    return "Booking"


def rental_overlaps(db: Session, vehicle_id: int, start: date, end: date) -> bool:
    """True when the vehicle is already rented for any day in [start, end]."""
    return db.scalar(select(Booking.id).where(
        Booking.vehicle_id == vehicle_id, Booking.type == BookingType.rental,
        Booking.status.in_((BookingStatus.pending, BookingStatus.confirmed, BookingStatus.checked_in)),
        Booking.start_date <= end, Booking.end_date >= start).limit(1)) is not None


def _offer_discount(db: Session, offer_id: int | None, target_type: str, target_id: int, amount: float) -> tuple[float, int | None]:
    """Use the chosen offer, or the best active offer on this listing."""
    from ..models import Offer
    today = date.today()
    stmt = select(Offer).where(Offer.target_type == target_type, Offer.target_id == target_id,
                               Offer.is_active.is_(True), Offer.discount_percent > 0)
    if offer_id:
        stmt = select(Offer).where(Offer.id == offer_id, Offer.is_active.is_(True))
    best, best_id = 0.0, None
    for o in db.scalars(stmt):
        if (o.valid_from and o.valid_from > today) or (o.valid_to and o.valid_to < today):
            continue
        if o.target_type != "general" and (o.target_type != target_type or o.target_id != target_id):
            continue
        d = round(amount * o.discount_percent / 100, 2)
        if d > best:
            best, best_id = d, o.id
    if offer_id and best_id is None:
        raise HTTPException(400, "Offer is not valid for this booking")
    return best, best_id


def booking_out(db: Session, b: Booking) -> dict:
    partner = db.get(User, b.partner_id)
    guest = db.get(User, b.user_id)
    active = b.status in (BookingStatus.pending, BookingStatus.confirmed, BookingStatus.checked_in)
    return {**to_dict(b), "title": booking_title(db, b),
            "partner_name": partner.full_name if partner else None,
            "partner_phone": partner.phone if partner and b.status in (BookingStatus.confirmed, BookingStatus.checked_in) else None,
            # the host / driver / guide needs to know who booked and how to reach them
            "guest_name": guest.full_name if guest else None,
            "guest_phone": guest.phone if guest and active else None,
            "total": round(b.amount - b.discount, 2)}


def _apply_promo(db: Session, code: str | None, amount: float) -> float:
    if not code:
        return 0.0
    p = db.scalar(select(PromoCode).where(PromoCode.code == code.upper(), PromoCode.is_active.is_(True)))
    if not p or (p.valid_until and p.valid_until < date.today()):
        raise HTTPException(400, "Promo code is invalid or expired")
    disc = amount * p.percent_off / 100
    if p.max_discount:
        disc = min(disc, p.max_discount)
    return round(disc, 2)


@router.get("/promo/{code}")
def check_promo(code: str, db: Session = Depends(get_db)):
    p = db.scalar(select(PromoCode).where(PromoCode.code == code.upper(), PromoCode.is_active.is_(True)))
    if not p or (p.valid_until and p.valid_until < date.today()):
        raise HTTPException(404, "Promo code is invalid or expired")
    return {"code": p.code, "percent_off": p.percent_off, "max_discount": p.max_discount}


@router.post("/bookings", status_code=201)
def create_booking(data: BookingIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    # Offline queue retries send the same client_ref: return the booking already made.
    if data.client_ref:
        existing = db.scalar(select(Booking).where(Booking.client_ref == data.client_ref))
        if existing:
            if existing.user_id != user.id:
                raise HTTPException(400, "client_ref already used")
            return booking_out(db, existing)

    b = Booking(code=booking_code(), type=BookingType(data.type), user_id=user.id, guests=data.guests,
                payment_method=PaymentMethod(data.payment_method), notes=data.notes,
                client_ref=data.client_ref, promo_code=data.promo_code.upper() if data.promo_code else None)

    if data.type == "hotel":
        if not (data.room_id and data.check_in and data.check_out):
            raise HTTPException(400, "room_id, check_in and check_out are required")
        if data.check_in < date.today():
            raise HTTPException(400, "check_in is in the past")
        room = get_or_404(db, Room, data.room_id)
        hotel = get_or_404(db, Hotel, room.hotel_id)
        if hotel.approval != Status.approved:
            raise HTTPException(400, "Hotel is not open for booking")
        if room.capacity * data.rooms_count < data.guests:
            raise HTTPException(400, f"{data.rooms_count} room(s) fit {room.capacity * data.rooms_count} guests")
        if room_available(db, room, data.check_in, data.check_out) < data.rooms_count:
            raise HTTPException(409, "Not enough rooms free for those dates")
        b.hotel_id, b.room_id, b.rooms_count = hotel.id, room.id, data.rooms_count
        b.check_in, b.check_out, b.partner_id = data.check_in, data.check_out, hotel.owner_id
        b.amount = stay_price(room, data.check_in, data.check_out) * data.rooms_count
        if data.extras:  # meal plans / extra services, priced per stay as listed by the host
            menu = {x.get("name"): float(x.get("price") or 0) for x in (hotel.meal_plans or []) + (hotel.extra_services or [])}
            unknown = [e for e in data.extras if e not in menu]
            if unknown:
                raise HTTPException(400, f"Unknown extras: {', '.join(unknown)}")
            b.extras = [{"name": e, "price": menu[e]} for e in data.extras]
            b.amount += sum(menu[e] for e in data.extras)

    elif data.type == "ride":
        if not data.fixed_route_id:
            raise HTTPException(400, "fixed_route_id is required (fare-offer rides are booked by accepting an offer)")
        fr = get_or_404(db, FixedRoute, data.fixed_route_id)
        v = db.get(Vehicle, fr.vehicle_id)
        if v and data.guests > v.seats:
            raise HTTPException(400, f"Vehicle has {v.seats} seats")
        b.fixed_route_id, b.partner_id, b.amount = fr.id, fr.driver_id, fr.fare
        b.start_date = data.start_date

    elif data.type == "rental":
        if not (data.vehicle_id and data.start_date and data.end_date):
            raise HTTPException(400, "vehicle_id, start_date and end_date are required")
        if data.start_date < date.today() or data.end_date < data.start_date:
            raise HTTPException(400, "Check the rental dates")
        v = get_or_404(db, Vehicle, data.vehicle_id)
        if v.approval != Status.approved or v.is_deleted or not v.rent_per_day:
            raise HTTPException(400, "This vehicle is not for rent")
        if data.guests > v.seats:
            raise HTTPException(400, f"Vehicle has {v.seats} seats")
        if rental_overlaps(db, v.id, data.start_date, data.end_date):
            raise HTTPException(409, "Vehicle is already booked on those dates")
        days = (data.end_date - data.start_date).days + 1
        b.vehicle_id, b.partner_id, b.start_date, b.end_date = v.id, v.driver_id, data.start_date, data.end_date
        b.amount = v.rent_per_day * days

    else:  # tour
        if not (data.tour_id and data.start_date):
            raise HTTPException(400, "tour_id and start_date are required")
        t = get_or_404(db, TourPackage, data.tour_id)
        if t.approval != Status.approved:
            raise HTTPException(400, "Tour is not open for booking")
        if data.guests > t.max_group:
            raise HTTPException(400, f"Max group is {t.max_group}")
        b.tour_id, b.partner_id, b.start_date = t.id, t.guide_id, data.start_date
        b.amount = t.price_per_person * data.guests

    if b.partner_id == user.id:
        raise HTTPException(400, "You can't book your own listing")
    promo = _apply_promo(db, data.promo_code, b.amount)
    target = {"hotel": ("hotel", b.hotel_id), "tour": ("tour", b.tour_id), "rental": ("vehicle", b.vehicle_id),
              "ride": ("vehicle", db.get(FixedRoute, b.fixed_route_id).vehicle_id if b.fixed_route_id else None)}[data.type]
    offer, offer_id = _offer_discount(db, data.offer_id, target[0], target[1] or 0, b.amount)
    # best single deal wins (promo code or offer), never both
    if offer > promo:
        b.discount, b.offer_id = offer, offer_id
    else:
        b.discount = promo
    b.commission = commission_for(b.amount - b.discount)
    db.add(b)
    db.commit()
    notify(db, b.partner_id, "New booking request", f"{user.full_name}: {booking_title(db, b)}", {"booking_id": b.id})
    db.commit()
    return booking_out(db, b)


@router.get("/bookings/mine")
def my_bookings(user: User = Depends(current_user), db: Session = Depends(get_db)):
    stmt = select(Booking).where(Booking.user_id == user.id).order_by(Booking.created_at.desc())
    return [booking_out(db, b) for b in db.scalars(stmt)]


@router.get("/bookings/partner")
def partner_bookings(status: str | None = None, user: User = Depends(partner_only), db: Session = Depends(get_db)):
    stmt = select(Booking).where(Booking.partner_id == user.id)
    if status:
        stmt = stmt.where(Booking.status == BookingStatus(status))
    return [booking_out(db, b) for b in db.scalars(stmt.order_by(Booking.created_at.desc()))]


def _get_for(db: Session, booking_id: int, user: User) -> Booking:
    b = get_or_404(db, Booking, booking_id)
    if user.id not in (b.user_id, b.partner_id) and user.role not in (Role.admin, Role.support):
        raise HTTPException(403, "Not your booking")
    return b


@router.get("/bookings/{booking_id}")
def booking_detail(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    return booking_out(db, _get_for(db, booking_id, user))


def _set_status(db: Session, b: Booking, new: BookingStatus, notify_id: int, title: str):
    b.status = new
    db.commit()
    notify(db, notify_id, title, booking_title(db, b), {"booking_id": b.id, "status": new.value})
    db.commit()


@router.post("/bookings/{booking_id}/cancel")
def cancel(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _get_for(db, booking_id, user)
    if b.status not in (BookingStatus.pending, BookingStatus.confirmed):
        raise HTTPException(400, f"Can't cancel a {b.status.value} booking")
    free = True
    if b.type == BookingType.hotel and b.status == BookingStatus.confirmed and user.id == b.user_id:
        h = db.get(Hotel, b.hotel_id)
        deadline = datetime.combine(b.check_in, datetime.min.time()) + timedelta(hours=14) - timedelta(hours=h.free_cancellation_hours)
        free = utcnow() <= deadline
    if b.payment_status == "paid":
        b.payment_status = "refund_pending" if free else "paid"
    other = b.partner_id if user.id == b.user_id else b.user_id
    _set_status(db, b, BookingStatus.cancelled, other, "Booking cancelled")
    return {**booking_out(db, b), "free_cancellation": free}


def _partner_action(db: Session, booking_id: int, user: User, allowed_from: tuple, new: BookingStatus, title: str):
    b = _get_for(db, booking_id, user)
    if user.id != b.partner_id and user.role != Role.admin:
        raise HTTPException(403, "Only the host/driver/guide can do this")
    if b.status not in allowed_from:
        raise HTTPException(400, f"Booking is {b.status.value}")
    _set_status(db, b, new, b.user_id, title)
    return b


@router.post("/bookings/{booking_id}/confirm")
def confirm(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _partner_action(db, booking_id, user, (BookingStatus.pending,), BookingStatus.confirmed, "Booking confirmed 🎉")
    return booking_out(db, b)


@router.post("/bookings/{booking_id}/reject")
def reject(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _partner_action(db, booking_id, user, (BookingStatus.pending,), BookingStatus.rejected, "Booking declined")
    return booking_out(db, b)


@router.post("/bookings/{booking_id}/complete")
def complete(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _partner_action(db, booking_id, user, (BookingStatus.confirmed, BookingStatus.checked_in),
                        BookingStatus.completed, "Trip completed. Leave a review?")
    traveler = db.get(User, b.user_id)
    traveler.loyalty_points += int((b.amount - b.discount) // 100)
    if b.payment_method == PaymentMethod.cash:
        b.payment_status = "paid"
    db.commit()
    return booking_out(db, b)


@router.post("/bookings/check-in")
def check_in(data: CheckInIn, user: User = Depends(partner_only), db: Session = Depends(get_db)):
    """Host/driver/guide scans the traveler's QR (it holds the booking code)."""
    b = db.scalar(select(Booking).where(Booking.code == data.code.strip().upper()))
    if not b:
        raise HTTPException(404, "Booking code not found")
    if b.partner_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "This booking is not with you")
    if b.status != BookingStatus.confirmed:
        raise HTTPException(400, f"Booking is {b.status.value}")
    _set_status(db, b, BookingStatus.checked_in, b.user_id, "Checked in. Enjoy your stay!")
    return booking_out(db, b)


@router.post("/bookings/{booking_id}/payment-proof")
def payment_proof(booking_id: int, data: ProofIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _get_for(db, booking_id, user)
    if user.id != b.user_id:
        raise HTTPException(403, "Only the traveler uploads payment proof")
    b.payment_proof_url, b.payment_status = data.url, "proof_uploaded"
    db.commit()
    notify(db, b.partner_id, "Payment receipt uploaded", booking_title(db, b), {"booking_id": b.id})
    db.commit()
    return booking_out(db, b)


@router.post("/bookings/{booking_id}/mark-paid")
def mark_paid(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _get_for(db, booking_id, user)
    if user.id != b.partner_id and user.role not in (Role.admin, Role.support):
        raise HTTPException(403, "Only the receiver confirms payment")
    b.payment_status = "paid"
    db.commit()
    return booking_out(db, b)


@router.post("/disputes", status_code=201)
def open_dispute(data: DisputeIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _get_for(db, data.booking_id, user)
    if not data.reason.strip():
        raise HTTPException(400, "Tell us what went wrong")
    if db.scalar(select(Dispute).where(Dispute.booking_id == b.id, Dispute.raised_by_id == user.id,
                                       Dispute.status == "open")):
        raise HTTPException(400, "You already reported a problem with this booking")
    d = Dispute(booking_id=b.id, raised_by_id=user.id, reason=data.reason.strip())
    db.add(d)
    db.commit()
    return to_dict(d)


@router.get("/bookings/{booking_id}/disputes")
def booking_disputes(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Problems reported on this booking and how support answered."""
    b = _get_for(db, booking_id, user)
    return [to_dict(d) for d in db.scalars(select(Dispute).where(Dispute.booking_id == b.id)
                                           .order_by(Dispute.created_at.desc()))]


@router.get("/partner/earnings")
def earnings(user: User = Depends(partner_only), db: Session = Depends(get_db)):
    done = db.scalars(select(Booking).where(
        Booking.partner_id == user.id,
        Booking.status.in_((BookingStatus.completed, BookingStatus.checked_in, BookingStatus.confirmed)))).all()
    by_month = defaultdict(float)
    gross = commission = 0.0
    for b in done:
        net_amount = b.amount - b.discount
        gross += net_amount
        commission += b.commission
        by_month[b.created_at.strftime("%Y-%m")] += net_amount - b.commission
    return {"total_bookings": len(done), "gross": round(gross, 2), "commission": round(commission, 2),
            "net": round(gross - commission, 2),
            "by_month": [{"month": m, "net": round(v, 2)} for m, v in sorted(by_month.items())]}
