from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Role, Status, TourPackage, User
from ..schemas import TourIn, TourUpdate
from ..security import require_roles
from ..utils import get_or_404, to_dict

router = APIRouter(prefix="/api/tours", tags=["tours & guides"])
guide_only = require_roles(Role.guide)


def tour_out(db: Session, t: TourPackage) -> dict:
    g = db.get(User, t.guide_id)
    return {**to_dict(t), "guide_name": g.full_name if g else None}


@router.get("")
def list_tours(q: str | None = None, kind: str | None = None, trek_id: int | None = None,
               db: Session = Depends(get_db)):
    stmt = select(TourPackage).where(TourPackage.approval == Status.approved, TourPackage.is_deleted.is_(False))
    if q:
        stmt = stmt.where(or_(TourPackage.title.ilike(f"%{q}%"), TourPackage.description.ilike(f"%{q}%")))
    if kind:
        stmt = stmt.where(TourPackage.kind == kind)
    if trek_id:
        stmt = stmt.where(TourPackage.trek_id == trek_id)
    stmt = stmt.order_by(TourPackage.rating_avg.desc(), TourPackage.price_per_person)
    return [tour_out(db, t) for t in db.scalars(stmt)]


@router.get("/mine")
def my_tours(user: User = Depends(guide_only), db: Session = Depends(get_db)):
    stmt = select(TourPackage).where(TourPackage.guide_id == user.id, TourPackage.is_deleted.is_(False))
    return [tour_out(db, t) for t in db.scalars(stmt)]


@router.get("/{tour_id}")
def tour_detail(tour_id: int, db: Session = Depends(get_db)):
    return tour_out(db, get_or_404(db, TourPackage, tour_id))


@router.post("", status_code=201)
def create_tour(data: TourIn, user: User = Depends(guide_only), db: Session = Depends(get_db)):
    t = TourPackage(**data.model_dump(), guide_id=user.id, approval=Status.pending)
    db.add(t)
    db.commit()
    return tour_out(db, t)


@router.patch("/{tour_id}")
def update_tour(tour_id: int, data: TourUpdate, user: User = Depends(guide_only), db: Session = Depends(get_db)):
    t = get_or_404(db, TourPackage, tour_id)
    if t.guide_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "Not your tour")
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(t, k, v)
    db.commit()
    return tour_out(db, t)


@router.delete("/{tour_id}", status_code=204)
def delete_tour(tour_id: int, user: User = Depends(guide_only), db: Session = Depends(get_db)):
    t = get_or_404(db, TourPackage, tour_id)
    if t.guide_id != user.id and user.role != Role.admin:
        raise HTTPException(403, "Not your tour")
    t.is_deleted = True
    db.commit()
