"""Starter content for Gilgit-Baltistan. Runs once on an empty database.
Coordinates are approximate; import full POIs with scripts/import_osm.py."""
from datetime import date

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .models import Event, Guide, Offer, PromoCode, Place, Region, Role, RoadStatus, Status, Trek, User, Vehicle

REGIONS = [
    ("Gilgit", "gilgit", 35.6, 74.0, 36.2, 74.8),
    ("Hunza-Nagar", "hunza-nagar", 36.0, 74.2, 37.1, 75.6),
    ("Skardu-Shigar-Khaplu", "skardu", 34.9, 75.0, 35.9, 76.9),
    ("Astore-Deosai", "astore-deosai", 34.7, 74.5, 35.5, 75.7),
    ("Ghizer", "ghizer", 35.9, 72.5, 36.8, 74.0),
    ("Fairy Meadows-Nanga Parbat", "fairy-meadows", 35.2, 74.3, 35.6, 74.8),
]

PLACES = [  # name, category, lat, lng, region_slug, best_months, note
    ("Attabad Lake", "lake", 36.3236, 74.8676, "hunza-nagar", [4, 5, 6, 7, 8, 9, 10], "Turquoise May to October; boating in summer"),
    ("Baltit Fort", "fort", 36.3262, 74.6693, "hunza-nagar", list(range(3, 12)), None),
    ("Altit Fort", "fort", 36.3159, 74.6813, "hunza-nagar", list(range(3, 12)), None),
    ("Eagle's Nest Duikar", "viewpoint", 36.3401, 74.7172, "hunza-nagar", list(range(4, 11)), "Best at sunrise"),
    ("Passu Cones", "viewpoint", 36.4620, 74.8890, "hunza-nagar", list(range(1, 13)), None),
    ("Hussaini Suspension Bridge", "attraction", 36.4285, 74.8778, "hunza-nagar", list(range(4, 11)), None),
    ("Khunjerab Pass", "pass", 36.8500, 75.4270, "hunza-nagar", [5, 6, 7, 8, 9, 10, 11], "Open about May 1 to Nov 30"),
    ("Shangrila Resort Lake (Lower Kachura)", "lake", 35.4196, 75.4467, "skardu", list(range(4, 11)), None),
    ("Upper Kachura Lake", "lake", 35.4290, 75.4325, "skardu", list(range(5, 11)), None),
    ("Shigar Fort", "fort", 35.4231, 75.7382, "skardu", list(range(4, 11)), None),
    ("Khaplu Palace", "fort", 35.1580, 76.3360, "skardu", list(range(4, 11)), None),
    ("Sarfaranga Cold Desert", "attraction", 35.3740, 75.7120, "skardu", list(range(4, 11)), None),
    ("Manthokha Waterfall", "waterfall", 34.9640, 76.0770, "skardu", list(range(5, 10)), None),
    ("Deosai National Park", "park", 35.0300, 75.4400, "astore-deosai", [6, 7, 8, 9], "Road open only June to September"),
    ("Sheosar Lake", "lake", 34.9900, 75.2280, "astore-deosai", [6, 7, 8, 9], None),
    ("Rama Meadows", "meadow", 35.3470, 74.8130, "astore-deosai", [6, 7, 8, 9], None),
    ("Fairy Meadows", "meadow", 35.3880, 74.5860, "fairy-meadows", [5, 6, 7, 8, 9, 10], "Jeep from Raikot Bridge to Tato, then 2-3 h hike"),
    ("Raikot Bridge", "transport", 35.4890, 74.5900, "fairy-meadows", list(range(1, 13)), None),
    ("Naltar Valley", "valley", 36.1600, 74.1900, "gilgit", list(range(1, 13)), "Ski resort in winter, lakes in summer"),
    ("Gilgit City", "city", 35.9208, 74.3080, "gilgit", list(range(1, 13)), None),
    ("Phander Lake", "lake", 36.1660, 72.9420, "ghizer", list(range(5, 11)), None),
    ("Shandur Pass", "pass", 36.0700, 72.5300, "ghizer", [6, 7, 8, 9], "Shandur Polo Festival in July"),
    ("DHQ Hospital Gilgit", "hospital", 35.9190, 74.3080, "gilgit", list(range(1, 13)), None),
    ("DHQ Hospital Skardu", "hospital", 35.2970, 75.6350, "skardu", list(range(1, 13)), None),
    ("Aliabad Hospital (Hunza)", "hospital", 36.3080, 74.6150, "hunza-nagar", list(range(1, 13)), None),
    ("PSO Fuel Station Aliabad", "fuel", 36.3050, 74.6200, "hunza-nagar", list(range(1, 13)), None),
    ("Fuel Station Jaglot", "fuel", 35.6870, 74.6150, "gilgit", list(range(1, 13)), None),
    ("Fuel Station Chilas", "fuel", 35.4200, 74.0940, "fairy-meadows", list(range(1, 13)), None),
    ("Cafe de Hunza", "cafe", 36.3180, 74.6600, "hunza-nagar", list(range(4, 11)), "Famous walnut cake"),
    ("Hunza Handicrafts Karimabad", "handicraft", 36.3220, 74.6640, "hunza-nagar", list(range(4, 11)), None),
]

ROADS = [
    ("Karakoram Highway (Islamabad-Gilgit)", "open", "Check Besham-Chilas for landslides after rain"),
    ("Babusar Pass (Naran-Chilas)", "closed", "Closed for winter, usually reopens June"),
    ("Skardu Road (S-1)", "open", None),
    ("Deosai Plains Road", "closed", "Open only June to September"),
    ("Khunjerab Pass", "closed", "Closed in winter, reopens around May 1"),
    ("Shandur Pass", "closed", "Snowbound in winter"),
]

TREKS = [
    ("Fairy Meadows to Nanga Parbat Base Camp", "fairy-meadows", "moderate", 14, 900, 3967, 2, 35.3880, 74.5860),
    ("Rakaposhi Base Camp (Minapin)", "hunza-nagar", "moderate", 16, 1300, 3500, 2, 36.1890, 74.5790),
    ("Patundas Meadows", "hunza-nagar", "hard", 20, 1600, 4200, 3, 36.4620, 74.8890),
    ("K2 Base Camp via Concordia", "skardu", "extreme", 160, 3500, 5150, 14, 35.6950, 75.8200),
    ("Rush Lake", "hunza-nagar", "hard", 30, 2000, 4694, 4, 36.1850, 74.6350),
]

GUIDES = [
    ("foreigners-noc-permits", "Foreigners: NOC, permits and checkposts", "foreigners",
     "## What foreigners need\n- Valid passport and Pakistan visa; keep **several photocopies** for checkposts.\n"
     "- Most of GB (Hunza, Skardu, Gilgit, Fairy Meadows) needs **no NOC** for tourists.\n"
     "- **Restricted zones** (near the Line of Control, parts of Baltoro/K2 region, peaks above 6,500 m) need a "
     "permit through a registered tour operator and the Ministry of Tourism / GB Tourism Department.\n"
     "- Register at checkposts when asked; police may assign an escort on some stretches.\n"
     "- Rules change; confirm with GB Tourism (gbtourism.gov.pk) before you go."),
    ("altitude-sickness", "Altitude sickness: stay safe above 3,000 m", "altitude",
     "## Signs\nHeadache, nausea, dizziness, poor sleep, breathlessness at rest.\n\n## Prevention\n"
     "- Climb slowly: above 3,000 m, sleep no more than 300-500 m higher each night.\n- Drink water, no alcohol.\n"
     "- Take a rest day every 3-4 days.\n\n## Danger\nConfusion, can't walk straight, coughing pink froth: "
     "**descend immediately** and call Rescue 1122."),
    ("road-safety-kkh", "Driving the KKH and jeep tracks", "safety",
     "- Don't drive after dark.\n- After heavy rain, expect landslides between Besham and Chilas.\n"
     "- Fill fuel at every chance; stations are far apart beyond Sost and on the Skardu-Khaplu road.\n"
     "- Hire local jeep drivers for Fairy Meadows, Deosai and Shimshal tracks."),
    ("local-culture", "Local culture and etiquette", "culture",
     "- Dress modestly and ask before photographing people, especially women.\n- Remove shoes when entering homes.\n"
     "- Hunza and Nagar are mostly Ismaili and Shia; Skardu is mostly Shia. Respect prayer times and Muharram.\n"
     "- Bargain politely; tipping guides and porters is customary."),
]

EVENTS = [
    ("Cherry Blossom Season", "Hunza and Skardu orchards in bloom", date(2027, 4, 1), date(2027, 4, 20), "Hunza Valley", 36.3167, 74.65),
    ("Navroz Festival", "Spring festival with music and dance", date(2027, 3, 21), date(2027, 3, 21), "Hunza / Ghizer", 36.3167, 74.65),
    ("Shandur Polo Festival", "World's highest polo ground, Gilgit vs Chitral", date(2027, 7, 7), date(2027, 7, 9), "Shandur Pass", 36.07, 72.53),
    ("Silk Route Festival", "Culture, crafts and food of the Silk Road", date(2027, 9, 20), date(2027, 9, 23), "Gilgit", 35.9208, 74.308),
    ("Naltar Ski Event", "Skiing competitions at Naltar", date(2027, 1, 15), date(2027, 1, 17), "Naltar Valley", 36.16, 74.19),
]

RENTALS = [  # type, model, seats, PKR/day, city, self_drive, features
    ("car", "Toyota Corolla", 4, 9000, "Gilgit", True, ["ac"]),
    ("jeep", "Toyota Land Cruiser (Fairy Meadows jeep)", 6, 14000, "Raikot", False, ["4wd"]),
    ("4x4", "Toyota Prado", 7, 18000, "Skardu", False, ["4wd", "ac"]),
    ("van", "Toyota Hiace", 12, 16000, "Gilgit", False, ["ac", "roof_rack"]),
]


def seed(db: Session):
    if db.scalar(select(func.count()).select_from(Region)):
        return
    slugs = {}
    for name, slug, a, b, c, d in REGIONS:
        r = Region(name=name, slug=slug, min_lat=a, min_lng=b, max_lat=c, max_lng=d)
        db.add(r)
        db.flush()
        slugs[slug] = r.id
    for name, cat, lat, lng, slug, months, note in PLACES:
        db.add(Place(name=name, category=cat, lat=lat, lng=lng, region_id=slugs[slug],
                     tags={"best_months": months, "season_note": note},
                     is_featured=cat in ("lake", "meadow", "fort")))
    for name, status, note in ROADS:
        db.add(RoadStatus(road_name=name, status=status, note=note, approval=Status.approved))
    for name, slug, diff, km, gain, alt, days, lat, lng in TREKS:
        db.add(Trek(name=name, region_id=slugs[slug], difficulty=diff, distance_km=km, elevation_gain_m=gain,
                    max_altitude_m=alt, days=days, start_lat=lat, start_lng=lng))
    for slug, title, cat, body in GUIDES:
        db.add(Guide(slug=slug, title=title, category=cat, body_markdown=body))
    for title, desc, s, e, place, lat, lng in EVENTS:
        db.add(Event(title=title, description=desc, start_date=s, end_date=e, place_name=place, lat=lat, lng=lng))
    admin = db.scalar(select(User).where(User.role == Role.admin))
    if admin:  # sample rentals and deals so the app has something to show on day one
        for t, model, seats, rent, city, self_drive, feats in RENTALS:
            db.add(Vehicle(driver_id=admin.id, type=t, make_model=model, plate_number="SAMPLE", seats=seats,
                           rent_per_day=rent, city=city, self_drive=self_drive, with_driver=not self_drive,
                           features=feats, approval=Status.approved,
                           description="Sample listing. Edit or delete it in the admin panel."))
        db.add(Offer(owner_id=admin.id, target_type="general", title="Welcome to Skardu Travel",
                     description="Use code WELCOME10 for 10% off your first booking.", discount_percent=0))
        db.add(PromoCode(code="WELCOME10", percent_off=10, max_discount=3000))
    db.commit()


# ------------------------------------------------ content updates for databases that were seeded earlier
_OLD_FOREIGNERS_BODY = GUIDES[0][3]

NEW_GUIDES = [
    ("foreigners-noc-permits", "Foreigners: NOC, permits and registration (2026)", "foreigners",
     "## What foreigners need\n"
     "- A valid passport and Pakistan visa; keep **several photocopies** for checkposts.\n"
     "- **No NOC** is needed for Gilgit, Hunza, Nagar, Skardu, Shigar, Khaplu, Astore, Ghizer, Fairy Meadows or Deosai.\n"
     "- Foreign nationals **must register** with local authorities in Gilgit-Baltistan; do it at checkposts or your hotel when asked.\n"
     "- **Restricted zones** need a trekking permit filed by a **licensed tour operator**, with a licensed guide and porters: "
     "areas within 10 miles of the China border or 5 miles of the LoC, and treks such as K2 Base Camp / Concordia / "
     "Gondogoro La (the restricted zone starts at Askoli).\n"
     "- Peaks above 6,500 m need a mountaineering permit; allow up to 2 months.\n"
     "- Rules change: confirm with the GB Tourism Department (visitgilgitbaltistan.gov.pk) or your operator."),
    ("money-atms-cash", "Money: cash, ATMs and cards", "money",
     "- Pakistani rupees (PKR) are used everywhere; **cash is king** in the mountains.\n"
     "- Skardu city has ATMs (HBL, UBL, Bank Alfalah near the bazaar), but they can run out of cash in peak season.\n"
     "- There are **no reliable ATMs** in Shigar, Khaplu, Deosai or small villages: withdraw in Skardu, Gilgit or Aliabad first.\n"
     "- Cards work only in a few bigger hotels. Jeep hire, guesthouses and food stops are cash only.\n"
     "- Carry small notes; change is often scarce. Use the currency converter in the app to check prices."),
    ("sim-connectivity", "SIM cards and mobile signal", "connectivity",
     "- **SCOM** (built for Gilgit-Baltistan) reaches furthest into remote valleys; Jazz, Zong and Telenor work in the main towns.\n"
     "- Buy a SIM in Islamabad or in Skardu / Gilgit bazaar with your passport (biometric registration, a few minutes).\n"
     "- Signal stops beyond the last villages and on most treks: download offline maps in the app and share your trip link before you go.\n"
     "- Power cuts are common; carry a power bank."),
    ("best-time-to-visit", "Best time to visit, month by month", "season",
     "- **April**: cherry and apricot blossom in Hunza and Skardu; cold nights.\n"
     "- **May-June**: everything opens; Khunjerab from about May 1, Deosai from June.\n"
     "- **July-August**: peak season and K2 trekking; monsoon can cause landslides, so keep spare days.\n"
     "- **September-October**: clear skies and autumn colours, fewer crowds. The best all-round time.\n"
     "- **November-March**: snow, closed high passes (Babusar, Khunjerab, Deosai, Shandur). Skardu and Hunza are still reachable via the KKH; "
     "Naltar has skiing."),
    ("getting-to-skardu", "Getting to Skardu", "transport",
     "- **By air**: Islamabad to Skardu takes about 1 hour, but flights are **weather-dependent** and often cancelled; keep a spare day.\n"
     "- **By road**: Islamabad - KKH - Jaglot - Skardu Road (S-1). Plan 2 days; don't drive after dark.\n"
     "- In winter Babusar Pass is closed, so use the Karakoram Highway via Besham and Chilas.\n"
     "- Deosai is a **day trip** now: camping and seasonal hotels inside the park are no longer allowed."),
]


def ensure_content(db: Session):
    """Adds guides that newer versions ship, and refreshes ones the admin never edited. Safe to run every start."""
    for slug, title, cat, body in NEW_GUIDES:
        g = db.scalar(select(Guide).where(Guide.slug == slug))
        if not g:
            db.add(Guide(slug=slug, title=title, category=cat, body_markdown=body))
        elif g.body_markdown == _OLD_FOREIGNERS_BODY:
            g.title, g.body_markdown = title, body
    db.commit()
