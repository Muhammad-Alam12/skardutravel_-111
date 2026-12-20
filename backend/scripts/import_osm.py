"""Import free OpenStreetMap POIs for Gilgit-Baltistan into the places table.

Usage (from backend/):  python -m scripts.import_osm            # all regions
                        python -m scripts.import_osm hunza-nagar # one region
Uses the public Overpass API (free). Be gentle: it waits between requests.
"""
import sys
import time

import httpx
from sqlalchemy import select

from app.config import settings
from app.database import Base, SessionLocal, engine
from app.models import Place, Region

# OSM tag -> our category
TAGS = {
    'amenity="fuel"': "fuel", 'amenity="atm"': "atm", 'amenity="bank"': "bank",
    'amenity="hospital"': "hospital", 'amenity="clinic"': "clinic", 'amenity="pharmacy"': "pharmacy",
    'amenity="police"': "police", 'amenity="restaurant"': "restaurant", 'amenity="cafe"': "cafe",
    'tourism="hotel"': "hotel", 'tourism="guest_house"': "guesthouse", 'tourism="camp_site"': "campsite",
    'tourism="viewpoint"': "viewpoint", 'tourism="attraction"': "attraction", 'tourism="museum"': "museum",
    'historic="castle"': "fort", 'natural="water"': "lake", 'natural="peak"': "peak",
    'mountain_pass="yes"': "pass", 'shop="car_repair"': "mechanic", 'shop="tyres"': "tire_shop",
    'shop="craft"': "handicraft", 'craft="yes"': "handicraft", 'barrier="checkpoint"': "checkpost",
}


def query_for(r: Region) -> str:
    bb = f"{r.min_lat},{r.min_lng},{r.max_lat},{r.max_lng}"
    parts = "".join(f'nwr[{t}]["name"]({bb});' for t in TAGS)
    return f"[out:json][timeout:180];({parts});out center tags;"


def category_of(tags: dict) -> str | None:
    for t, cat in TAGS.items():
        k, v = t.split("=")
        if tags.get(k) == v.strip('"'):
            return cat
    return None


def run(slug: str | None = None):
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        regions = db.scalars(select(Region)).all()
        if slug:
            regions = [r for r in regions if r.slug == slug]
        for r in regions:
            print(f"Fetching {r.name} …")
            resp = httpx.post(settings.OVERPASS_URL, data={"data": query_for(r)},
                              headers={"User-Agent": settings.USER_AGENT}, timeout=240)
            resp.raise_for_status()
            added = updated = 0
            for el in resp.json().get("elements", []):
                tags = el.get("tags", {})
                cat = category_of(tags)
                lat = el.get("lat") or el.get("center", {}).get("lat")
                lng = el.get("lon") or el.get("center", {}).get("lon")
                if not (cat and lat and lng):
                    continue
                osm_id = f"{el['type']}/{el['id']}"
                p = db.scalar(select(Place).where(Place.osm_id == osm_id))
                fields = dict(name=tags["name"], name_ur=tags.get("name:ur"), category=cat, lat=lat, lng=lng,
                              region_id=r.id, tags={k: v for k, v in tags.items()
                                                    if k in ("phone", "website", "opening_hours", "ele", "stars")})
                if p:
                    for k, v in fields.items():
                        setattr(p, k, v)
                    updated += 1
                else:
                    db.add(Place(osm_id=osm_id, **fields))
                    added += 1
            db.commit()
            print(f"  {added} added, {updated} updated")
            time.sleep(10)


if __name__ == "__main__":
    run(sys.argv[1] if len(sys.argv) > 1 else None)
