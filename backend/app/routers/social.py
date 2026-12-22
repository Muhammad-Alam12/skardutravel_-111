"""Reviews, favorites, chat, notifications, SOS."""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func, or_, select, update
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import (
    Booking, BookingStatus, BookingType, Favorite, Hotel, Message, Notification, Review, Role,
    SOSAlert, TourPackage, User, Vehicle,
)
from ..realtime import manager
from ..schemas import FavoriteIn, MessageIn, ReplyIn, ReviewIn, SOSIn
from ..security import current_user
from ..utils import get_or_404, notify, to_dict

router = APIRouter(prefix="/api", tags=["reviews, chat, notifications, sos"])


# ------------------------------------------------ reviews
def _refresh_rating(db: Session, target_type: str, target_id: int):
    avg, cnt = db.execute(select(func.avg(Review.rating), func.count()).where(
        Review.target_type == target_type, Review.target_id == target_id)).one()
    model = {"hotel": Hotel, "tour": TourPackage}.get(target_type)
    if model:
        obj = db.get(model, target_id)
        obj.rating_avg, obj.rating_count = round(float(avg or 0), 2), cnt


@router.post("/reviews", status_code=201)
def add_review(data: ReviewIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = get_or_404(db, Booking, data.booking_id)
    if user.id not in (b.user_id, b.partner_id):
        raise HTTPException(403, "Not your booking")
    if b.status not in (BookingStatus.completed, BookingStatus.checked_in):
        raise HTTPException(400, "You can review after the trip")
    if user.id == b.partner_id:          # partner rates the traveler (two-way ratings)
        target_type, target_id = "user", b.user_id
    elif b.type == BookingType.hotel:
        target_type, target_id = "hotel", b.hotel_id
    elif b.type == BookingType.tour:
        target_type, target_id = "tour", b.tour_id
    else:
        target_type, target_id = "driver", b.partner_id
    if db.scalar(select(Review).where(Review.booking_id == b.id, Review.author_id == user.id)):
        raise HTTPException(400, "Already reviewed")
    r = Review(booking_id=b.id, author_id=user.id, target_type=target_type, target_id=target_id,
               rating=data.rating, comment=data.comment)
    db.add(r)
    db.flush()
    _refresh_rating(db, target_type, target_id)
    db.commit()
    return to_dict(r)


@router.get("/reviews")
def list_reviews(target_type: str, target_id: int, db: Session = Depends(get_db)):
    rows = db.execute(select(Review, User.full_name).join(User, User.id == Review.author_id).where(
        Review.target_type == target_type, Review.target_id == target_id).order_by(Review.created_at.desc()))
    return [{**to_dict(r), "author_name": name} for r, name in rows]


@router.post("/reviews/{review_id}/reply")
def reply_review(review_id: int, data: ReplyIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    r = get_or_404(db, Review, review_id)
    b = db.get(Booking, r.booking_id)
    if user.id != b.partner_id:
        raise HTTPException(403, "Only the host/driver/guide can reply")
    r.reply = data.reply
    db.commit()
    return to_dict(r)


# ------------------------------------------------ favorites
@router.get("/favorites")
def favorites(user: User = Depends(current_user), db: Session = Depends(get_db)):
    return [to_dict(f) for f in db.scalars(select(Favorite).where(Favorite.user_id == user.id))]


@router.post("/favorites", status_code=201)
def add_favorite(data: FavoriteIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    f = db.scalar(select(Favorite).where(Favorite.user_id == user.id, Favorite.item_type == data.item_type,
                                         Favorite.item_id == data.item_id))
    if not f:
        f = Favorite(user_id=user.id, **data.model_dump())
        db.add(f)
        db.commit()
    return to_dict(f)


@router.delete("/favorites/{item_type}/{item_id}", status_code=204)
def remove_favorite(item_type: str, item_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    f = db.scalar(select(Favorite).where(Favorite.user_id == user.id, Favorite.item_type == item_type,
                                         Favorite.item_id == item_id))
    if f:
        db.delete(f)
        db.commit()


# ------------------------------------------------ chat
# One conversation per booking. Who may read and post: the traveler who booked, the partner of the booking
# (host / driver / guide), the owner of the booked listing, and staff (admin, support).
STAFF = (Role.admin, Role.support)


def _listing_owner_id(db: Session, b: Booking) -> int | None:
    if b.hotel_id:
        h = db.get(Hotel, b.hotel_id)
        return h.owner_id if h else None
    if b.tour_id:
        t = db.get(TourPackage, b.tour_id)
        return t.guide_id if t else None
    if b.vehicle_id:
        v = db.get(Vehicle, b.vehicle_id)
        return v.driver_id if v else None
    return None


def _can_chat(db: Session, b: Booking, user: User) -> bool:
    return (user.role in STAFF or user.id in (b.user_id, b.partner_id)
            or user.id == _listing_owner_id(db, b))


def _booking_for_chat(db: Session, booking_id: int, user: User) -> Booking:
    b = get_or_404(db, Booking, booking_id)
    if not _can_chat(db, b, user):
        raise HTTPException(403, "You are not part of this booking's conversation")
    return b


def _message_out(m: Message, senders: dict[int, User]) -> dict:
    u = senders.get(m.sender_id)
    return {**to_dict(m), "sender_name": u.full_name if u else None,
            "sender_role": u.role.value if u and u.role else None}


def _senders(db: Session, ids) -> dict[int, User]:
    ids = set(ids)
    return {u.id: u for u in db.scalars(select(User).where(User.id.in_(ids)))} if ids else {}


@router.get("/chat/{booking_id}")
def chat_history(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _booking_for_chat(db, booking_id, user)
    db.execute(update(Message).where(Message.booking_id == b.id, Message.receiver_id == user.id).values(is_read=True))
    db.commit()
    msgs = list(db.scalars(select(Message).where(Message.booking_id == b.id).order_by(Message.created_at, Message.id)))
    senders = _senders(db, (m.sender_id for m in msgs))
    return [_message_out(m, senders) for m in msgs]


@router.post("/chat/{booking_id}", status_code=201)
def send_message(booking_id: int, data: MessageIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _booking_for_chat(db, booking_id, user)
    if not data.body.strip():
        raise HTTPException(422, "Message is empty")
    if data.client_ref:
        dup = db.scalar(select(Message).where(Message.client_ref == data.client_ref))
        if dup:
            return _message_out(dup, _senders(db, [dup.sender_id]))
    # the traveler writes to the partner; the partner, the listing owner and staff write to the traveler
    receiver = b.partner_id if user.id == b.user_id else b.user_id
    m = Message(booking_id=b.id, sender_id=user.id, receiver_id=receiver, body=data.body.strip(),
                client_ref=data.client_ref)
    db.add(m)
    db.commit()
    out = _message_out(m, {user.id: user})
    payload = {"type": "message", **out}
    manager.send_later(receiver, payload)
    if user.role in STAFF and b.partner_id not in (user.id, receiver):
        manager.send_later(b.partner_id, payload)  # the host also sees what support told their guest
    return out


@router.get("/chats")
def my_conversations(user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Conversations list: every booking with messages that this user may read (staff see all of them),
    newest first, with the latest message and the unread count."""
    from .bookings import booking_title  # local import: bookings imports from this module's neighbours

    staff = user.role in STAFF
    booking_ids = list(db.scalars(select(Message.booking_id).where(Message.booking_id.isnot(None)).distinct()))
    if not booking_ids:
        return []
    bookings = list(db.scalars(select(Booking).where(Booking.id.in_(booking_ids))))
    if not staff:
        bookings = [b for b in bookings if _can_chat(db, b, user)]
    staff_ids = set(db.scalars(select(User.id).where(User.role.in_(STAFF))))
    out = []
    for b in bookings:
        msgs = list(db.scalars(select(Message).where(Message.booking_id == b.id).order_by(Message.created_at, Message.id)))
        if not msgs:
            continue
        last = msgs[-1]
        if staff:
            # for staff: messages from traveler / partner since the team last answered
            last_staff = max((i for i, m in enumerate(msgs) if m.sender_id in staff_ids), default=-1)
            unread = sum(1 for m in msgs[last_staff + 1:] if m.sender_id not in staff_ids)
        else:
            unread = sum(1 for m in msgs if m.receiver_id == user.id and not m.is_read)
        traveler = db.get(User, b.user_id)
        partner = db.get(User, b.partner_id)
        other = partner if user.id == b.user_id else traveler
        out.append({"booking_id": b.id, "code": b.code, "type": b.type.value, "title": booking_title(db, b),
                    "status": b.status.value, "traveler_name": traveler.full_name if traveler else None,
                    "partner_name": partner.full_name if partner else None,
                    "other_name": other.full_name if other else None,
                    "last_message": last.body, "last_sender_id": last.sender_id,
                    "last_at": last.created_at.isoformat(), "unread": unread, "messages": len(msgs)})
    out.sort(key=lambda c: c["last_at"], reverse=True)
    return out


# ------------------------------------------------ notifications
@router.get("/notifications")
def my_notifications(user: User = Depends(current_user), db: Session = Depends(get_db)):
    stmt = (select(Notification).where(or_(Notification.user_id == user.id, Notification.user_id.is_(None)))
            .order_by(Notification.created_at.desc()).limit(100))
    return [to_dict(n) for n in db.scalars(stmt)]


@router.post("/notifications/{nid}/read")
def read_notification(nid: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    n = get_or_404(db, Notification, nid)
    if n.user_id not in (user.id, None):
        raise HTTPException(403, "Not yours")
    n.is_read = True
    db.commit()
    return {"ok": True}


@router.post("/notifications/read-all")
def read_all(user: User = Depends(current_user), db: Session = Depends(get_db)):
    db.execute(update(Notification).where(Notification.user_id == user.id).values(is_read=True))
    db.commit()
    return {"ok": True}


# ------------------------------------------------ SOS
@router.post("/sos", status_code=201)
def sos(data: SOSIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    alert = SOSAlert(user_id=user.id, **data.model_dump())
    db.add(alert)
    db.commit()
    for admin in db.scalars(select(User).where(User.role.in_((Role.admin, Role.support)), User.is_active.is_(True))):
        notify(db, admin.id, "🚨 SOS alert", f"{user.full_name} ({user.phone or user.email}) at {data.lat:.5f},{data.lng:.5f}",
               {"sos_id": alert.id, "lat": data.lat, "lng": data.lng})
    db.commit()
    return {**to_dict(alert), "emergency_numbers": {"Rescue": "1122", "Police": "15", "Edhi Ambulance": "115"}}
