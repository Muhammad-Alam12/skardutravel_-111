"""Global search, offline delta sync, routing and geocoding (free OSM services)."""
import time
from datetime import datetime

import httpx
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from ..config import settings
from ..database import get_db
from ..models import Hotel, Place, Region, RoadStatus, SearchLog, Status, TourPackage, Trek, User, utcnow
from ..security import optional_user
from ..utils import haversine_km, to_dict
from .rides import _routes

router = APIRouter(prefix="/api", tags=["search, sync, routing"])


@router.get("/search")
def global_search(q: str, lat: float | None = None, lng: float | None = None, limit: int = 10,
                  db: Session = Depends(get_db), user: User | None = Depends(optional_user)):
    q = q.strip()
    if len(q) < 2:
        raise HTTPException(400, "Type at least 2 letters")
    db.add(SearchLog(user_id=user.id if user else None, query=q.lower()[:200]))
    db.commit()
    like = f"%{q}%"

    def with_distance(items, lat_key="lat", lng_key="lng"):
        if lat is None or lng is None:
            return items
        for it in items:
            if it.get(lat_key) is not None and it.get(lng_key) is not None:
                it["distance_km"] = round(haversine_km(lat, lng, it[lat_key], it[lng_key]), 2)
        return sorted(items, key=lambda x: x.get("distance_km", 1e9))

    hotels = [to_dict(h) for h in db.scalars(select(Hotel).where(
        Hotel.approval == Status.approved, Hotel.is_deleted.is_(False),
        or_(Hotel.name.ilike(like), Hotel.city.ilike(like), Hotel.address.ilike(like))).limit(limit))]
    places = [to_dict(p) for p in db.scalars(select(Place).where(
        Place.is_deleted.is_(False), Place.approval == Status.approved,
        or_(Place.name.ilike(like), Place.name_ur.ilike(like), Place.category.ilike(like))).limit(limit * 3))]
    treks = [to_dict(t) for t in db.scalars(select(Trek).where(
        Trek.is_deleted.is_(False), Trek.name.ilike(like)).limit(limit))]
    tours = [to_dict(t) for t in db.scalars(select(TourPackage).where(
        TourPackage.approval == Status.approved, TourPackage.is_deleted.is_(False),
        or_(TourPackage.title.ilike(like), TourPackage.description.ilike(like))).limit(limit))]
    routes = _routes(db, q, None, limit) or _routes(db, None, q, limit)
    return {"hotels": with_distance(hotels), "places": with_distance(places)[:limit],
            "treks": with_distance(treks, "start_lat", "start_lng"), "tours": tours, "routes": routes}


@router.get("/search/trending")
def trending(db: Session = Depends(get_db)):
    rows = db.execute(select(SearchLog.query, func.count().label("n")).group_by(SearchLog.query)
                      .order_by(func.count().desc()).limit(10))
    return [r.query for r in rows]


@router.get("/sync")
def sync(since: datetime | None = None, region_id: int | None = None, db: Session = Depends(get_db)):
    """Offline-first delta sync. App stores server_time and sends it back as `since` next time."""
    server_time = utcnow()
    if since is not None and since.tzinfo is not None:
        since = since.replace(tzinfo=None) - (since.utcoffset() or 0)

    def changed(model, *extra):
        stmt = select(model).where(*extra)
        if since:
            stmt = stmt.where(model.updated_at > since)
        if region_id and hasattr(model, "region_id"):
            stmt = stmt.where(model.region_id == region_id)
        return list(db.scalars(stmt))

    places = changed(Place, Place.approval == Status.approved)
    hotels = changed(Hotel, Hotel.approval == Status.approved)
    treks = changed(Trek)
    tours = changed(TourPackage, TourPackage.approval == Status.approved)
    roads = changed(RoadStatus, RoadStatus.approval == Status.approved)
    return {
        "server_time": server_time.isoformat(),
        "regions": [to_dict(r) for r in changed(Region)],
        "places": [to_dict(p) for p in places if not p.is_deleted],
        "hotels": [{**to_dict(h), "from_price": min([r.price_per_night for r in h.rooms], default=None)}
                   for h in hotels if not h.is_deleted],
        "treks": [to_dict(t) for t in treks if not t.is_deleted],
        "tours": [to_dict(t) for t in tours if not t.is_deleted],
        "roads": [to_dict(r) for r in roads if not r.is_deleted],
        "deleted": {
            "places": [p.id for p in places if p.is_deleted],
            "hotels": [h.id for h in hotels if h.is_deleted],
            "treks": [t.id for t in treks if t.is_deleted],
            "tours": [t.id for t in tours if t.is_deleted],
            "roads": [r.id for r in roads if r.is_deleted],
        },
    }


# ------------------------------------------------ routing & geocoding via free OSM services
_cache: dict[str, tuple[float, object]] = {}
CACHE_SECONDS = 24 * 3600


def _cached_get(url: str, params: dict):
    key = url + str(sorted(params.items()))
    hit = _cache.get(key)
    if hit and time.time() - hit[0] < CACHE_SECONDS:
        return hit[1]
    try:
        r = httpx.get(url, params=params, headers={"User-Agent": settings.USER_AGENT}, timeout=15)
        r.raise_for_status()
    except httpx.HTTPError as e:
        raise HTTPException(502, f"External service unavailable: {e}") from e
    data = r.json()
    if len(_cache) > 2000:
        _cache.clear()
    _cache[key] = (time.time(), data)
    return data


@router.get("/route")
def route(from_lat: float, from_lng: float, to_lat: float, to_lng: float):
    """Driving route from OSRM (free). For production, self-host OSRM with the Pakistan extract."""
    url = f"{settings.OSRM_URL}/route/v1/driving/{from_lng},{from_lat};{to_lng},{to_lat}"
    data = _cached_get(url, {"overview": "full", "geometries": "geojson"})
    if not data.get("routes"):
        straight = haversine_km(from_lat, from_lng, to_lat, to_lng)
        return {"distance_km": round(straight, 2), "duration_min": None,
                "geometry": [[from_lat, from_lng], [to_lat, to_lng]], "approximate": True}
    r0 = data["routes"][0]
    return {"distance_km": round(r0["distance"] / 1000, 2), "duration_min": round(r0["duration"] / 60),
            "geometry": [[c[1], c[0]] for c in r0["geometry"]["coordinates"]], "approximate": False}


@router.get("/geocode")
def geocode(q: str, db: Session = Depends(get_db)):
    """Local places first (works without internet on the server side), then Nominatim (max 1 req/sec)."""
    local = db.scalars(select(Place).where(Place.is_deleted.is_(False), Place.approval == Status.approved, Place.name.ilike(f"%{q}%")).limit(5)).all()
    out = [{"name": p.name, "lat": p.lat, "lng": p.lng, "source": "local"} for p in local]
    if len(out) < 5:
        try:
            data = _cached_get(f"{settings.NOMINATIM_URL}/search",
                               {"q": q, "format": "json", "limit": 5, "countrycodes": "pk",
                                "viewbox": "71.5,37.2,77.9,34.5", "bounded": 0})
            out += [{"name": d["display_name"], "lat": float(d["lat"]), "lng": float(d["lon"]), "source": "osm"}
                    for d in data]
        except HTTPException:
            pass
    return out[:8]
