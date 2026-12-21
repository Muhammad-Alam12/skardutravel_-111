"""Traveler places, offers, car rentals, hotel extras and full admin management."""
from datetime import date, timedelta

from .conftest import register

D1 = date.today() + timedelta(days=3)


def test_user_adds_place_with_photo_and_map_pin(client, admin):
    u, _ = register(client, "Explorer Asad")
    photo = client.post("/api/uploads", headers=u, files={"file": ("lake.jpg", b"\xff\xd8 fake jpg", "image/jpeg")}).json()["url"]
    p = client.post("/api/places/submit", headers=u, json={
        "name": "Hidden Blue Lake", "category": "lake", "description": "Short hike from the road",
        "lat": 36.41, "lng": 74.86, "photos": [photo], "entry_fee": 100}).json()
    assert p["approval"] == "pending"
    assert all(x["id"] != p["id"] for x in client.get("/api/places", params={"q": "Hidden"}).json())
    assert client.get("/api/places/mine", headers=u).json()[0]["name"] == "Hidden Blue Lake"
    assert any(x["id"] == p["id"] for x in client.get("/api/admin/pending/places", headers=admin).json())
    assert client.get("/api/admin/dashboard", headers=admin).json()["pending_places"] >= 1
    client.post(f"/api/admin/approve/places/{p['id']}", headers=admin, json={"status": "approved"})
    found = client.get("/api/places", params={"q": "Hidden"}).json()
    assert found[0]["photos"] == [photo]
    near = client.get("/api/nearby/everything", params={"lat": 36.41, "lng": 74.86, "radius_km": 2}).json()
    assert any(x["id"] == p["id"] for x in near["places"])
    # owner edits -> back to review; stranger can't edit
    stranger, _ = register(client, "Stranger Place")
    assert client.patch(f"/api/places/{p['id']}", headers=stranger, json={"name": "X"}).status_code == 403
    assert client.patch(f"/api/places/{p['id']}", headers=u, json={"description": "New"}).json()["approval"] == "pending"
    assert client.delete(f"/api/places/{p['id']}", headers=u).status_code == 204


def test_hotel_extras_offers_and_booking(client, admin):
    host, _ = register(client, "Extras Host", "host")
    guest, _ = register(client, "Extras Guest")
    h = client.post("/api/hotels", headers=host, json={
        "name": "Serena Shigar Test", "city": "Shigar", "lat": 35.42, "lng": 75.73, "check_in_time": "14:00",
        "check_out_time": "12:00", "policies": "No smoking", "whatsapp": "+923001234567",
        "meal_plans": [{"name": "Breakfast", "price": 1000}], "extra_services": [{"name": "Airport pickup", "price": 3000}]}).json()
    assert h["meal_plans"][0]["name"] == "Breakfast" and h["check_in_time"] == "14:00"
    room = client.post(f"/api/hotels/{h['id']}/rooms", headers=host, json={"name": "Suite", "capacity": 2, "quantity": 3, "price_per_night": 10000}).json()
    client.post(f"/api/admin/approve/hotels/{h['id']}", headers=admin, json={"status": "approved"})
    # only the owner can add offers
    assert client.post("/api/offers", headers=guest, json={"target_type": "hotel", "target_id": h["id"], "title": "xy"}).status_code == 403
    off = client.post("/api/offers", headers=host, json={"target_type": "hotel", "target_id": h["id"],
                                                        "title": "Winter 20% off", "discount_percent": 20}).json()
    assert off["is_live"] and off["target_name"] == "Serena Shigar Test"
    assert any(o["id"] == off["id"] for o in client.get("/api/offers", params={"target_type": "hotel"}).json())
    b = client.post("/api/bookings", headers=guest, json={"type": "hotel", "room_id": room["id"], "check_in": str(D1),
                                                          "check_out": str(D1 + timedelta(days=1)),
                                                          "extras": ["Breakfast", "Airport pickup"]}).json()
    assert b["amount"] in (14000, 14000.0) or b["amount"] > 14000  # 1 night + extras (peak price may apply)
    assert b["offer_id"] == off["id"] and b["discount"] == round(b["amount"] * 0.2, 2)
    assert len(b["extras"]) == 2
    bad = client.post("/api/bookings", headers=guest, json={"type": "hotel", "room_id": room["id"], "check_in": str(D1),
                                                            "check_out": str(D1 + timedelta(days=1)), "extras": ["Spa"]})
    assert bad.status_code == 400
    # offer edit / delete
    assert client.patch(f"/api/offers/{off['id']}", headers=host, json={"is_active": False}).json()["is_live"] is False
    assert client.delete(f"/api/offers/{off['id']}", headers=host).status_code == 204
    # app-wide offer only by admin
    assert client.post("/api/offers", headers=host, json={"title": "App sale"}).status_code == 403
    assert client.post("/api/offers", headers=admin, json={"title": "Eid sale", "description": "Big deals"}).status_code == 201


def test_car_rental(client, admin):
    owner, owner_u = register(client, "Rent A Car Skardu", "driver")
    rider, _ = register(client, "Renter Fatima")
    v = client.post("/api/driver/vehicles", headers=owner, json={
        "type": "4x4", "make_model": "Toyota Prado", "plate_number": "SKD-777", "seats": 7, "rent_per_day": 15000,
        "self_drive": False, "with_driver": True, "city": "Skardu", "features": ["4wd", "ac"]}).json()
    assert v["rent_per_day"] == 15000
    assert all(r["id"] != v["id"] for r in client.get("/api/rentals", params={"city": "Skardu"}).json())  # not approved yet
    client.post(f"/api/admin/approve/vehicles/{v['id']}", headers=admin, json={"status": "approved"})
    lst = [r for r in client.get("/api/rentals", params={"city": "Skardu", "seats": 5}).json() if r["id"] == v["id"]]
    assert lst[0]["make_model"] == "Toyota Prado" and "plate_number" not in lst[0]
    detail = client.get(f"/api/rentals/{v['id']}", params={"start_date": str(D1), "end_date": str(D1 + timedelta(days=2))}).json()
    assert detail["available"] and detail["total"] == 45000
    b = client.post("/api/bookings", headers=rider, json={"type": "rental", "vehicle_id": v["id"], "start_date": str(D1),
                                                          "end_date": str(D1 + timedelta(days=2)), "guests": 4})
    assert b.status_code == 201, b.text
    assert b.json()["amount"] == 45000 and b.json()["title"] == "Rent Toyota Prado"
    clash = client.post("/api/bookings", headers=rider, json={"type": "rental", "vehicle_id": v["id"],
                                                              "start_date": str(D1 + timedelta(days=1)), "end_date": str(D1 + timedelta(days=4))})
    assert clash.status_code == 409
    assert client.get("/api/rentals", params={"start_date": str(D1), "end_date": str(D1)}).json() == [] or \
        all(r["id"] != v["id"] for r in client.get("/api/rentals", params={"start_date": str(D1), "end_date": str(D1)}).json())
    # owner edits price; plate change needs re-approval
    assert client.patch(f"/api/driver/vehicles/{v['id']}", headers=owner, json={"rent_per_day": 14000}).json()["approval"] == "approved"
    assert client.patch(f"/api/driver/vehicles/{v['id']}", headers=owner, json={"plate_number": "SKD-778"}).json()["approval"] == "pending"
    assert client.delete(f"/api/driver/vehicles/{v['id']}", headers=rider).status_code == 403


def test_admin_manages_everything(client, admin):
    host, host_u = register(client, "Managed Host", "host")
    h = client.post("/api/admin/hotels", headers=admin, json={"name": "Admin Hotel Hunza", "city": "Karimabad",
                                                              "lat": 36.32, "lng": 74.66, "owner_id": host_u["id"]}).json()
    assert h["approval"] == "approved" and h["owner_id"] == host_u["id"]
    assert client.patch(f"/api/admin/hotels/{h['id']}", headers=admin, json={"phone": "0581-123"}).json()["phone"] == "0581-123"
    r = client.post(f"/api/admin/hotels/{h['id']}/rooms", headers=admin, json={"name": "Twin", "price_per_night": 6000}).json()
    assert client.patch(f"/api/admin/rooms/{r['id']}", headers=admin, json={"price_per_night": 6500}).json()["price_per_night"] == 6500
    assert any(x["id"] == h["id"] for x in client.get("/api/hotels").json())

    v = client.post("/api/admin/vehicles", headers=admin, json={"type": "jeep", "make_model": "Land Cruiser",
                                                                "plate_number": "GLT-1", "rent_per_day": 12000, "city": "Gilgit"}).json()
    assert v["approval"] == "approved"
    route = client.post("/api/admin/fixed-routes", headers=admin, json={"vehicle_id": v["id"], "from_name": "Gilgit",
                                                                         "to_name": "Naltar", "fare": 8000}).json()
    assert route["fare"] == 8000
    t = client.post("/api/admin/tours", headers=admin, json={"title": "Admin Safari", "kind": "safari", "price_per_person": 5000}).json()
    assert client.patch(f"/api/admin/tours/{t['id']}", headers=admin, json={"days": 2}).json()["days"] == 2
    pl = client.post("/api/places/submit", headers=admin, json={"name": "Admin Viewpoint", "lat": 36.3, "lng": 74.6}).json()
    assert pl["approval"] == "approved"
    assert client.patch(f"/api/admin/places-edit/{pl['id']}", headers=admin, json={"is_featured": True}).json()["is_featured"]

    for kind in ("hotels", "vehicles", "tours", "places", "routes", "offers", "rooms"):
        assert client.get(f"/api/admin/list/{kind}", headers=admin).status_code == 200
    assert client.get("/api/admin/list/hotels", headers=admin, params={"q": "Admin Hotel"}).json()[0]["id"] == h["id"]

    assert client.delete(f"/api/admin/manage/hotels/{h['id']}", headers=admin).status_code == 204
    assert all(x["id"] != h["id"] for x in client.get("/api/hotels").json())
    assert client.delete(f"/api/admin/manage/rooms/{r['id']}", headers=admin).status_code == 204

    nu = client.post("/api/admin/users", headers=admin, json={"full_name": "New Guide", "phone": "03001112222",
                                                              "password": "pass1234", "role": "guide"}).json()
    assert nu["role"] == "guide"
    login = client.post("/api/auth/login", json={"login": "03001112222", "password": "pass1234"})
    assert login.status_code == 200
    assert client.delete(f"/api/admin/users/{nu['id']}", headers=admin).status_code == 204
    assert client.post("/api/auth/login", json={"login": "03001112222", "password": "pass1234"}).status_code in (400, 403)
    # non-admin blocked
    assert client.post("/api/admin/hotels", headers=host, json={"name": "x", "lat": 1, "lng": 1}).status_code == 403


def test_upload_db_storage(client, monkeypatch):
    from app.config import settings
    monkeypatch.setattr(settings, "UPLOAD_STORAGE", "db")
    h, _ = register(client, "DB Uploader")
    r = client.post("/api/uploads", headers=h, files={"file": ("pic.png", b"\x89PNG db", "image/png")}).json()
    got = client.get(r["url"])
    assert got.status_code == 200 and got.content == b"\x89PNG db" and got.headers["content-type"] == "image/png"
