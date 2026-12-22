"""Flight-delay predictor (Skardu / Gilgit / Islamabad flying weather), the "Ask Skardu" travel assistant,
a permit checker and the public privacy policy page. Free stack: Open-Meteo + our own data, no paid AI."""
import re
from datetime import date, datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from fastapi.responses import HTMLResponse
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Guide, Hotel, Region, RoadStatus, Status, Trek
from .explore import DESTINATIONS, build_itinerary
from .extras import EMERGENCY_NUMBERS, WMO, _cached_get

router = APIRouter(prefix="/api", tags=["assistant & flights"])
public = APIRouter(tags=["public pages"])

PKT = timezone(timedelta(hours=5))

# ------------------------------------------------ flight-delay predictor
AIRPORTS = [
    {"code": "KDU", "name": "Skardu", "lat": 35.335, "lng": 75.536},
    {"code": "GIL", "name": "Gilgit", "lat": 35.919, "lng": 74.334},
    {"code": "ISB", "name": "Islamabad", "lat": 33.549, "lng": 72.825},
]
BAD_CODES = {45, 48, 65, 67, 73, 75, 77, 82, 86, 95, 96, 99}
MEH_CODES = {51, 53, 55, 61, 63, 66, 71, 80, 81, 85}


def flying_risk(cloud: float, vis_m: float, gust: float, code: int, mountain: bool) -> tuple[str, list[str]]:
    """Visual-approach airports in the mountains (Skardu, Gilgit) need clear skies; Islamabad is far more tolerant."""
    reasons, score = [], 0
    vis_km = (vis_m or 0) / 1000
    if mountain:
        if cloud >= 70:
            score += 2; reasons.append(f"cloud cover {cloud:.0f}%")
        elif cloud >= 40:
            score += 1; reasons.append(f"cloud cover {cloud:.0f}%")
        if vis_km < 5:
            score += 2; reasons.append(f"visibility {vis_km:.1f} km")
        elif vis_km < 10:
            score += 1; reasons.append(f"visibility {vis_km:.1f} km")
    elif vis_km < 1.5:
        score += 2; reasons.append(f"fog, visibility {vis_km:.1f} km")
    if gust >= 50:
        score += 2; reasons.append(f"gusts {gust:.0f} km/h")
    elif gust >= 35:
        score += 1; reasons.append(f"gusts {gust:.0f} km/h")
    if code in BAD_CODES:
        score += 2; reasons.append(WMO.get(code, "bad weather").lower())
    elif code in MEH_CODES and mountain:
        score += 1; reasons.append(WMO.get(code, "showers").lower())
    level = "high" if score >= 3 else "medium" if score >= 1 else "low"
    return level, reasons


def _airport_outlook(a: dict) -> dict:
    data = _cached_get("https://api.open-meteo.com/v1/forecast", {
        "latitude": a["lat"], "longitude": a["lng"], "timezone": "Asia/Karachi", "forecast_days": 2,
        "current": "temperature_2m,cloud_cover,visibility,wind_gusts_10m,weather_code",
        "hourly": "cloud_cover,visibility,wind_gusts_10m,weather_code",
    })
    mountain = a["code"] != "ISB"
    cur = data.get("current", {})
    now_level, now_why = flying_risk(cur.get("cloud_cover") or 0, cur.get("visibility") or 20000,
                                     cur.get("wind_gusts_10m") or 0, cur.get("weather_code") or 0, mountain)
    # flights to the north leave in the morning: look at 07:00-11:00 of the next morning window
    h = data.get("hourly", {})
    now = datetime.now(PKT)
    target = now.date() if now.hour < 9 else now.date() + timedelta(days=1)
    worst, worst_why = "low", []
    rank = {"low": 0, "medium": 1, "high": 2}
    for i, t in enumerate(h.get("time", [])):
        if not t.startswith(target.isoformat()) or not (7 <= int(t[11:13]) <= 11):
            continue
        lvl, why = flying_risk(h["cloud_cover"][i] or 0, h["visibility"][i] if h["visibility"][i] is not None else 20000,
                               h["wind_gusts_10m"][i] or 0, h["weather_code"][i] or 0, mountain)
        if rank[lvl] > rank[worst]:
            worst, worst_why = lvl, why
    return {
        "code": a["code"], "name": a["name"],
        "now": {"temperature_c": cur.get("temperature_2m"), "cloud_cover": cur.get("cloud_cover"),
                "visibility_km": round((cur.get("visibility") or 0) / 1000, 1), "gusts_kmh": cur.get("wind_gusts_10m"),
                "description": WMO.get(cur.get("weather_code"), "—"), "risk": now_level, "reasons": now_why},
        "next_morning": {"date": target.isoformat(), "risk": worst, "reasons": worst_why},
    }


@router.get("/flights/conditions")
def flight_conditions():
    """Chance of weather delays for the morning flights to Skardu and Gilgit. An estimate, not airline data."""
    out = []
    for a in AIRPORTS:
        try:
            out.append(_airport_outlook(a))
        except Exception:  # noqa: BLE001 - one airport failing shouldn't hide the others
            out.append({"code": a["code"], "name": a["name"], "unavailable": True})
    return {"airports": out,
            "note": "Estimate from Open-Meteo weather. Skardu and Gilgit need clear skies; always confirm with PIA. "
                    "Keep a spare day in your plan."}


# ------------------------------------------------ permit checker
PERMIT_RULES = [  # keywords, answer
    (("k2", "concordia", "baltoro", "gondogoro", "askoli", "masherbrum", "broad peak", "gasherbrum"),
     "restricted", "Restricted zone (starts at Askoli). Foreigners need a trekking permit filed by a licensed tour "
     "operator, with a licensed guide and porters. Pakistanis need a permit too. Allow several weeks."),
    (("snow lake", "biafo", "hispar"), "restricted",
     "Usually treated as restricted: arrange a permit and licensed guide through a registered operator."),
    (("shimshal", "chapursan", "khunjerab", "near china", "line of control", "loc"), "check",
     "Border areas: some parts need permission. Check with your operator or the GB Tourism Department before going."),
    (("deosai", "fairy meadows", "nanga parbat base", "rakaposhi base", "rush lake", "patundas", "naltar",
      "hunza", "skardu", "shigar", "khaplu", "astore", "attabad", "passu", "gilgit", "ghizer", "phander"), "open",
     "Open area: no permit or NOC needed. Foreigners carry a passport and register when asked at checkposts."),
]


def permit_check(text: str) -> dict | None:
    t = text.lower()
    for words, status, answer in PERMIT_RULES:
        hit = next((w for w in words if w in t), None)
        if hit:
            return {"place": hit.title(), "status": status, "answer": answer}
    return None


@router.get("/permits/check")
def permits(q: str):
    r = permit_check(q)
    if not r:
        return {"place": q, "status": "unknown",
                "answer": "I don't know this one yet. Peaks above 6,500 m and treks near the borders need permits; ask a licensed operator."}
    return r


# ------------------------------------------------ "Ask Skardu" assistant
MONTHS = {m: i for i, m in enumerate(["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"], 1)}
REGION_WORDS = {
    "skardu": "skardu", "shigar": "skardu", "khaplu": "skardu", "kachura": "skardu", "shangrila": "skardu",
    "deosai": "astore-deosai", "astore": "astore-deosai", "rama": "astore-deosai",
    "fairy": "fairy-meadows", "nanga": "fairy-meadows",
    "gilgit": "gilgit", "naltar": "gilgit",
    "hunza": "hunza-nagar", "nagar": "hunza-nagar", "attabad": "hunza-nagar", "passu": "hunza-nagar", "karimabad": "hunza-nagar",
    "ghizer": "ghizer", "phander": "ghizer", "shandur": "ghizer",
}
INTEREST_WORDS = {"lake": "lakes", "fort": "history", "history": "history", "view": "views", "hike": "adventure",
                  "trek": "adventure", "adventure": "adventure", "nature": "nature", "meadow": "nature",
                  "food": "food_shopping", "shopping": "food_shopping"}
GUIDE_TOPICS = [
    (("atm", "cash", "money", "card", "paisa", "currency"), "money-atms-cash"),
    (("sim", "signal", "internet", "network", "jazz", "scom", "zong", "telenor"), "sim-connectivity"),
    (("best time", "when to", "season", "month", "mosam", "weather in"), "best-time-to-visit"),
    (("altitude", "sickness", "breath", "headache"), "altitude-sickness"),
    (("culture", "dress", "etiquette", "photo of"), "local-culture"),
    (("how to reach", "how to get", "get to skardu", "reach skardu", "by road", "by air", "bus to"), "getting-to-skardu"),
]

HELP = ("I can help with things like:\n"
        "- \"Plan 5 days in Skardu and Hunza in October\"\n"
        "- \"Will my Skardu flight be delayed?\"\n"
        "- \"Do I need a permit for K2 base camp?\"\n"
        "- \"Is Babusar open?\"\n"
        "- \"Hotels in Hunza\"\n"
        "- \"Where are ATMs?\" or \"Which SIM works?\"\n"
        "- \"Emergency numbers\"")


class AskIn(BaseModel):
    message: str = Field(min_length=1, max_length=500)


def _first_lines(md: str, n: int = 6) -> str:
    lines = [l for l in md.splitlines() if l.strip() and not l.startswith("#")]
    return "\n".join(lines[:n])


def answer(db: Session, text: str) -> dict:
    t = " " + text.lower().strip() + " "
    actions: list[dict] = []

    def act(label: str, route: str, args=None):
        actions.append({"label": label, "route": route, **({"arguments": args} if args is not None else {})})

    regions = list(dict.fromkeys(v for k, v in REGION_WORDS.items() if k in t))

    # emergency first: never make someone in trouble read a plan
    if any(w in t for w in ("emergency", "sos", "rescue", "help me", "accident", "injured", "1122", "police")):
        nums = ", ".join(f"{n['name']} {n['phone']}" for n in EMERGENCY_NUMBERS[:4])
        act("Open SOS", "/tools/emergency")
        return {"intent": "emergency", "reply": f"In an emergency call **Rescue 1122**. Other numbers: {nums}. "
                                                 "The SOS screen sends your location to our support team.", "actions": actions}

    if any(w in t for w in ("flight", "plane", "pia", "airport", "fly ", "flying")):
        fc = flight_conditions()
        lines = []
        for a in fc["airports"]:
            if a.get("unavailable"):
                continue
            nm = a["next_morning"]
            why = f" ({', '.join(nm['reasons'])})" if nm["reasons"] else ""
            lines.append(f"- **{a['name']}**: {nm['risk']} chance of delay on {nm['date']} morning{why}")
        act("Flight conditions", "/tools/flights")
        return {"intent": "flights", "reply": "Morning flying weather:\n" + "\n".join(lines) + "\n\n" + fc["note"],
                "actions": actions}

    if any(w in t for w in ("permit", "noc", "allowed", "restricted", "foreigner")):
        r = permit_check(t)
        if r:
            act("Permits guide", "/tools/guides/detail", "foreigners-noc-permits")
            return {"intent": "permit", "reply": f"**{r['place']}**: {r['answer']}", "permit": r, "actions": actions}
        g = db.scalar(select(Guide).where(Guide.slug == "foreigners-noc-permits"))
        act("Permits guide", "/tools/guides/detail", "foreigners-noc-permits")
        return {"intent": "permit", "reply": _first_lines(g.body_markdown if g else "Most of GB needs no NOC."), "actions": actions}

    days_m = re.search(r"(\d{1,2})\s*(day|din|night)", t)
    if not days_m and any(w in t for w in ("road", " open", "closed", "babusar", "kkh", "khunjerab", "sarak", "highway", " pass ")):
        roads = db.scalars(select(RoadStatus).where(RoadStatus.approval == Status.approved,
                                                    RoadStatus.is_deleted.is_(False))).all()
        named = [r for r in roads if any(w in r.road_name.lower() for w in t.split() if len(w) > 3)] or roads
        lines = [f"- **{r.road_name}**: {r.status}" + (f" ({r.note})" if r.note else "") for r in named[:6]]
        act("Road status", "/roads")
        return {"intent": "roads", "reply": "Latest road status:\n" + "\n".join(lines), "actions": actions}

    is_plan = any(w in t for w in ("plan", "itinerary", "trip", "safar", "tour")) or days_m
    if is_plan and not any(w in t for w in ("hotel", "stay")):
        days = min(max(int(days_m.group(1)), 1), 21) if days_m else 5
        month = next((i for m, i in MONTHS.items() if f" {m}" in t), date.today().month)
        interests = list(dict.fromkeys(v for k, v in INTEREST_WORDS.items() if k in t))
        pace = "relaxed" if any(w in t for w in ("relax", "slow", "family", "kids", "elderly")) else \
            "packed" if any(w in t for w in ("packed", "fast", "maximum")) else "balanced"
        people_m = re.search(r"(\d{1,2})\s*(people|persons|friends|of us|adults|log)", t)
        people = int(people_m.group(1)) if people_m else 2
        plan = build_itinerary(db, days, regions or ["skardu"], month, interests, pace, people)
        summary = "\n".join(f"- Day {d['day']}: " + ", ".join(i["title"] for i in d["items"]) for d in plan["days"])
        b = plan["budget"]
        act("Open in Smart Planner", "/tools/smart-planner", plan["regions"][0])
        return {"intent": "plan",
                "reply": f"**{plan['title']}** ({plan['distance_km']} km on the road, about Rs {b['total']:,.0f} for "
                         f"{people}):\n{summary}" + (f"\n\nHeads up: {plan['warnings'][0]}" if plan["warnings"] else ""),
                "plan": plan, "actions": actions}

    if any(w in t for w in ("hotel", "stay", "guest house", "guesthouse", "room", "camp")):
        q = select(Hotel).where(Hotel.is_deleted.is_(False), Hotel.approval == Status.approved)
        if regions:
            ids = [r.id for r in db.scalars(select(Region).where(Region.slug.in_(regions)))]
            q = q.where(Hotel.region_id.in_(ids))
        hotels = db.scalars(q.order_by(Hotel.is_featured.desc(), Hotel.rating_avg.desc()).limit(5)).all()
        act("Browse hotels", "/hotels")
        if not hotels:
            return {"intent": "hotels", "reply": "No listed hotels there yet. Browse all hotels or try a nearby town.",
                    "actions": actions}
        lines = [f"- **{h.name}**" + (f", {h.city}" if h.city else "") +
                 (f" ({h.rating_avg:.1f}★)" if h.rating_count else "") for h in hotels]
        return {"intent": "hotels", "reply": "Top stays:\n" + "\n".join(lines), "actions": actions}

    if any(w in t for w in ("trek", "hike", "base camp", "hiking")):
        treks = db.scalars(select(Trek).where(Trek.is_deleted.is_(False)).order_by(Trek.days)).all()
        lines = [f"- **{k.name}**: {k.difficulty}, {k.days} days, up to {k.max_altitude_m} m" for k in treks[:6]]
        act("All treks", "/treks")
        return {"intent": "treks", "reply": "Popular treks:\n" + "\n".join(lines), "actions": actions}

    for words, slug in GUIDE_TOPICS:
        if any(w in t for w in words):
            g = db.scalar(select(Guide).where(Guide.slug == slug))
            if g:
                act("Read the full guide", "/tools/guides/detail", slug)
                return {"intent": "guide", "reply": f"**{g.title}**\n{_first_lines(g.body_markdown)}", "actions": actions}

    if any(w in t for w in ("rate", "dollar", "usd", "euro", "exchange", "convert")):
        act("Currency converter", "/tools/currency")
        return {"intent": "currency", "reply": "Open the currency converter for today's PKR rates (it works offline too).",
                "actions": actions}

    if regions:
        d = DESTINATIONS[regions[0]]
        act(f"Plan a trip to {d['title'].split(',')[0]}", "/tools/smart-planner", regions[0])
        return {"intent": "destination",
                "reply": f"**{d['title']}**: {d['tagline']}. Best months are "
                         f"{', '.join(datetime(2000, m, 1).strftime('%b') for m in d['best_months'][:1])} to "
                         f"{datetime(2000, d['best_months'][-1], 1).strftime('%b')}. Highlights: {', '.join(d['highlights'])}. "
                         f"Getting there: {d['getting_there']}", "actions": actions}

    return {"intent": "help", "reply": HELP, "actions": actions}


@router.post("/assistant")
def ask(data: AskIn, db: Session = Depends(get_db)):
    return answer(db, data.message)


# ------------------------------------------------ privacy policy (needed for the Play Store listing)
@public.get("/privacy", response_class=HTMLResponse)
def privacy():
    return """<!doctype html><html><head><meta name=viewport content="width=device-width,initial-scale=1">
<title>Skardu Travel - Privacy Policy</title><style>body{font-family:system-ui,sans-serif;max-width:720px;margin:auto;
padding:24px;line-height:1.6;color:#1b2733}h1{color:#0E6BA8}</style></head><body>
<h1>Skardu Travel Privacy Policy</h1><p>Last updated: December 2026</p>
<h2>What we collect</h2><ul>
<li>Account details you give us: name, email or phone, and optional profile fields.</li>
<li>Bookings, trips, reviews, messages and photos you add in the app.</li>
<li>Your location, only when you use the map, nearby places, live trip sharing, rides or SOS.</li>
<li>Basic technical data needed to run the service (device type, app version, error logs).</li></ul>
<h2>How we use it</h2><ul>
<li>To make and manage bookings with hotels, drivers and guides, and to let you chat with them.</li>
<li>To keep you safe: SOS alerts go to our support team, and trip links go to people you choose.</li>
<li>To improve the app. We do not sell your data and we show no third-party ads.</li></ul>
<h2>Who we share it with</h2><p>Only the partner you book with (your name, contact and booking details), people you send a
trip link to, and service providers we need to run the app (hosting, maps, weather). Rescue services if you send an SOS.</p>
<h2>Your choices</h2><p>You can edit your profile, delete trips and reviews, and ask us to delete your account and data at
any time from the app or by email. Location access can be turned off in your phone's settings.</p>
<h2>Children</h2><p>The app is not intended for children under 13.</p>
<h2>Contact</h2><p>muhammadalamrush044@gmail.com</p></body></html>"""
