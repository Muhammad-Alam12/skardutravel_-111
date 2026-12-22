"""Smart planner, destinations, currency and the new guides."""
from app.routers import explore

from .conftest import register


def test_destinations(client):
    d = client.get("/api/destinations", params={"month": 7}).json()
    assert [x["slug"] for x in d][0] == "skardu"
    sk = d[0]
    assert sk["cover"].startswith("https://") and sk["in_season"] and sk["sights_count"] > 0
    winter = {x["slug"]: x for x in client.get("/api/destinations", params={"month": 1}).json()}
    assert not winter["astore-deosai"]["in_season"]


def test_itinerary_suggest_and_save(client):
    r = client.get("/api/itinerary/suggest", params={"days": 6, "regions": "skardu,hunza-nagar", "month": 9,
                                                     "interests": "lakes,history", "pace": "balanced"})
    assert r.status_code == 200, r.text
    plan = r.json()
    assert len(plan["days"]) == 6 and plan["days"][-1]["items"][0]["kind"] == "buffer"
    assert {d["region"] for d in plan["days"]} == {"skardu", "hunza-nagar"}
    titles = [i["title"] for d in plan["days"] for i in d["items"]]
    assert any("Travel to" in t for t in titles)
    assert plan["budget"]["total"] > 0 and plan["distance_km"] > 0
    # winter Deosai gets a warning and no out-of-season sights
    w = client.get("/api/itinerary/suggest", params={"days": 3, "regions": "astore-deosai,skardu", "month": 1}).json()
    assert any("Deosai" in x for x in w["warnings"])
    assert all(i.get("title") != "Deosai National Park" for d in w["days"] for i in d["items"])
    # save as a trip
    h, _ = register(client, "Planner Pro")
    assert client.post("/api/itinerary/save", json={"days": 3}).status_code == 401
    t = client.post("/api/itinerary/save", headers=h, json={"days": 4, "regions": ["skardu"], "start_date": "2027-05-01",
                                                          "people": 3}).json()
    assert t["end_date"] == "2027-05-04" and t["people"] == 3 and len(t["items"]) >= 4
    assert any(t2["id"] == t["id"] for t2 in client.get("/api/trips", headers=h).json())


def test_currency_mocked(client, monkeypatch):
    explore._fx.clear()
    monkeypatch.setattr(explore, "_fetch_rates", lambda base: {"rates": {"PKR": 280.5, "USD": 1, "EUR": 0.9, "XYZ": 3},
                                                               "updated": "today"})
    d = client.get("/api/currency", params={"base": "usd"}).json()
    assert d["base"] == "USD" and d["rates"]["PKR"] == 280.5 and "XYZ" not in d["rates"]


def test_new_guides(client):
    slugs = {g["slug"] for g in client.get("/api/guides").json()}
    assert {"money-atms-cash", "sim-connectivity", "best-time-to-visit", "getting-to-skardu"} <= slugs
    g = client.get("/api/guides/foreigners-noc-permits").json()
    assert "register" in g["body_markdown"]
