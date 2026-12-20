import math
import secrets
import string
from datetime import date, datetime
from enum import Enum

from fastapi import HTTPException
from sqlalchemy import inspect
from sqlalchemy.orm import Session

from .models import Notification


def haversine_km(lat1, lng1, lat2, lng2) -> float:
    r = 6371.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dl = math.radians(lng2 - lng1)
    a = math.sin(dphi / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def bbox(lat: float, lng: float, km: float):
    dlat = km / 111.0
    dlng = km / (111.0 * max(math.cos(math.radians(lat)), 0.01))
    return lat - dlat, lat + dlat, lng - dlng, lng + dlng


def booking_code() -> str:
    return "GB" + "".join(secrets.choice(string.ascii_uppercase + string.digits) for _ in range(8))


def to_dict(obj, exclude: set[str] | None = None) -> dict:
    exclude = (exclude or set()) | {"password_hash"}
    out = {}
    for col in inspect(obj).mapper.column_attrs:
        if col.key in exclude:
            continue
        v = getattr(obj, col.key)
        if isinstance(v, Enum):
            v = v.value
        elif isinstance(v, (datetime, date)):
            v = v.isoformat()
        out[col.key] = v
    return out


def get_or_404(db: Session, model, obj_id: int):
    obj = db.get(model, obj_id)
    if not obj or getattr(obj, "is_deleted", False):
        raise HTTPException(404, f"{model.__name__} not found")
    return obj


def notify(db: Session, user_id: int | None, title: str, body: str, data: dict | None = None):
    """In-app notification (free). The app polls /api/notifications or listens on the websocket.
    For push, plug in Firebase Cloud Messaging (free tier) or self-hosted ntfy.sh later."""
    db.add(Notification(user_id=user_id, title=title, body=body, data=data or {}))
    from .realtime import manager  # local import to avoid a cycle
    if user_id:
        manager.send_later(user_id, {"type": "notification", "title": title, "body": body, "data": data or {}})


def is_peak(d: date) -> bool:
    """GB tourist peak season: June to August, plus Eid holidays you can add yourself."""
    return d.month in (6, 7, 8)


def referral_code(db: Session) -> str:
    from sqlalchemy import select
    from .models import User
    while True:
        code = "".join(secrets.choice(string.ascii_uppercase + string.digits) for _ in range(6))
        if not db.scalar(select(User.id).where(User.referral_code == code)):
            return code
