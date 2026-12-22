from app.database import SessionLocal
from app.demo import seed_demo


def test_demo_seed_runs_twice_and_shows_up(client):
    with SessionLocal() as db:
        seed_demo(db)
        seed_demo(db)  # idempotent
    hotels = client.get("/api/hotels").json()
    names = [h["name"] for h in (hotels if isinstance(hotels, list) else hotels.get("items", []))]
    assert "Eagle's Nest Hotel" in names
    assert any(r["make_model"].startswith("Toyota Prado") for r in client.get("/api/rentals").json())
    assert client.get("/api/tours").status_code == 200
    r = client.post("/api/auth/login", json={"login": "traveler@demo.skardutravel.pk", "password": "demo1234"})
    assert r.status_code == 200, r.text
    h = {"Authorization": f"Bearer {r.json()['access_token']}"}
    assert len(client.get("/api/bookings/mine", headers=h).json()) >= 2


def test_demo_activity_fills_the_admin_dashboard(client):
    from app.demo import seed_demo_activity
    with SessionLocal() as db:
        seed_demo(db)
        seed_demo_activity(db)
        seed_demo_activity(db)  # idempotent: one batch per day
    r = client.post("/api/auth/login", json={"login": "admin@example.com", "password": "adminpass"})
    h = {"Authorization": f"Bearer {r.json()['access_token']}"}
    a = client.get("/api/admin/analytics", headers=h).json()
    last14 = a["by_day"][-14:]
    assert all(d["bookings"] >= 2 for d in last14), last14
    d = client.get("/api/admin/dashboard", headers=h).json()
    assert d["pending_hotels"] >= 1 and d["pending_tours"] >= 2 and d["pending_vehicles"] >= 1
    titles = [t["title"] for t in client.get("/api/admin/pending/tours", headers=h).json()]
    assert "Jeep Safari Tour (Deosai, 4 days)" in titles
    # the demo traveler's own trips are not flooded by the activity bookings
    r = client.post("/api/auth/login", json={"login": "traveler@demo.skardutravel.pk", "password": "demo1234"})
    th = {"Authorization": f"Bearer {r.json()['access_token']}"}
    assert len(client.get("/api/bookings/mine", headers=th).json()) < 10
