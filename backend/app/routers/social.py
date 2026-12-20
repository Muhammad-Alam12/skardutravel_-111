"""Reviews, favorites, chat, notifications, SOS."""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func, or_, select, update
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import (
    Booking, BookingStatus, BookingType, Favorite, Hotel, Message, Notification, Review, Role,
    SOSAlert, TourPackage, User,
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
def _booking_for_chat(db: Session, booking_id: int, user: User) -> Booking:
    b = get_or_404(db, Booking, booking_id)
    if user.id not in (b.user_id, b.partner_id) and user.role not in (Role.admin, Role.support):
        raise HTTPException(403, "Not your booking")
    return b


@router.get("/chat/{booking_id}")
def chat_history(booking_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _booking_for_chat(db, booking_id, user)
    db.execute(update(Message).where(Message.booking_id == b.id, Message.receiver_id == user.id).values(is_read=True))
    db.commit()
    msgs = db.scalars(select(Message).where(Message.booking_id == b.id).order_by(Message.created_at))
    return [to_dict(m) for m in msgs]


@router.post("/chat/{booking_id}", status_code=201)
def send_message(booking_id: int, data: MessageIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    b = _booking_for_chat(db, booking_id, user)
    if data.client_ref:
        dup = db.scalar(select(Message).where(Message.client_ref == data.client_ref))
        if dup:
            return to_dict(dup)
    receiver = b.partner_id if user.id == b.user_id else b.user_id
    m = Message(booking_id=b.id, sender_id=user.id, receiver_id=receiver, body=data.body, client_ref=data.client_ref)
    db.add(m)
    db.commit()
    payload = {"type": "message", **to_dict(m)}
    manager.send_later(receiver, payload)
    return to_dict(m)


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
