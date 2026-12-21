"""Traveler-added places, offers/deals, car rentals and partner vehicle editing."""
from datetime import date

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Hotel, Offer, Place, Role, Status, TourPackage, User, Vehicle
from ..schemas import OfferIn, OfferUpdate, PlaceSubmitIn, PlaceUpdate, VehicleUpdate
from ..security import current_user
from ..utils import get_or_404, haversine_km, notify, to_dict
from .bookings import rental_overlaps

router = APIRouter(prefix="/api", tags=["marketplace"])


# ------------------------------------------------ places added by travelers
@router.post("/places/submit", status_code=201)
def submit_place(data: PlaceSubmitIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Anyone signed in can add a place (name, photos, map pin). Admin approves it before others see it."""
    auto = user.role in (Role.admin, Role.support)
    p = Place(**data.model_dump(), submitted_by_id=user.id,
              approval=Status.approved if auto else Status.pending)
    db.add(p)
    db.commit()
    if not auto:
        for admin_id in db.scalars(select(User.id).where(User.role.in_((Role.admin, Role.support)))):
            notify(db, admin_id, "New place to review", f"{p.name} by {user.full_name}", {"place_id": p.id})
        db.commit()
    return to_dict(p)


@router.get("/places/mine")
def my_places(user: User = Depends(current_user), db: Session = Depends(get_db)):
    stmt = select(Place).where(Place.submitted_by_id == user.id, Place.is_deleted.is_(False)).order_by(Place.created_at.desc())
    return [to_dict(p) for p in db.scalars(stmt)]


def _own_place(db: Session, place_id: int, user: User) -> Place:
    p = get_or_404(db, Place, place_id)
    if p.submitted_by_id != user.id and user.role not in (Role.admin, Role.support):
        raise HTTPException(403, "Not your place")
    return p


@router.patch("/places/{place_id}")
def edit_place(place_id: int, data: PlaceUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)):
    p = _own_place(db, place_id, user)
    vals = data.model_dump(exclude_unset=True)
    if user.role not in (Role.admin, Role.support):
        vals.pop("is_featured", None)
        p.approval = Status.pending  # edits by travelers are re-checked
    for k, v in vals.items():
        setattr(p, k, v)
    db.commit()
    return to_dict(p)


@router.delete("/places/{place_id}", status_code=204)
def delete_place(place_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    p = _own_place(db, place_id, user)
    p.is_deleted = True
    db.commit()


# ------------------------------------------------ offers / deals
def _target_owner(db: Session, target_type: str, target_id: int | None) -> int | None:
    model = {"hotel": (Hotel, "owner_id"), "vehicle": (Vehicle, "driver_id"), "tour": (TourPackage, "guide_id")}.get(target_type)
    if not model:
        return None
    obj = get_or_404(db, model[0], target_id or 0)
    return getattr(obj, model[1])


def _offer_out(db: Session, o: Offer) -> dict:
    name = None
    if o.target_type == "hotel" and o.target_id:
        h = db.get(Hotel, o.target_id)
        name = h.name if h else None
    elif o.target_type == "vehicle" and o.target_id:
        v = db.get(Vehicle, o.target_id)
        name = v.make_model if v else None
    elif o.target_type == "tour" and o.target_id:
        t = db.get(TourPackage, o.target_id)
        name = t.title if t else None
    today = date.today()
    live = o.is_active and not (o.valid_from and o.valid_from > today) and not (o.valid_to and o.valid_to < today)
    return {**to_dict(o), "target_name": name, "is_live": live}


@router.get("/offers")
def offers(target_type: str | None = None, target_id: int | None = None, db: Session = Depends(get_db)):
    """Live deals for the Offers screen, or for one hotel / car / tour."""
    today = date.today()
    stmt = select(Offer).where(Offer.is_active.is_(True),
                               or_(Offer.valid_from.is_(None), Offer.valid_from <= today),
                               or_(Offer.valid_to.is_(None), Offer.valid_to >= today)).order_by(Offer.discount_percent.desc())
    if target_type:
        stmt = stmt.where(Offer.target_type == target_type)
    if target_id is not None:
        stmt = stmt.where(Offer.target_id == target_id)
    return [_offer_out(db, o) for o in db.scalars(stmt.limit(200))]


@router.get("/offers/mine")
def my_offers(user: User = Depends(current_user), db: Session = Depends(get_db)):
    stmt = select(Offer).order_by(Offer.created_at.desc())
    if user.role != Role.admin:
        stmt = stmt.where(Offer.owner_id == user.id)
    return [_offer_out(db, o) for o in db.scalars(stmt)]


@router.post("/offers", status_code=201)
def create_offer(data: OfferIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if data.target_type == "general":
        if user.role != Role.admin:
            raise HTTPException(403, "Only admin can post app-wide offers")
    else:
        if not data.target_id:
            raise HTTPException(400, "target_id is required")
        if _target_owner(db, data.target_type, data.target_id) != user.id and user.role != Role.admin:
            raise HTTPException(403, "You can only add offers to your own listings")
    if data.valid_from and data.valid_to and data.valid_to < data.valid_from:
        raise HTTPException(400, "valid_to is before valid_from")
    o = Offer(**data.model_dump(), owner_id=user.id)
    db.add(o)
    db.commit()
    return _offer_out(db, o)


def _own_offer(db: Session, offer_id: int, user: User) -> Offer:
    o = get_or_404(db, Offer, offer_id)
    if o.owner_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "Not your offer")
    return o


@router.patch("/offers/{offer_id}")
def update_offer(offer_id: int, data: OfferUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)):
    o = _own_offer(db, offer_id, user)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(o, k, v)
    db.commit()
    return _offer_out(db, o)


@router.delete("/offers/{offer_id}", status_code=204)
def delete_offer(offer_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    remove_offer(db, _own_offer(db, offer_id, user))


def remove_offer(db: Session, o: Offer):
    """Offers used by bookings are switched off (kept for the receipt); unused ones are deleted."""
    from ..models import Booking
    if db.scalar(select(Booking.id).where(Booking.offer_id == o.id).limit(1)):
        o.is_active = False
    else:
        db.delete(o)
    db.commit()


# ------------------------------------------------ car rentals
def _rental_out(db: Session, v: Vehicle, lat: float | None = None, lng: float | None = None) -> dict:
    d = db.get(User, v.driver_id)
    out = {**to_dict(v), "owner_name": d.full_name if d else None, "owner_badges": (d.badges or []) if d else [],
           "offers": [_offer_out(db, o) for o in db.scalars(select(Offer).where(
               Offer.target_type == "vehicle", Offer.target_id == v.id, Offer.is_active.is_(True)))]}
    out.pop("documents", None)
    out.pop("plate_number", None)  # shown only after booking is confirmed
    return out


@router.get("/rentals")
def rentals(city: str | None = None, type: str | None = None, self_drive: bool | None = None,
            with_driver: bool | None = None, seats: int | None = None, max_price: float | None = None,
            start_date: date | None = None, end_date: date | None = None, sort: str = "price",
            db: Session = Depends(get_db)):
    """Cars, jeeps and 4x4s for rent by the day."""
    stmt = select(Vehicle).where(Vehicle.approval == Status.approved, Vehicle.is_deleted.is_(False),
                                 Vehicle.rent_per_day.is_not(None))
    if city:
        stmt = stmt.where(Vehicle.city.ilike(f"%{city}%"))
    if type:
        stmt = stmt.where(Vehicle.type == type)
    if self_drive is not None:
        stmt = stmt.where(Vehicle.self_drive.is_(self_drive))
    if with_driver is not None:
        stmt = stmt.where(Vehicle.with_driver.is_(with_driver))
    if seats:
        stmt = stmt.where(Vehicle.seats >= seats)
    if max_price:
        stmt = stmt.where(Vehicle.rent_per_day <= max_price)
    rows = list(db.scalars(stmt))
    if start_date and end_date:
        rows = [v for v in rows if not rental_overlaps(db, v.id, start_date, end_date)]
    rows.sort(key=lambda v: (-(v.seats or 0)) if sort == "seats" else v.rent_per_day)
    return [_rental_out(db, v) for v in rows]


@router.get("/rentals/{vehicle_id}")
def rental(vehicle_id: int, start_date: date | None = None, end_date: date | None = None, db: Session = Depends(get_db)):
    v = get_or_404(db, Vehicle, vehicle_id)
    if v.approval != Status.approved or v.is_deleted or not v.rent_per_day:
        raise HTTPException(404, "Not for rent")
    out = _rental_out(db, v)
    if start_date and end_date:
        days = (end_date - start_date).days + 1
        out["available"] = not rental_overlaps(db, v.id, start_date, end_date)
        out["days"] = days
        out["total"] = v.rent_per_day * days
    return out


# ------------------------------------------------ partners edit / delete their vehicles
def _own_vehicle(db: Session, vehicle_id: int, user: User) -> Vehicle:
    v = get_or_404(db, Vehicle, vehicle_id)
    if v.driver_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "Not your vehicle")
    return v


@router.patch("/driver/vehicles/{vehicle_id}")
def edit_vehicle(vehicle_id: int, data: VehicleUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)):
    v = _own_vehicle(db, vehicle_id, user)
    vals = data.model_dump(exclude_unset=True)
    for k, val in vals.items():
        setattr(v, k, val)
    if user.role != Role.admin and {"plate_number", "documents", "type"} & set(vals):
        v.approval = Status.pending  # identity details changed: re-verify
    db.commit()
    return to_dict(v)


@router.delete("/driver/vehicles/{vehicle_id}", status_code=204)
def delete_vehicle(vehicle_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    v = _own_vehicle(db, vehicle_id, user)
    v.is_deleted = True
    db.commit()


@router.get("/nearby/everything")
def nearby_everything(lat: float, lng: float, radius_km: float = 25, db: Session = Depends(get_db)):
    """One call for the map: approved places, hotels and tours around a point."""
    out = {"places": [], "hotels": []}
    for p in db.scalars(select(Place).where(Place.is_deleted.is_(False), Place.approval == Status.approved)):
        d = haversine_km(lat, lng, p.lat, p.lng)
        if d <= radius_km:
            out["places"].append({**to_dict(p), "distance_km": round(d, 2)})
    for h in db.scalars(select(Hotel).where(Hotel.is_deleted.is_(False), Hotel.approval == Status.approved)):
        d = haversine_km(lat, lng, h.lat, h.lng)
        if d <= radius_km:
            out["hotels"].append({**to_dict(h), "distance_km": round(d, 2)})
    for k in out:
        out[k].sort(key=lambda x: x["distance_km"])
    return out
