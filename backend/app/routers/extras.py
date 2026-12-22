"""Travel tools: weather, emergency, trip share, guides, trip planner & group split,
budget, season, packing list, fuel along route, traveler posts, events, phrasebook,
referrals, lost & found. All free (Open-Meteo / MET Norway need no API key)."""
import secrets
from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import HTMLResponse
from sqlalchemy import extract, or_, select
from sqlalchemy.orm import Session

from .. import weather_service
from ..database import get_db
from ..models import (
    Booking, Event, Guide, LostFound, Place, PlacePost, Role, ShareLink, Status, Trip, TripExpense,
    TripItem, TripMember, User, utcnow,
)
from ..realtime import manager
from ..schemas import (
    BudgetIn, LocationIn, LostFoundIn, PostIn, ShareIn, TripExpenseIn, TripIn, TripItemIn, TripMemberIn,
    TripUpdate,
)
from ..security import current_user
from ..utils import get_or_404, haversine_km, to_dict
from .discover import route as osrm_route

router = APIRouter(prefix="/api", tags=["travel tools"])

# ------------------------------------------------ weather (Open-Meteo, free, no key)
WMO = {0: "Clear", 1: "Mostly clear", 2: "Partly cloudy", 3: "Overcast", 45: "Fog", 48: "Fog",
       51: "Light drizzle", 53: "Drizzle", 55: "Heavy drizzle", 61: "Light rain", 63: "Rain", 65: "Heavy rain",
       66: "Freezing rain", 67: "Freezing rain", 71: "Light snow", 73: "Snow", 75: "Heavy snow", 77: "Snow grains",
       80: "Showers", 81: "Showers", 82: "Violent showers", 85: "Snow showers", 86: "Heavy snow showers",
       95: "Thunderstorm", 96: "Thunderstorm, hail", 99: "Thunderstorm, hail"}


WEATHER_UNAVAILABLE = "Weather is unavailable right now. Tap to try again in a little while."


@router.get("/weather")
def weather(lat: float, lng: float):
    """Current weather, 7-day forecast and snow / heavy-rain alerts. Never fails with 5xx: when no provider
    answers it returns available:false with a friendly message (the app shows "tap to retry")."""
    try:
        data, stale = weather_service.get_forecast(lat, lng)
    except weather_service.WeatherUnavailable:
        return {"available": False, "message": WEATHER_UNAVAILABLE, "current": None, "daily": [], "alerts": []}
    except Exception:  # noqa: BLE001 - never a 5xx for weather
        return {"available": False, "message": WEATHER_UNAVAILABLE, "current": None, "daily": [], "alerts": []}
    cur = data.get("current") or {}
    daily, alerts = [], []
    for d in data.get("daily") or []:
        snow = d.get("snow_cm") or 0
        precip = d.get("precip_mm") or 0
        daily.append({"date": d["date"], "max_c": d.get("max_c"), "min_c": d.get("min_c"), "snow_cm": snow,
                      "precip_mm": precip, "description": WMO.get(d.get("weather_code"), "—")})
        if snow >= 5:
            alerts.append(f"Heavy snow ({snow:.0f} cm) expected on {d['date']}. Passes may close.")
        elif precip >= 20:
            alerts.append(f"Heavy rain on {d['date']}. Landslide risk on KKH and jeep tracks.")
    return {"available": True, "stale": stale, "source": data.get("source"),
            "current": {"temperature_c": cur.get("temperature_c"), "wind_kmh": cur.get("wind_kmh"),
                        "weather_code": cur.get("weather_code"),
                        "description": WMO.get(cur.get("weather_code"), "—")},
            "daily": daily, "alerts": alerts}


# ------------------------------------------------ emergency (cache this on the phone)
EMERGENCY_NUMBERS = [
    {"name": "Rescue 1122", "phone": "1122"}, {"name": "Police", "phone": "15"},
    {"name": "Edhi Ambulance", "phone": "115"}, {"name": "Motorway/Highway Police", "phone": "130"},
    {"name": "GB Tourism Police (Gilgit)", "phone": "1422"}, {"name": "Fire Brigade", "phone": "16"},
]


@router.get("/emergency")
def emergency(lat: float | None = None, lng: float | None = None, db: Session = Depends(get_db)):
    nearest = []
    if lat is not None and lng is not None:
        cats = ("hospital", "clinic", "police", "checkpost", "pharmacy")
        for p in db.scalars(select(Place).where(Place.category.in_(cats), Place.is_deleted.is_(False), Place.approval == Status.approved)):
            nearest.append({"id": p.id, "name": p.name, "category": p.category, "lat": p.lat, "lng": p.lng,
                            "phone": (p.tags or {}).get("phone"),
                            "distance_km": round(haversine_km(lat, lng, p.lat, p.lng), 2)})
        nearest.sort(key=lambda x: x["distance_km"])
    return {"numbers": EMERGENCY_NUMBERS, "nearest": nearest[:10]}


# ------------------------------------------------ live trip share
@router.post("/share", status_code=201)
def create_share(data: ShareIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    link = ShareLink(token=secrets.token_urlsafe(16), user_id=user.id, booking_id=data.booking_id,
                     expires_at=utcnow() + timedelta(hours=data.hours))
    db.add(link)
    db.commit()
    return {"token": link.token, "url": f"/s/{link.token}", "expires_at": link.expires_at.isoformat()}


@router.post("/share/{token}/location")
def share_location(token: str, data: LocationIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    link = db.scalar(select(ShareLink).where(ShareLink.token == token))
    if not link or link.user_id != user.id:
        raise HTTPException(404, "Share link not found")
    link.lat, link.lng = data.lat, data.lng
    db.commit()
    return {"ok": True}


@router.get("/share/{token}")
def view_share(token: str, db: Session = Depends(get_db)):
    link = db.scalar(select(ShareLink).where(ShareLink.token == token))
    if not link or link.expires_at < utcnow():
        raise HTTPException(404, "Link expired")
    u = db.get(User, link.user_id)
    return {"name": u.full_name, "lat": link.lat, "lng": link.lng,
            "updated_at": link.updated_at.isoformat() if link.updated_at else None}


share_page = APIRouter(tags=["travel tools"])


@share_page.get("/s/{token}", response_class=HTMLResponse)
def share_html(token: str):
    """Tiny public page with a Leaflet + OSM map that refreshes every 20 seconds."""
    return f"""<!doctype html><html><head><meta name=viewport content="width=device-width,initial-scale=1">
<title>Live trip</title><link rel=stylesheet href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
<script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
<style>body{{margin:0;font-family:sans-serif}}#m{{height:90vh}}#t{{padding:8px}}</style></head>
<body><div id=t>Loading…</div><div id=m></div><script>
const map=L.map('m').setView([35.92,74.31],8);
L.tileLayer('https://tile.openstreetmap.org/{{z}}/{{x}}/{{y}}.png',{{attribution:'© OpenStreetMap'}}).addTo(map);
let mk;async function load(){{const r=await fetch('/api/share/{token}');if(!r.ok){{t.innerText='Link expired';return}}
const d=await r.json();t.innerText=d.name+' · updated '+(d.updated_at||'never');
if(d.lat){{if(!mk)mk=L.marker([d.lat,d.lng]).addTo(map);mk.setLatLng([d.lat,d.lng]);map.setView([d.lat,d.lng],12)}}}}
load();setInterval(load,20000);</script></body></html>"""


# ------------------------------------------------ guides
@router.get("/guides")
def guides(category: str | None = None, db: Session = Depends(get_db)):
    stmt = select(Guide).order_by(Guide.category, Guide.title)
    if category:
        stmt = stmt.where(Guide.category == category)
    return [to_dict(g) for g in db.scalars(stmt)]


@router.get("/guides/{slug}")
def guide(slug: str, db: Session = Depends(get_db)):
    g = db.scalar(select(Guide).where(Guide.slug == slug))
    if not g:
        raise HTTPException(404, "Guide not found")
    return to_dict(g)


# ------------------------------------------------ trip planner + group trips
def _trip_access(db: Session, trip_id: int, user: User) -> Trip:
    t = get_or_404(db, Trip, trip_id)
    member = db.scalar(select(TripMember).where(TripMember.trip_id == t.id, TripMember.user_id == user.id))
    if t.owner_id != user.id and not member:
        raise HTTPException(403, "Not your trip")
    return t


def _member_ids(db: Session, t: Trip) -> list[int]:
    ids = [t.owner_id] + [m.user_id for m in db.scalars(select(TripMember).where(TripMember.trip_id == t.id))]
    return list(dict.fromkeys(ids))


def trip_out(db: Session, t: Trip) -> dict:
    items = db.scalars(select(TripItem).where(TripItem.trip_id == t.id).order_by(TripItem.day, TripItem.time)).all()
    expenses = db.scalars(select(TripExpense).where(TripExpense.trip_id == t.id)).all()
    members = [{"user_id": u.id, "name": u.full_name} for u in
               (db.get(User, i) for i in _member_ids(db, t)) if u]
    return {**to_dict(t), "items": [to_dict(i) for i in items], "members": members,
            "expenses": [to_dict(e) for e in expenses]}


@router.get("/trips")
def my_trips(user: User = Depends(current_user), db: Session = Depends(get_db)):
    member_trip_ids = select(TripMember.trip_id).where(TripMember.user_id == user.id)
    stmt = select(Trip).where(or_(Trip.owner_id == user.id, Trip.id.in_(member_trip_ids))).order_by(Trip.start_date)
    return [trip_out(db, t) for t in db.scalars(stmt)]


@router.post("/trips", status_code=201)
def create_trip(data: TripIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = Trip(**data.model_dump(), owner_id=user.id)
    db.add(t)
    db.commit()
    return trip_out(db, t)


@router.get("/trips/{trip_id}")
def get_trip(trip_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    return trip_out(db, _trip_access(db, trip_id, user))


@router.patch("/trips/{trip_id}")
def update_trip(trip_id: int, data: TripUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = _trip_access(db, trip_id, user)
    for k, v in data.model_dump(exclude_unset=True).items():
        setattr(t, k, v)
    db.commit()
    return trip_out(db, t)


@router.delete("/trips/{trip_id}", status_code=204)
def delete_trip(trip_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = _trip_access(db, trip_id, user)
    if t.owner_id != user.id:
        raise HTTPException(403, "Only the owner can delete")
    db.delete(t)
    db.commit()


@router.post("/trips/{trip_id}/items", status_code=201)
def add_item(trip_id: int, data: TripItemIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = _trip_access(db, trip_id, user)
    db.add(TripItem(trip_id=t.id, **data.model_dump()))
    db.commit()
    return trip_out(db, t)


@router.delete("/trips/{trip_id}/items/{item_id}")
def delete_item(trip_id: int, item_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = _trip_access(db, trip_id, user)
    item = db.get(TripItem, item_id)
    if item and item.trip_id == t.id:
        db.delete(item)
        db.commit()
    return trip_out(db, t)


@router.post("/trips/{trip_id}/members", status_code=201)
def add_member(trip_id: int, data: TripMemberIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = _trip_access(db, trip_id, user)
    key = data.email_or_phone.strip()
    friend = db.scalar(select(User).where(or_(User.email == key.lower(), User.phone == key)))
    if not friend:
        raise HTTPException(404, "No user with that email or phone. Ask them to sign up first.")
    if friend.id not in _member_ids(db, t):
        db.add(TripMember(trip_id=t.id, user_id=friend.id))
        db.commit()
    return trip_out(db, t)


@router.post("/trips/{trip_id}/expenses", status_code=201)
def add_expense(trip_id: int, data: TripExpenseIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    t = _trip_access(db, trip_id, user)
    payer = data.paid_by_user_id or user.id
    if payer not in _member_ids(db, t):
        raise HTTPException(400, "Payer is not in this trip")
    db.add(TripExpense(trip_id=t.id, title=data.title, amount=data.amount, paid_by_user_id=payer))
    db.commit()
    return trip_out(db, t)


@router.get("/trips/{trip_id}/split")
def split(trip_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Positive balance = others owe this person; negative = this person owes."""
    t = _trip_access(db, trip_id, user)
    ids = _member_ids(db, t)
    expenses = db.scalars(select(TripExpense).where(TripExpense.trip_id == t.id)).all()
    total = sum(e.amount for e in expenses)
    per_person = total / len(ids) if ids else 0
    paid = {i: 0.0 for i in ids}
    for e in expenses:
        paid[e.paid_by_user_id] = paid.get(e.paid_by_user_id, 0) + e.amount
    return {"total": round(total, 2), "per_person": round(per_person, 2),
            "balances": [{"user_id": i, "name": db.get(User, i).full_name,
                          "balance": round(paid.get(i, 0) - per_person, 2)} for i in ids]}


# ------------------------------------------------ budget calculator (PKR, rough 2026 GB prices; edit freely)
HOTEL_NIGHT = {"budget": 4000, "mid": 9000, "luxury": 25000}
VEHICLE_DAY = {"none": 0, "car": 9000, "jeep": 14000, "4x4": 20000}
KM_PER_LITRE = {"none": 0, "car": 12, "jeep": 7, "4x4": 8}
FUEL_PRICE = 270
MEAL = 900


@router.post("/budget")
def budget(data: BudgetIn):
    rooms = -(-data.people // 2)  # 2 people per room, round up
    nights = max(data.days - 1, 1)
    hotel = HOTEL_NIGHT[data.hotel_level] * rooms * nights
    vehicles = -(-data.people // 6) if data.vehicle != "none" else 0
    transport = VEHICLE_DAY[data.vehicle] * data.days * vehicles
    fuel = (data.distance_km / KM_PER_LITRE[data.vehicle] * FUEL_PRICE * vehicles) if data.vehicle != "none" else 0
    food = MEAL * data.meals_per_day * data.people * data.days
    other = 0.1 * (hotel + transport + fuel + food)  # entry tickets, tips, snacks
    total = hotel + transport + fuel + food + other
    r = lambda x: round(x, -1)
    return {"hotel": r(hotel), "transport": r(transport), "fuel": r(fuel), "food": r(food), "other": r(other),
            "total": r(total), "per_person": r(total / data.people), "currency": "PKR",
            "note": "Estimate only. Prices rise June to August."}


# ------------------------------------------------ best time to visit
@router.get("/places/{place_id}/season")
def season(place_id: int, db: Session = Depends(get_db)):
    p = get_or_404(db, Place, place_id)
    tags = p.tags or {}
    months = tags.get("best_months") or list(range(4, 11))
    return {"best_months": months, "note": tags.get("season_note"), "open_now": date.today().month in months}


# ------------------------------------------------ packing list
PACKING = {
    "base": [("CNIC / passport + copies", "documents", True), ("Cash (ATMs are rare)", "documents", True),
             ("Power bank", "electronics", True), ("Offline maps downloaded", "electronics", True),
             ("Sunscreen SPF 50", "health", True), ("Sunglasses", "clothing", True),
             ("Basic medicines + ORS", "health", True), ("Reusable water bottle", "gear", False)],
    "summer": [("Light jacket / fleece", "clothing", True), ("Cap", "clothing", False)],
    "spring": [("Warm jacket", "clothing", True), ("Rain jacket", "clothing", True)],
    "autumn": [("Warm jacket", "clothing", True), ("Gloves", "clothing", False)],
    "winter": [("Down jacket", "clothing", True), ("Thermal inners", "clothing", True),
               ("Gloves + woolen cap", "clothing", True), ("Snow boots", "clothing", True)],
    "trek": [("Trekking shoes", "gear", True), ("Diamox (ask a doctor)", "health", False),
             ("Headlamp", "gear", True), ("Trekking poles", "gear", False), ("Water purification tablets", "health", True)],
    "camping": [("Tent", "gear", True), ("Sleeping bag (-10°C)", "gear", True), ("Stove + gas", "gear", True)],
    "jeep_safari": [("Motion sickness tablets", "health", False), ("Dust mask / scarf", "clothing", True)],
    "city": [("Comfortable shoes", "clothing", True)],
}


@router.get("/packing")
def packing(season: str = "summer", activity: str = "city"):
    rows = PACKING["base"] + PACKING.get(season, []) + PACKING.get(activity, [])
    return {"items": [{"name": n, "category": c, "essential": e} for n, c, e in rows]}


# ------------------------------------------------ fuel stops along route
@router.get("/route/fuel")
def fuel_along_route(from_lat: float, from_lng: float, to_lat: float, to_lng: float, db: Session = Depends(get_db)):
    r = osrm_route(from_lat, from_lng, to_lat, to_lng)
    geom = r["geometry"]
    # cumulative km at each geometry point (sample every ~20th point to stay fast)
    step = max(len(geom) // 400, 1)
    pts, cum, acc = [], [], 0.0
    for i in range(0, len(geom), step):
        if pts:
            acc += haversine_km(pts[-1][0], pts[-1][1], geom[i][0], geom[i][1])
        pts.append(geom[i])
        cum.append(acc)
    stations = []
    for p in db.scalars(select(Place).where(Place.category == "fuel", Place.is_deleted.is_(False), Place.approval == Status.approved)):
        best = min(range(len(pts)), key=lambda k: haversine_km(p.lat, p.lng, pts[k][0], pts[k][1]))
        if haversine_km(p.lat, p.lng, pts[best][0], pts[best][1]) <= 2:
            stations.append({"name": p.name, "lat": p.lat, "lng": p.lng, "km_from_start": round(cum[best], 1)})
    stations.sort(key=lambda s: s["km_from_start"])
    marks = [0] + [s["km_from_start"] for s in stations] + [round(acc, 1)]
    gap = max((b - a for a, b in zip(marks, marks[1:])), default=0)
    return {"distance_km": r["distance_km"], "stations": stations, "longest_gap_km": round(gap, 1)}


# ------------------------------------------------ traveler posts (photos & tips)
@router.get("/places/{place_id}/posts")
def place_posts(place_id: int, db: Session = Depends(get_db)):
    rows = db.execute(select(PlacePost, User.full_name).join(User, User.id == PlacePost.user_id).where(
        PlacePost.place_id == place_id, PlacePost.approval == Status.approved).order_by(PlacePost.created_at.desc()))
    return [{**to_dict(p), "author_name": n} for p, n in rows]


@router.post("/places/{place_id}/posts", status_code=201)
def add_post(place_id: int, data: PostIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    get_or_404(db, Place, place_id)
    p = PlacePost(place_id=place_id, user_id=user.id, **data.model_dump())
    db.add(p)
    db.commit()
    return to_dict(p)


# ------------------------------------------------ events
@router.get("/events")
def events(month: int | None = None, db: Session = Depends(get_db)):
    stmt = select(Event).order_by(Event.start_date)
    if month:
        stmt = stmt.where(extract("month", Event.start_date) == month)
    else:
        stmt = stmt.where(or_(Event.end_date >= date.today(), Event.start_date >= date.today()))
    return [to_dict(e) for e in db.scalars(stmt)]


# ------------------------------------------------ phrasebook
PHRASES = [
    ("Hello", "السلام علیکم (Assalam o Alaikum)", "Assalam o Alaikum", "Assalam o Alaikum"),
    ("Thank you", "شکریہ (Shukriya)", "Shukriya", "Bas Bara"),
    ("How much?", "کتنے کا ہے؟ (Kitne ka hai?)", "Tsam yod?", "Ama bilai?"),
    ("Where is the hotel?", "ہوٹل کہاں ہے؟ (Hotel kahan hai?)", "Hotel ga yod?", "Hotel amulo bilai?"),
    ("Water", "پانی (Pani)", "Chhu", "Tsil"),
    ("Food", "کھانا (Khana)", "Zan", "Shapik"),
    ("Help!", "مدد! (Madad!)", "Madad!", "Madad!"),
    ("Doctor", "ڈاکٹر (Doctor)", "Doctor", "Doctor"),
    ("Road is closed?", "سڑک بند ہے؟ (Sarak band hai?)", "Lam band yod?", "Gan band bila?"),
    ("Good / Nice", "اچھا (Acha)", "Lyakhmo", "Shua"),
]


@router.get("/phrasebook")
def phrasebook():
    """Local-language lines are simple approximations; ask locals to refine them in the admin panel."""
    return [{"english": e, "urdu": u, "balti": b, "burushaski": bu} for e, u, b, bu in PHRASES]


# ------------------------------------------------ referrals
@router.get("/referral")
def referral(user: User = Depends(current_user), db: Session = Depends(get_db)):
    invited = db.scalars(select(User.id).where(User.referred_by_id == user.id)).all()
    return {"code": user.referral_code, "invited_count": len(invited), "reward_points": len(invited) * 50,
            "loyalty_points": user.loyalty_points}


# ------------------------------------------------ lost & found
@router.get("/lost-found")
def lost_found(kind: str | None = None, q: str | None = None, db: Session = Depends(get_db)):
    stmt = select(LostFound).where(LostFound.is_resolved.is_(False)).order_by(LostFound.created_at.desc())
    if kind:
        stmt = stmt.where(LostFound.kind == kind)
    if q:
        stmt = stmt.where(or_(LostFound.title.ilike(f"%{q}%"), LostFound.place_name.ilike(f"%{q}%")))
    return [to_dict(x) for x in db.scalars(stmt.limit(200))]


@router.post("/lost-found", status_code=201)
def add_lost_found(data: LostFoundIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    item = LostFound(user_id=user.id, **data.model_dump())
    if data.booking_id:
        b = get_or_404(db, Booking, data.booking_id)
        if user.id not in (b.user_id, b.partner_id):
            raise HTTPException(403, "Not your booking")
        other = b.partner_id if user.id == b.user_id else b.user_id
        from ..utils import notify
        notify(db, other, f"{data.kind.title()} item reported", data.title, {"booking_id": b.id})
    db.add(item)
    db.commit()
    return to_dict(item)


@router.post("/lost-found/{item_id}/resolve")
def resolve_lost_found(item_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    item = get_or_404(db, LostFound, item_id)
    if item.user_id != user.id and user.role not in (Role.admin, Role.support):
        raise HTTPException(403, "Not yours")
    item.is_resolved = True
    db.commit()
    return to_dict(item)
