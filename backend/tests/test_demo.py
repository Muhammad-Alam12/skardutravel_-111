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
