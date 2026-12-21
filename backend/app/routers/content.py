"""Regions (offline packs), places/POIs, road & pass status, treks."""
from fastapi import APIRouter, Depends, Query
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Place, Region, RoadStatus, Status, Trek, User
from ..schemas import RoadReportIn
from ..security import current_user
from ..utils import bbox, get_or_404, haversine_km, notify, to_dict

router = APIRouter(prefix="/api", tags=["maps & content"])


@router.get("/regions")
def regions(db: Session = Depends(get_db)):
    return [to_dict(r) for r in db.scalars(select(Region).order_by(Region.name))]


@router.get("/places/categories")
def place_categories(db: Session = Depends(get_db)):
    return sorted({c for c in db.scalars(select(Place.category).where(Place.is_deleted.is_(False), Place.approval == Status.approved))})


@router.get("/places")
def places(
    q: str | None = None, category: str | None = None, region_id: int | None = None,
    lat: float | None = None, lng: float | None = None, radius_km: float = 25,
    featured: bool | None = None,
    limit: int = Query(50, le=500), offset: int = 0, db: Session = Depends(get_db),
):
    stmt = select(Place).where(Place.is_deleted.is_(False), Place.approval == Status.approved)
    if q:
        like = f"%{q}%"
        stmt = stmt.where(or_(Place.name.ilike(like), Place.name_ur.ilike(like), Place.description.ilike(like)))
    if category:
        stmt = stmt.where(Place.category == category)
    if region_id:
        stmt = stmt.where(Place.region_id == region_id)
    if featured is not None:
        stmt = stmt.where(Place.is_featured.is_(featured))
    if lat is not None and lng is not None:
        a, b, c, d = bbox(lat, lng, radius_km)
        stmt = stmt.where(Place.lat.between(a, b), Place.lng.between(c, d))
        items = []
        for p in db.scalars(stmt):
            dist = haversine_km(lat, lng, p.lat, p.lng)
            if dist <= radius_km:
                items.append({**to_dict(p), "distance_km": round(dist, 2)})
        items.sort(key=lambda x: x["distance_km"])
        return items[offset: offset + limit]
    stmt = stmt.order_by(Place.is_featured.desc(), Place.name).offset(offset).limit(limit)
    return [to_dict(p) for p in db.scalars(stmt)]


@router.get("/places/{place_id}")
def place(place_id: int, db: Session = Depends(get_db)):
    return to_dict(get_or_404(db, Place, place_id))


@router.get("/roads")
def roads(db: Session = Depends(get_db)):
    stmt = (select(RoadStatus)
            .where(RoadStatus.approval == Status.approved, RoadStatus.is_deleted.is_(False))
            .order_by(RoadStatus.updated_at.desc()))
    return [to_dict(r) for r in db.scalars(stmt)]


@router.post("/roads/report", status_code=201)
def report_road(data: RoadReportIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Travelers report a closure/landslide; admin approves it before it goes public."""
    r = RoadStatus(**data.model_dump(), reported_by_id=user.id, approval=Status.pending)
    db.add(r)
    db.commit()
    notify(db, user.id, "Thanks for the road report", f"{r.road_name}: {r.status}. We'll publish it after a quick check.")
    db.commit()
    return to_dict(r)


@router.get("/treks")
def treks(region_id: int | None = None, difficulty: str | None = None, q: str | None = None,
          db: Session = Depends(get_db)):
    stmt = select(Trek).where(Trek.is_deleted.is_(False))
    if region_id:
        stmt = stmt.where(Trek.region_id == region_id)
    if difficulty:
        stmt = stmt.where(Trek.difficulty == difficulty)
    if q:
        stmt = stmt.where(Trek.name.ilike(f"%{q}%"))
    return [to_dict(t) for t in db.scalars(stmt.order_by(Trek.name))]


@router.get("/treks/{trek_id}")
def trek(trek_id: int, db: Session = Depends(get_db)):
    return to_dict(get_or_404(db, Trek, trek_id))
