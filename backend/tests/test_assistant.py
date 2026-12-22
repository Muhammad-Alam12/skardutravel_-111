"""Flight-delay predictor, permit checker, Ask Skardu assistant and the privacy page."""
from app import weather_service
from app.routers import assistant


def _fake_weather(bad_kdu=True):
    def fake(url, params, headers=None):
        bad = bad_kdu and abs(params["latitude"] - 35.335) < 0.01
        cur = {"temperature_2m": -3, "cloud_cover": 90 if bad else 5, "visibility": 3000 if bad else 30000,
               "wind_gusts_10m": 10, "weather_code": 73 if bad else 0}
        times = [f"2030-01-0{d}T{h:02d}:00" for d in (1, 2) for h in range(24)]
        n = len(times)
        return {"current": cur, "hourly": {"time": times, "cloud_cover": [cur["cloud_cover"]] * n,
                                           "visibility": [cur["visibility"]] * n, "wind_gusts_10m": [10] * n,
                                           "weather_code": [cur["weather_code"]] * n}}
    return fake


def test_flying_risk_rules():
    assert assistant.flying_risk(90, 3000, 10, 73, True)[0] == "high"
    assert assistant.flying_risk(5, 30000, 10, 0, True)[0] == "low"
    assert assistant.flying_risk(90, 30000, 10, 0, False)[0] == "low"  # Islamabad doesn't mind clouds


def test_flight_conditions(client, monkeypatch):
    weather_service.reset_cache()
    monkeypatch.setattr(weather_service, "_get_json", _fake_weather())
    d = client.get("/api/flights/conditions").json()
    by = {a["code"]: a for a in d["airports"]}
    assert by["KDU"]["now"]["risk"] == "high" and "visibility" in " ".join(by["KDU"]["now"]["reasons"])
    assert by["GIL"]["now"]["risk"] == "low" and "PIA" in d["note"]


def test_permits(client):
    assert client.get("/api/permits/check", params={"q": "K2 base camp"}).json()["status"] == "restricted"
    assert client.get("/api/permits/check", params={"q": "Fairy Meadows"}).json()["status"] == "open"
    assert client.get("/api/permits/check", params={"q": "Mars"}).json()["status"] == "unknown"


def test_assistant_intents(client, monkeypatch):
    weather_service.reset_cache()
    monkeypatch.setattr(weather_service, "_get_json", _fake_weather())
    ask = lambda m: client.post("/api/assistant", json={"message": m}).json()
    p = ask("Plan 4 days in Skardu and Hunza in October for 3 people")
    assert p["intent"] == "plan" and len(p["plan"]["days"]) == 4 and p["plan"]["people"] == 3
    assert p["actions"][0]["route"] == "/tools/smart-planner"
    assert ask("Do I need a permit for K2?")["permit"]["status"] == "restricted"
    assert ask("is babusar open?")["intent"] == "roads"
    assert ask("will my skardu flight be delayed")["intent"] == "flights"
    assert ask("where can I find an ATM")["intent"] == "guide"
    assert ask("accident! need help")["intent"] == "emergency"
    assert ask("tell me about deosai")["intent"] == "destination"
    assert ask("hello")["intent"] == "help"


def test_privacy_page(client):
    r = client.get("/privacy")
    assert r.status_code == 200 and "Privacy Policy" in r.text


def test_demo_admin_toggle():
    from app.database import SessionLocal
    from app.demo import DEMO_ADMIN_EMAIL, ensure_demo_admin
    from app.models import Role, User
    from sqlalchemy import select
    with SessionLocal() as db:
        ensure_demo_admin(db, True)
        u = db.scalar(select(User).where(User.email == DEMO_ADMIN_EMAIL))
        assert u.role == Role.admin and u.is_active
        ensure_demo_admin(db, False)
        db.refresh(u)
        assert not u.is_active
