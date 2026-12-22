"""Explore & smart planning: destination guide cards, an automatic day-by-day itinerary builder that respects
seasons, road closures and pace, one-tap "save as trip", and a free currency converter (open.er-api.com, no key).
Everything is rule-based on our own data, so it works on the free stack with no paid AI service."""
import time
from datetime import date, timedelta

import httpx
from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..database import get_db
from ..models import Hotel, Place, Region, RoadStatus, Status, Trip, TripItem, User
from ..schemas import BudgetIn
from ..security import current_user
from ..utils import haversine_km
from .extras import budget as budget_calc, trip_out

router = APIRouter(prefix="/api", tags=["explore & smart planner"])

# ------------------------------------------------ destination cards
# Photos: Wikimedia Commons (free licences, attribution in `photo_credit`).
_WM = "https://upload.wikimedia.org/wikipedia/commons/thumb"
DESTINATIONS = {
    "skardu": {
        "title": "Skardu, Shigar & Khaplu",
        "tagline": "Gateway to K2: mirror lakes, cold desert and royal forts",
        "cover": f"{_WM}/8/88/Lower_Kachura_Lake_%28Shangrila_Lake%29%2C_Skardu.jpg/1280px-Lower_Kachura_Lake_%28Shangrila_Lake%29%2C_Skardu.jpg",
        "photo_credit": "Wikimedia Commons",
        "altitude_m": 2228, "best_months": [4, 5, 6, 7, 8, 9, 10], "ideal_days": 4,
        "getting_there": "Weather-dependent flights from Islamabad (about 1 h), or the S-1 road from the KKH near Gilgit (about 5-6 h).",
        "highlights": ["Shangrila & Upper Kachura lakes", "Sarfaranga cold desert", "Shigar Fort", "Khaplu Palace"],
        "lat": 35.2971, "lng": 75.6333,
    },
    "hunza-nagar": {
        "title": "Hunza & Nagar",
        "tagline": "Turquoise Attabad, ancient forts and Rakaposhi views",
        "cover": f"{_WM}/8/8d/Hunza_Valley_from_Eagle%27s_Nest.jpg/1280px-Hunza_Valley_from_Eagle%27s_Nest.jpg",
        "photo_credit": "Wikimedia Commons",
        "altitude_m": 2438, "best_months": [3, 4, 5, 6, 7, 8, 9, 10, 11], "ideal_days": 4,
        "getting_there": "Karakoram Highway: about 2-3 h from Gilgit.",
        "highlights": ["Baltit & Altit forts", "Attabad Lake", "Passu Cones", "Khunjerab Pass (May-Nov)"],
        "lat": 36.3167, "lng": 74.65,
    },
    "astore-deosai": {
        "title": "Deosai & Astore",
        "tagline": "The Land of Giants: the world's second-highest plateau",
        "cover": f"{_WM}/d/de/Deosai_Plateau_2.jpg/1280px-Deosai_Plateau_2.jpg",
        "photo_credit": "Wikimedia Commons",
        "altitude_m": 4114, "best_months": [6, 7, 8, 9], "ideal_days": 2,
        "getting_there": "Jeep from Skardu (Sadpara road) or from Astore/Chilim. Road open about June to September.",
        "highlights": ["Sheosar Lake", "Bara Pani", "Wildflowers in July", "Rama Meadows"],
        "lat": 35.03, "lng": 75.44,
    },
    "fairy-meadows": {
        "title": "Fairy Meadows",
        "tagline": "Face-to-face with Nanga Parbat (8,126 m)",
        "cover": f"{_WM}/3/35/Fairy_Meadows_and_the_view_of_Nanga_Parbat.jpg/1280px-Fairy_Meadows_and_the_view_of_Nanga_Parbat.jpg",
        "photo_credit": "Wikimedia Commons",
        "altitude_m": 3300, "best_months": [5, 6, 7, 8, 9, 10], "ideal_days": 2,
        "getting_there": "Local jeep from Raikot Bridge to Tato (about 1.5 h), then a 2-3 h hike.",
        "highlights": ["Nanga Parbat views", "Beyal Camp", "Base camp trek"],
        "lat": 35.388, "lng": 74.586,
    },
    "gilgit": {
        "title": "Gilgit & Naltar",
        "tagline": "The hub of the north, with Naltar's lakes and ski slopes",
        "cover": f"{_WM}/1/1d/Rakaposhi_view_from_Gilgit.jpg/1280px-Rakaposhi_view_from_Gilgit.jpg",
        "photo_credit": "Wikimedia Commons",
        "altitude_m": 1500, "best_months": list(range(1, 13)), "ideal_days": 1,
        "getting_there": "Flights from Islamabad, or the KKH (about 14-18 h by road).",
        "highlights": ["Naltar lakes", "Kargah Buddha", "Gilgit bazaar"],
        "lat": 35.9208, "lng": 74.308,
    },
    "ghizer": {
        "title": "Ghizer & Phander",
        "tagline": "Quiet blue lakes and the Shandur polo ground",
        "cover": f"{_WM}/5/5e/Phander_Lake_in_June_2017.jpg/1280px-Phander_Lake_in_June_2017.jpg",
        "photo_credit": "Wikimedia Commons",
        "altitude_m": 2900, "best_months": [5, 6, 7, 8, 9, 10], "ideal_days": 2,
        "getting_there": "About 4-5 h west of Gilgit on the Gilgit-Shandur road.",
        "highlights": ["Phander Lake", "Khalti Lake", "Shandur Polo Festival (July)"],
        "lat": 36.166, "lng": 72.942,
    },
}

# The order a road trip naturally flows through the regions (Skardu <-> Deosai <-> Astore/KKH <-> Gilgit <-> Hunza / Ghizer).
ROUTE_ORDER = ["skardu", "astore-deosai", "fairy-meadows", "gilgit", "hunza-nagar", "ghizer"]

SIGHT_CATEGORIES = {"lake", "fort", "viewpoint", "attraction", "waterfall", "park", "meadow", "valley", "pass",
                    "cafe", "handicraft", "museum", "city", "glacier", "camping"}
INTERESTS = {
    "lakes": {"lake", "glacier", "waterfall"},
    "history": {"fort", "museum", "city"},
    "views": {"viewpoint", "pass", "valley"},
    "nature": {"meadow", "park", "valley", "waterfall", "glacier", "camping"},
    "adventure": {"pass", "attraction", "glacier", "camping", "park"},
    "food_shopping": {"cafe", "handicraft"},
}
PACE = {"relaxed": 2, "balanced": 3, "packed": 4}
SLOTS = ["09:00", "11:30", "14:30", "17:00"]


def _months(p: Place) -> list[int]:
    return list((p.tags or {}).get("best_months") or [])


def _in_season(p: Place, month: int) -> bool:
    m = _months(p)
    return not m or month in m


@router.get("/destinations")
def destinations(month: int | None = Query(None, ge=1, le=12), db: Session = Depends(get_db)):
    """Destination cards for the home screen: photo, tagline, best season, what is open this month."""
    month = month or date.today().month
    out = []
    regions = {r.slug: r for r in db.scalars(select(Region))}
    for slug in ROUTE_ORDER:
        meta, r = DESTINATIONS[slug], regions.get(slug)
        places = []
        hotels = 0
        if r:
            places = db.scalars(select(Place).where(Place.region_id == r.id, Place.is_deleted.is_(False),
                                                    Place.approval == Status.approved)).all()
            hotels = len(db.scalars(select(Hotel.id).where(Hotel.region_id == r.id, Hotel.is_deleted.is_(False),
                                                           Hotel.approval == Status.approved)).all())
        sights = [p for p in places if p.category in SIGHT_CATEGORIES]
        out.append({
            "slug": slug, "region_id": r.id if r else None, **{k: v for k, v in meta.items()},
            "in_season": month in meta["best_months"],
            "sights_count": len(sights), "open_now_count": sum(1 for p in sights if _in_season(p, month)),
            "hotels_count": hotels,
            "top_places": [{"id": p.id, "name": p.name, "category": p.category}
                           for p in sorted(sights, key=lambda p: (not p.is_featured, p.name))[:4]],
        })
    return out


# ------------------------------------------------ smart itinerary
def _road_km(a: tuple[float, float], b: tuple[float, float]) -> float:
    """Mountain roads wind: about 1.5x the straight-line distance."""
    return haversine_km(a[0], a[1], b[0], b[1]) * 1.5


def _drive_hours(km: float) -> float:
    return round(km / 35, 1)  # ~35 km/h average on KKH / jeep roads


def _nearest_order(points: list[Place], start: tuple[float, float]) -> list[Place]:
    left, out, cur = list(points), [], start
    while left:
        nxt = min(left, key=lambda p: haversine_km(cur[0], cur[1], p.lat, p.lng))
        out.append(nxt)
        left.remove(nxt)
        cur = (nxt.lat, nxt.lng)
    return out


def _warnings(db: Session, slugs: list[str], month: int, days: int) -> list[str]:
    w = []
    winter = month in (11, 12, 1, 2, 3, 4)
    if "astore-deosai" in slugs and month not in (6, 7, 8, 9):
        w.append("Deosai road is normally closed outside June to September; that part of the plan may be impossible.")
    if "astore-deosai" in slugs:
        w.append("Camping and seasonal hotels inside Deosai are no longer allowed: plan it as a day trip.")
    if "hunza-nagar" in slugs and month in (12, 1, 2, 3, 4):
        w.append("Khunjerab Pass is closed in winter (opens about May 1).")
    if winter:
        w.append("Winter: Babusar Pass is closed, so drive via the Karakoram Highway. Carry warm layers and check road status daily.")
    if "skardu" in slugs:
        w.append("Flights to Skardu are weather-dependent; keep a spare day in case of cancellation.")
    if month in (7, 8):
        w.append("Monsoon (July-August) can cause landslides and floods; avoid driving after heavy rain.")
    if month != date.today().month:
        return w + (["Above 3,000 m, take it slow: drink water and watch for altitude sickness."] if days >= 4 else [])
    closed = db.scalars(select(RoadStatus).where(RoadStatus.status.in_(["closed", "blocked"]),
                                                 RoadStatus.approval == Status.approved)).all()
    for r in closed[:4]:
        w.append(f"Road closed now: {r.road_name}" + (f" ({r.note})" if r.note else ""))
    if days >= 4:
        w.append("Above 3,000 m, take it slow: drink water and watch for altitude sickness.")
    return w


def build_itinerary(db: Session, days: int, regions: list[str], month: int, interests: list[str], pace: str,
                    people: int = 2, hotel_level: str = "mid") -> dict:
    per_day = PACE.get(pace, 3)
    slugs = [s for s in ROUTE_ORDER if s in regions] or ["skardu"]
    region_rows = {r.slug: r for r in db.scalars(select(Region).where(Region.slug.in_(slugs)))}
    wanted = set().union(*(INTERESTS.get(i, set()) for i in interests)) if interests else set()

    # candidate sights per region, best first
    cands: dict[str, list[Place]] = {}
    for s in slugs:
        r = region_rows.get(s)
        if not r:
            continue
        ps = db.scalars(select(Place).where(Place.region_id == r.id, Place.is_deleted.is_(False),
                                            Place.approval == Status.approved,
                                            Place.category.in_(SIGHT_CATEGORIES))).all()
        ps = [p for p in ps if _in_season(p, month)]
        ps.sort(key=lambda p: (-(2 if p.category in wanted else 0) - (1 if p.is_featured else 0), p.name))
        cands[s] = ps
    requested = list(slugs)
    slugs = [s for s in slugs if cands.get(s)] or slugs[:1]
    dropped = [s for s in requested if s not in slugs]

    # buffer day for weather (flights / landslides) on longer trips
    buffer = 1 if days >= 5 else 0
    usable = max(days - buffer, 1)
    # share days by region weight (ideal days), at least 1 each, trimmed to fit
    weights = {s: DESTINATIONS[s]["ideal_days"] for s in slugs}
    alloc = {s: 1 for s in slugs}
    while sum(alloc.values()) > usable and len(alloc) > 1:
        alloc.pop(min(alloc, key=lambda s: weights[s]))
        slugs = [s for s in slugs if s in alloc]
    while sum(alloc.values()) < usable:
        s = max(slugs, key=lambda s: (len(cands.get(s, [])) / per_day - alloc[s], weights[s]))
        alloc[s] += 1

    out_days, day_no, total_km = [], 1, 0.0
    prev: tuple[float, float] | None = None
    for s in slugs:
        meta = DESTINATIONS[s]
        centre = (meta["lat"], meta["lng"])
        rid = region_rows[s].id if s in region_rows else -1
        stay = db.scalars(select(Hotel).where(Hotel.region_id == rid, Hotel.is_deleted.is_(False),
                                              Hotel.approval == Status.approved)
                          .order_by(Hotel.is_featured.desc(), Hotel.rating_avg.desc())).first()
        stops = _nearest_order(cands.get(s, [])[: alloc[s] * per_day], centre)
        for d in range(alloc[s]):
            items = []
            n = per_day
            if prev is not None and d == 0:
                km = _road_km(prev, centre)
                total_km += km
                items.append({"time": "08:00", "kind": "travel",
                              "title": f"Travel to {meta['title']}",
                              "notes": f"About {round(km)} km, roughly {_drive_hours(km)} h on the road. Leave early; don't drive after dark."})
                n = max(per_day - 1, 1)
            chunk, stops = stops[:n], stops[n:]
            chunk.sort(key=lambda p: p.category in ("cafe", "handicraft"))  # sights first, tea and shopping later
            cur = prev if (prev and d == 0) else centre
            for i, p in enumerate(chunk):
                total_km += _road_km(cur, (p.lat, p.lng))
                cur = (p.lat, p.lng)
                note = (p.tags or {}).get("season_note") or p.description
                items.append({"time": SLOTS[min(i + (1 if items and items[0]['kind'] == 'travel' else 0), 3)],
                              "kind": "sight", "title": p.name, "place_id": p.id, "category": p.category,
                              "lat": p.lat, "lng": p.lng, "notes": note})
            if not chunk:
                items.append({"time": "10:00", "kind": "free", "title": f"Explore {meta['title']} at your own pace",
                              "notes": "Local bazaar, cafés, or a rest day to acclimatise."})
            out_days.append({"day": day_no, "region": s, "region_title": meta["title"], "items": items,
                             "stay": ({"hotel_id": stay.id, "name": stay.name, "rating": stay.rating_avg}
                                      if stay else {"hotel_id": None, "name": f"Stay in {meta['title']}"})})
            day_no += 1
            prev = centre
    for _ in range(buffer):
        out_days.append({"day": day_no, "region": slugs[-1], "region_title": DESTINATIONS[slugs[-1]]["title"],
                         "items": [{"time": "09:00", "kind": "buffer", "title": "Spare day (weather / road buffer)",
                                    "notes": "Use it if a flight is cancelled or a road is blocked; otherwise relax or revisit a favourite spot."}],
                         "stay": out_days[-1]["stay"] if out_days else None})
        day_no += 1

    est = budget_calc(BudgetIn(days=days, people=people, hotel_level=hotel_level,
                               vehicle="jeep" if {"astore-deosai", "fairy-meadows"} & set(slugs) else "car",
                               distance_km=round(total_km)))
    return {
        "title": f"{days} days in " + ", ".join(DESTINATIONS[s]["title"].split(",")[0].split(" &")[0] for s in slugs),
        "days_count": days, "month": month, "pace": pace, "regions": slugs, "people": people,
        "distance_km": round(total_km), "days": out_days,
        "warnings": [f"{DESTINATIONS[s]['title']} was left out: its sights are closed or out of season that month."
                     for s in dropped] + _warnings(db, requested, month, days),
        "budget": est,
    }


@router.get("/itinerary/suggest")
def suggest(days: int = Query(5, ge=1, le=21), regions: str = "skardu", month: int | None = Query(None, ge=1, le=12),
            interests: str = "", pace: str = "balanced", people: int = Query(2, ge=1, le=50),
            hotel_level: str = "mid", db: Session = Depends(get_db)):
    """A day-by-day plan from our own places, respecting the month (season), pace and interests."""
    if hotel_level not in ("budget", "mid", "luxury"):
        hotel_level = "mid"
    return build_itinerary(db, days, [r.strip() for r in regions.split(",") if r.strip()],
                           month or date.today().month, [i.strip() for i in interests.split(",") if i.strip()],
                           pace, people, hotel_level)


class ItinerarySaveIn(BaseModel):
    days: int = Field(5, ge=1, le=21)
    regions: list[str] = ["skardu"]
    month: int | None = Field(None, ge=1, le=12)
    interests: list[str] = []
    pace: str = "balanced"
    people: int = Field(2, ge=1, le=50)
    hotel_level: str = "mid"
    start_date: date | None = None
    title: str | None = Field(None, max_length=200)


@router.post("/itinerary/save", status_code=201)
def save_itinerary(data: ItinerarySaveIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Turns a suggested plan into a trip in the planner (members, expenses and split then work as usual)."""
    month = data.month or (data.start_date.month if data.start_date else date.today().month)
    plan = build_itinerary(db, data.days, data.regions, month, data.interests, data.pace, data.people,
                           data.hotel_level if data.hotel_level in ("budget", "mid", "luxury") else "mid")
    t = Trip(owner_id=user.id, title=data.title or plan["title"], people=data.people,
             start_date=data.start_date,
             end_date=(data.start_date + timedelta(days=data.days - 1)) if data.start_date else None,
             notes="Planned with Smart Planner.\n" + "\n".join(f"- {w}" for w in plan["warnings"]))
    db.add(t)
    db.flush()
    for d in plan["days"]:
        for it in d["items"]:
            db.add(TripItem(trip_id=t.id, day=d["day"], time=it["time"], title=it["title"],
                            place_id=it.get("place_id"), notes=it.get("notes")))
        if d.get("stay") and d["stay"].get("hotel_id"):
            db.add(TripItem(trip_id=t.id, day=d["day"], time="20:00", title=f"Night at {d['stay']['name']}",
                            hotel_id=d["stay"]["hotel_id"]))
    db.commit()
    return trip_out(db, t)


# ------------------------------------------------ currency (free, no key)
_fx: dict[str, tuple[float, dict]] = {}
FX_TTL = 6 * 3600
FX_SHOW = ["PKR", "USD", "EUR", "GBP", "CNY", "AED", "SAR", "INR", "JPY", "CAD", "AUD"]


def _fetch_rates(base: str) -> dict:
    r = httpx.get(f"https://open.er-api.com/v6/latest/{base}", headers={"User-Agent": settings.USER_AGENT}, timeout=15)
    r.raise_for_status()
    data = r.json()
    if data.get("result") != "success":
        raise ValueError("bad response")
    return {"rates": data["rates"], "updated": data.get("time_last_update_utc")}


@router.get("/currency")
def currency(base: str = "USD"):
    """Exchange rates (updated daily) so travellers can convert to and from PKR. Cached for 6 hours."""
    base = base.upper()[:3]
    hit = _fx.get(base)
    if not hit or time.time() - hit[0] > FX_TTL:
        try:
            _fx[base] = (time.time(), _fetch_rates(base))
        except Exception as e:  # noqa: BLE001
            if not hit:
                raise HTTPException(502, f"Exchange rates unavailable: {e}") from e
    data = _fx[base][1]
    rates = {c: data["rates"][c] for c in FX_SHOW if c in data["rates"]}
    return {"base": base, "rates": rates, "updated": data["updated"], "source": "open.er-api.com"}
