from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .config import settings
from .models import Review


def commission_for(amount: float) -> float:
    return round(amount * settings.COMMISSION_PERCENT / 100.0, 2)


def driver_rating(db: Session, driver_id: int) -> float | None:
    avg = db.scalar(select(func.avg(Review.rating)).where(Review.target_type == "driver", Review.target_id == driver_id))
    return round(float(avg), 2) if avg is not None else None


def loyalty_level(points: int) -> str:
    """Genius-style levels: earn 1 point per Rs 100 on completed bookings."""
    if points >= 500:
        return "Gold"
    if points >= 150:
        return "Silver"
    return "Explorer"
