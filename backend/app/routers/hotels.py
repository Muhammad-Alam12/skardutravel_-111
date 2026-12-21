from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import (
    Booking, BookingStatus, Hotel, Role, Room, RoomBlock, Status, User,
)
from ..schemas import HotelIn, HotelUpdate, RoomBlockIn, RoomIn, RoomUpdate
from ..security import current_user, require_roles
from ..utils import bbox, get_or_404, haversine_km, is_peak, to_dict

router = APIRouter(prefix="/api", tags=["hotels"])
host_only = require_roles(Role.host)

ACTIVE = (BookingStatus.pending, BookingStatus.confirmed, BookingStatus.checked_in)


def nights(check_in: date, check_out: date) -> list[date]:
    if check_out <= check_in:
        raise HTTPException(400, "check_out must be after check_in")
    if (check_out - check_in).days > 60:
        raise HTTPException(400, "Max 60 nights")
    return [check_in + timedelta(days=i) for i in range((check_out - check_in).days)]


def room_available(db: Session, room: Room, check_in: date, check_out: date) -> int:
    """Rooms free for EVERY night of the stay (booking.com style 'only N left')."""
    free = room.quantity
    bookings = db.scalars(select(Booking).where(
        Booking.room_id == room.id, Booking.status.in_(ACTIVE),
        Booking.check_in < check_out, Booking.check_out > check_in,
    )).all()
    blocks = {b.day: b.count for b in db.scalars(select(RoomBlock).where(
        RoomBlock.room_id == room.id, RoomBlock.day >= check_in, RoomBlock.day < check_out))}
    for night in nights(check_in, check_out):
        used = sum(b.rooms_count for b in bookings if b.check_in <= night < b.check_out)
        used += blocks.get(night, 0)
        free = min(free, room.quantity - used)
    return max(free, 0)


def stay_price(room: Room, check_in: date, check_out: date) -> float:
    total = 0.0
    for night in nights(check_in, check_out):
        total += room.peak_price_per_night if (is_peak(night) and room.peak_price_per_night) else room.price_per_night
    return total


def _from_price(hotel: Hotel) -> float | None:
    prices = [r.price_per_night for r in hotel.rooms]
    return min(prices) if prices else None


@router.get("/hotels")
def list_hotels(
    q: str | None = None, city: str | None = None, region_id: int | None = None,
    lat: float | None = None, lng: float | None = None, radius_km: float = 50,
    check_in: date | None = None, check_out: date | None = None, guests: int = 1,
    min_price: float | None = None, max_price: float | None = None, amenity: str | None = None,
    free_cancellation: bool = False, sort: str = "rating", limit: int = 50, offset: int = 0,
    db: Session = Depends(get_db),
):
    stmt = select(Hotel).where(Hotel.approval == Status.approved, Hotel.is_deleted.is_(False))
    if q:
        like = f"%{q}%"
        stmt = stmt.where(or_(Hotel.name.ilike(like), Hotel.city.ilike(like), Hotel.address.ilike(like)))
    if city:
        stmt = stmt.where(Hotel.city.ilike(city))
    if region_id:
        stmt = stmt.where(Hotel.region_id == region_id)
    if free_cancellation:
        stmt = stmt.where(Hotel.free_cancellation_hours > 0)
    if lat is not None and lng is not None:
        a, b, c, d = bbox(lat, lng, radius_km)
        stmt = stmt.where(Hotel.lat.between(a, b), Hotel.lng.between(c, d))

    out = []
    for h in db.scalars(stmt):
        if amenity and amenity not in (h.amenities or []):
            continue
        rooms = [r for r in h.rooms if r.capacity * r.quantity >= guests or r.capacity >= guests]
        if check_in and check_out:
            rooms = [r for r in rooms if room_available(db, r, check_in, check_out) > 0]
        if not rooms:
            continue
        price = min(r.price_per_night for r in rooms)
        if min_price is not None and price < min_price:
            continue
        if max_price is not None and price > max_price:
            continue
        item = {**to_dict(h), "from_price": price}
        if lat is not None and lng is not None:
            item["distance_km"] = round(haversine_km(lat, lng, h.lat, h.lng), 2)
            if item["distance_km"] > radius_km:
                continue
        out.append(item)

    if sort == "price":
        out.sort(key=lambda x: x["from_price"])
    elif sort == "distance" and lat is not None:
        out.sort(key=lambda x: x.get("distance_km", 0))
    else:
        out.sort(key=lambda x: (x["is_featured"], x["rating_avg"], x["rating_count"]), reverse=True)
    return out[offset: offset + limit]


@router.get("/hotels/mine")
def my_hotels(user: User = Depends(host_only), db: Session = Depends(get_db)):
    hotels = db.scalars(select(Hotel).where(Hotel.owner_id == user.id, Hotel.is_deleted.is_(False))).all()
    return [{**to_dict(h), "rooms": [to_dict(r) for r in h.rooms]} for h in hotels]


@router.get("/hotels/{hotel_id}")
def hotel_detail(hotel_id: int, check_in: date | None = None, check_out: date | None = None,
                 db: Session = Depends(get_db)):
    h = get_or_404(db, Hotel, hotel_id)
    rooms = []
    for r in h.rooms:
        item = to_dict(r)
        if check_in and check_out:
            item["available"] = room_available(db, r, check_in, check_out)
            item["nightly_total"] = stay_price(r, check_in, check_out)
        else:
            item["available"] = r.quantity
        rooms.append(item)
    return {**to_dict(h), "from_price": _from_price(h), "rooms": rooms}


@router.post("/hotels", status_code=201)
def create_hotel(data: HotelIn, user: User = Depends(host_only), db: Session = Depends(get_db)):
    h = Hotel(**data.model_dump(), owner_id=user.id, approval=Status.pending)
    db.add(h)
    db.commit()
    return {**to_dict(h), "rooms": []}


def _own_hotel(db: Session, hotel_id: int, user: User) -> Hotel:
    h = get_or_404(db, Hotel, hotel_id)
    if h.owner_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "Not your property")
    return h


@router.patch("/hotels/{hotel_id}")
def update_hotel(hotel_id: int, data: HotelUpdate, user: User = Depends(host_only), db: Session = Depends(get_db)):
    h = _own_hotel(db, hotel_id, user)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(h, k, v)
    db.commit()
    return to_dict(h)


@router.delete("/hotels/{hotel_id}", status_code=204)
def delete_hotel(hotel_id: int, user: User = Depends(host_only), db: Session = Depends(get_db)):
    h = _own_hotel(db, hotel_id, user)
    h.is_deleted = True
    db.commit()


@router.post("/hotels/{hotel_id}/rooms", status_code=201)
def add_room(hotel_id: int, data: RoomIn, user: User = Depends(host_only), db: Session = Depends(get_db)):
    h = _own_hotel(db, hotel_id, user)
    r = Room(**data.model_dump(), hotel_id=h.id)
    db.add(r)
    h.updated_at = func.now()
    db.commit()
    return to_dict(r)


def _own_room(db: Session, room_id: int, user: User) -> Room:
    r = db.get(Room, room_id)
    if not r:
        raise HTTPException(404, "Room not found")
    _own_hotel(db, r.hotel_id, user)
    return r


@router.patch("/rooms/{room_id}")
def update_room(room_id: int, data: RoomUpdate, user: User = Depends(host_only), db: Session = Depends(get_db)):
    r = _own_room(db, room_id, user)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(r, k, v)
    db.commit()
    return to_dict(r)


@router.delete("/rooms/{room_id}", status_code=204)
def delete_room(room_id: int, user: User = Depends(host_only), db: Session = Depends(get_db)):
    r = _own_room(db, room_id, user)
    if db.scalar(select(func.count()).select_from(Booking).where(
            Booking.room_id == r.id, Booking.status.in_(ACTIVE))):
        raise HTTPException(400, "Room has active bookings")
    db.delete(r)
    db.commit()


@router.post("/rooms/{room_id}/block")
def block_room(room_id: int, data: RoomBlockIn, user: User = Depends(host_only), db: Session = Depends(get_db)):
    """Availability calendar: close rooms for walk-in guests or maintenance. count=0 reopens."""
    r = _own_room(db, room_id, user)
    for d in data.days:
        existing = db.scalar(select(RoomBlock).where(RoomBlock.room_id == r.id, RoomBlock.day == d))
        if data.count <= 0:
            if existing:
                db.delete(existing)
        elif existing:
            existing.count = min(data.count, r.quantity)
        else:
            db.add(RoomBlock(room_id=r.id, day=d, count=min(data.count, r.quantity)))
    db.commit()
    return {"ok": True}


@router.get("/rooms/{room_id}/calendar")
def room_calendar(room_id: int, start: date, days: int = 30, db: Session = Depends(get_db),
                  user: User = Depends(current_user)):
    r = db.get(Room, room_id)
    if not r:
        raise HTTPException(404, "Room not found")
    days = min(days, 90)
    end = start + timedelta(days=days)
    bookings = db.scalars(select(Booking).where(
        Booking.room_id == r.id, Booking.status.in_(ACTIVE), Booking.check_in < end, Booking.check_out > start)).all()
    blocks = {b.day: b.count for b in db.scalars(select(RoomBlock).where(
        RoomBlock.room_id == r.id, RoomBlock.day >= start, RoomBlock.day < end))}
    out = []
    for i in range(days):
        day = start + timedelta(days=i)
        booked = sum(b.rooms_count for b in bookings if b.check_in <= day < b.check_out)
        blocked = blocks.get(day, 0)
        out.append({"day": day.isoformat(), "available": max(r.quantity - booked - blocked, 0),
                    "booked": booked, "blocked": blocked, "quantity": r.quantity})
    return out
