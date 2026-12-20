"""Cars, jeeps and 4x4: fixed-fare routes plus inDrive-style fare offers."""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import (
    Booking, BookingStatus, BookingType, DriverState, FixedRoute, RideOffer,
    RideRequest, Role, Status, User, Vehicle,
)
from ..schemas import DriverStateIn, FixedRouteIn, RideOfferIn, RideRequestIn, VehicleIn
from ..security import current_user, require_roles
from ..services import commission_for, driver_rating
from ..utils import bbox, booking_code, get_or_404, haversine_km, notify, to_dict

router = APIRouter(prefix="/api", tags=["rides & drivers"])
driver_only = require_roles(Role.driver)


def _vehicle_summary(v: Vehicle | None) -> dict | None:
    if not v:
        return None
    return {"id": v.id, "type": v.type, "make_model": v.make_model, "seats": v.seats,
            "plate_number": v.plate_number, "photos": v.photos}


# ------------------------------------------------ traveler side
@router.get("/rides/routes")
def fixed_routes(from_: str | None = Query(None, alias="from"), to: str | None = None,
                 db: Session = Depends(get_db)):
    return _routes(db, from_, to)


def _routes(db: Session, frm: str | None, to: str | None, limit: int = 100) -> list[dict]:
    stmt = (select(FixedRoute, User, Vehicle)
            .join(User, User.id == FixedRoute.driver_id)
            .join(Vehicle, Vehicle.id == FixedRoute.vehicle_id)
            .where(FixedRoute.is_deleted.is_(False), User.is_active.is_(True),
                   User.verification == Status.approved, Vehicle.approval == Status.approved,
                   Vehicle.is_deleted.is_(False)))
    if frm:
        stmt = stmt.where(FixedRoute.from_name.ilike(f"%{frm}%"))
    if to:
        stmt = stmt.where(FixedRoute.to_name.ilike(f"%{to}%"))
    out = []
    for r, u, v in db.execute(stmt.order_by(FixedRoute.fare).limit(limit)):
        out.append({**to_dict(r), "driver_name": u.full_name, "driver_rating": driver_rating(db, u.id),
                    "vehicle": _vehicle_summary(v)})
    return out


@router.post("/rides/requests", status_code=201)
def create_request(data: RideRequestIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    rr = RideRequest(**data.model_dump(), user_id=user.id)
    db.add(rr)
    db.commit()
    # tell online drivers within 30 km of pickup
    a, b, c, d = bbox(rr.pickup_lat, rr.pickup_lng, 30)
    for st in db.scalars(select(DriverState).where(
            DriverState.is_online.is_(True), DriverState.lat.between(a, b), DriverState.lng.between(c, d))):
        notify(db, st.driver_id, "New ride request",
               f"{rr.pickup_name} → {rr.drop_name}, offered Rs {rr.proposed_fare:.0f}", {"ride_request_id": rr.id})
    db.commit()
    return to_dict(rr)


@router.get("/rides/requests/mine")
def my_requests(user: User = Depends(current_user), db: Session = Depends(get_db)):
    stmt = select(RideRequest).where(RideRequest.user_id == user.id).order_by(RideRequest.created_at.desc())
    return [to_dict(r) for r in db.scalars(stmt)]


@router.get("/rides/requests/{request_id}/offers")
def request_offers(request_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    rr = get_or_404(db, RideRequest, request_id)
    if rr.user_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "Not your request")
    out = []
    for o, u, v in db.execute(select(RideOffer, User, Vehicle)
                              .join(User, User.id == RideOffer.driver_id)
                              .join(Vehicle, Vehicle.id == RideOffer.vehicle_id)
                              .where(RideOffer.request_id == rr.id).order_by(RideOffer.fare)):
        out.append({**to_dict(o), "driver_name": u.full_name, "driver_rating": driver_rating(db, u.id),
                    "vehicle": _vehicle_summary(v)})
    return out


@router.post("/rides/offers/{offer_id}/accept")
def accept_offer(offer_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    offer = get_or_404(db, RideOffer, offer_id)
    rr = db.get(RideRequest, offer.request_id)
    if rr.user_id != user.id:
        raise HTTPException(403, "Not your request")
    if rr.status != "open":
        raise HTTPException(400, f"Request is {rr.status}")
    rr.status, rr.accepted_offer_id = "accepted", offer.id
    for o in db.scalars(select(RideOffer).where(RideOffer.request_id == rr.id)):
        o.status = "accepted" if o.id == offer.id else "declined"
    bk = Booking(code=booking_code(), type=BookingType.ride, user_id=user.id, partner_id=offer.driver_id,
                 ride_request_id=rr.id, guests=rr.passengers, amount=offer.fare,
                 commission=commission_for(offer.fare), status=BookingStatus.confirmed,
                 start_date=rr.depart_at.date() if rr.depart_at else None)
    db.add(bk)
    db.commit()
    notify(db, offer.driver_id, "Your offer was accepted",
           f"{rr.pickup_name} → {rr.drop_name} for Rs {offer.fare:.0f}", {"booking_id": bk.id})
    db.commit()
    from .bookings import booking_out
    return booking_out(db, bk)


@router.post("/rides/requests/{request_id}/cancel")
def cancel_request(request_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    rr = get_or_404(db, RideRequest, request_id)
    if rr.user_id != user.id:
        raise HTTPException(403, "Not your request")
    if rr.status != "open":
        raise HTTPException(400, "Only open requests can be cancelled here; cancel the booking instead")
    rr.status = "cancelled"
    db.commit()
    return to_dict(rr)


# ------------------------------------------------ driver side
@router.get("/rides/requests/open")
def open_requests(lat: float | None = None, lng: float | None = None, radius_km: float = 50,
                  user: User = Depends(driver_only), db: Session = Depends(get_db)):
    stmt = select(RideRequest).where(RideRequest.status == "open").order_by(RideRequest.created_at.desc())
    out = []
    for rr in db.scalars(stmt.limit(200)):
        item = to_dict(rr)
        if lat is not None and lng is not None:
            item["distance_km"] = round(haversine_km(lat, lng, rr.pickup_lat, rr.pickup_lng), 2)
            if item["distance_km"] > radius_km:
                continue
        item["my_offer"] = None
        mine = db.scalar(select(RideOffer).where(RideOffer.request_id == rr.id, RideOffer.driver_id == user.id))
        if mine:
            item["my_offer"] = to_dict(mine)
        out.append(item)
    return out


@router.post("/rides/requests/{request_id}/offers", status_code=201)
def make_offer(request_id: int, data: RideOfferIn, user: User = Depends(driver_only), db: Session = Depends(get_db)):
    if user.verification != Status.approved:
        raise HTTPException(403, "Your driver account is waiting for admin verification")
    rr = get_or_404(db, RideRequest, request_id)
    if rr.status != "open":
        raise HTTPException(400, "Request is no longer open")
    v = get_or_404(db, Vehicle, data.vehicle_id)
    if v.driver_id != user.id or v.approval != Status.approved:
        raise HTTPException(400, "Use one of your approved vehicles")
    offer = db.scalar(select(RideOffer).where(RideOffer.request_id == rr.id, RideOffer.driver_id == user.id))
    if offer:  # counter-offer again = update
        offer.fare, offer.message, offer.vehicle_id = data.fare, data.message, v.id
    else:
        offer = RideOffer(request_id=rr.id, driver_id=user.id, vehicle_id=v.id, fare=data.fare, message=data.message)
        db.add(offer)
    db.commit()
    notify(db, rr.user_id, "New fare offer", f"{user.full_name} offers Rs {data.fare:.0f} ({v.make_model})",
           {"ride_request_id": rr.id})
    db.commit()
    return to_dict(offer)


@router.get("/driver/vehicles")
def my_vehicles(user: User = Depends(driver_only), db: Session = Depends(get_db)):
    return [to_dict(v) for v in db.scalars(select(Vehicle).where(Vehicle.driver_id == user.id, Vehicle.is_deleted.is_(False)))]


@router.post("/driver/vehicles", status_code=201)
def add_vehicle(data: VehicleIn, user: User = Depends(driver_only), db: Session = Depends(get_db)):
    v = Vehicle(**data.model_dump(), driver_id=user.id, approval=Status.pending)
    db.add(v)
    db.commit()
    return to_dict(v)


@router.get("/driver/routes")
def my_routes(user: User = Depends(driver_only), db: Session = Depends(get_db)):
    return [to_dict(r) for r in db.scalars(select(FixedRoute).where(FixedRoute.driver_id == user.id, FixedRoute.is_deleted.is_(False)))]


@router.post("/driver/routes", status_code=201)
def add_route(data: FixedRouteIn, user: User = Depends(driver_only), db: Session = Depends(get_db)):
    v = get_or_404(db, Vehicle, data.vehicle_id)
    if v.driver_id != user.id:
        raise HTTPException(400, "Not your vehicle")
    r = FixedRoute(**data.model_dump(), driver_id=user.id)
    db.add(r)
    db.commit()
    return to_dict(r)


@router.delete("/driver/routes/{route_id}", status_code=204)
def delete_route(route_id: int, user: User = Depends(driver_only), db: Session = Depends(get_db)):
    r = get_or_404(db, FixedRoute, route_id)
    if r.driver_id != user.id:
        raise HTTPException(403, "Not your route")
    r.is_deleted = True
    db.commit()


@router.post("/driver/state")
def set_state(data: DriverStateIn, user: User = Depends(driver_only), db: Session = Depends(get_db)):
    st = db.get(DriverState, user.id) or DriverState(driver_id=user.id)
    st.is_online = data.is_online
    if data.lat is not None and data.lng is not None:
        st.lat, st.lng = data.lat, data.lng
    db.add(st)
    db.commit()
    return {"driver_id": user.id, "is_online": st.is_online, "lat": st.lat, "lng": st.lng}


@router.get("/driver/nearby")
def nearby_drivers(lat: float, lng: float, radius_km: float = 20, db: Session = Depends(get_db)):
    a, b, c, d = bbox(lat, lng, radius_km)
    out = []
    for st, u in db.execute(select(DriverState, User).join(User, User.id == DriverState.driver_id).where(
            DriverState.is_online.is_(True), DriverState.lat.between(a, b), DriverState.lng.between(c, d),
            User.is_active.is_(True))):
        dist = haversine_km(lat, lng, st.lat, st.lng)
        if dist <= radius_km:
            out.append({"driver_id": u.id, "name": u.full_name, "lat": st.lat, "lng": st.lng,
                        "distance_km": round(dist, 2), "rating": driver_rating(db, u.id)})
    return sorted(out, key=lambda x: x["distance_km"])
