"""End-to-end tests of every main flow. Run: pytest -q"""
from datetime import date, timedelta

from app.routers import discover

from .conftest import register

TOMORROW = date.today() + timedelta(days=1)


def test_health_and_seed(client):
    assert client.get("/health").json() == {"status": "ok"}
    regions = client.get("/api/regions").json()
    assert len(regions) == 6
    assert client.get("/api/places", params={"q": "Attabad"}).json()[0]["name"] == "Attabad Lake"
    near = client.get("/api/places", params={"lat": 36.32, "lng": 74.66, "radius_km": 5}).json()
    assert near and all(p["distance_km"] <= 5 for p in near)
    assert "lake" in client.get("/api/places/categories").json()
    assert any(r["road_name"].startswith("Babusar") for r in client.get("/api/roads").json())
    assert client.get("/api/treks", params={"difficulty": "extreme"}).json()[0]["name"].startswith("K2")


def test_auth_flow(client):
    h, u = register(client, "Ali Traveler")
    assert u["role"] == "user" and u["referral_code"]
    assert client.get("/api/auth/me", headers=h).json()["full_name"] == "Ali Traveler"
    assert client.patch("/api/auth/me", headers=h, json={"nationality": "Pakistani"}).json()["nationality"] == "Pakistani"
    assert client.post("/api/auth/login", json={"login": "alitraveler@example.com", "password": "bad"}).status_code == 400
    assert client.get("/api/auth/me").status_code == 401
    dup = client.post("/api/auth/register", json={"full_name": "Xy", "email": "alitraveler@example.com", "password": "secret123"})
    assert dup.status_code == 400
    # referral
    h2, u2 = register(client, "Friend One", referral_code=u["referral_code"])
    assert u2["loyalty_points"] == 50
    assert client.get("/api/referral", headers=h).json()["invited_count"] == 1


def test_hotel_booking_lifecycle(client, admin):
    host, host_u = register(client, "Hunza Host", "host")
    guest, _ = register(client, "Guest Sara")
    # traveler can't create hotels
    assert client.post("/api/hotels", headers=guest, json={"name": "X", "lat": 1, "lng": 1}).status_code == 403
    hotel = client.post("/api/hotels", headers=host, json={
        "name": "Eagle View Guesthouse", "city": "Karimabad", "lat": 36.325, "lng": 74.67,
        "amenities": ["heater", "hot_water"], "free_cancellation_hours": 24}).json()
    room = client.post(f"/api/hotels/{hotel['id']}/rooms", headers=host, json={
        "name": "Deluxe Double", "capacity": 2, "quantity": 2, "price_per_night": 8000,
        "peak_price_per_night": 12000}).json()
    # hidden until approved
    assert all(h["id"] != hotel["id"] for h in client.get("/api/hotels").json())
    assert client.post(f"/api/admin/approve/hotels/{hotel['id']}", headers=admin, json={"status": "approved"}).status_code == 200
    listed = client.get("/api/hotels", params={"city": "Karimabad", "amenity": "heater"}).json()
    assert listed[0]["from_price"] == 8000

    ci, co = TOMORROW, TOMORROW + timedelta(days=2)
    detail = client.get(f"/api/hotels/{hotel['id']}", params={"check_in": ci, "check_out": co}).json()
    assert detail["rooms"][0]["available"] == 2

    # promo
    client.post("/api/admin/promo", headers=admin, json={"code": "hunza10", "percent_off": 10, "max_discount": 5000})
    assert client.get("/api/promo/HUNZA10").json()["percent_off"] == 10

    body = {"type": "hotel", "room_id": room["id"], "check_in": str(ci), "check_out": str(co),
            "guests": 2, "promo_code": "HUNZA10", "client_ref": "offline-abc-1"}
    b = client.post("/api/bookings", headers=guest, json=body)
    assert b.status_code == 201, b.text
    b = b.json()
    assert b["amount"] > 0 and b["discount"] == round(b["amount"] * 0.1, 2) and b["status"] == "pending"
    # offline retry is idempotent
    assert client.post("/api/bookings", headers=guest, json=body).json()["id"] == b["id"]

    # only 2 rooms: book the second, third must fail
    body2 = {**body, "client_ref": "offline-abc-2", "promo_code": None}
    assert client.post("/api/bookings", headers=guest, json=body2).status_code == 201
    assert client.post("/api/bookings", headers=guest, json={**body, "client_ref": "x3", "promo_code": None}).status_code == 409

    # host blocks & calendar
    assert client.post(f"/api/rooms/{room['id']}/block", headers=host,
                       json={"days": [str(co + timedelta(days=5))], "count": 1}).json()["ok"]

    # host confirms, check-in by QR code, complete, review
    assert client.get("/api/bookings/partner", headers=host).json()[0]["partner_id"] == host_u["id"]
    assert client.post(f"/api/bookings/{b['id']}/confirm", headers=host).json()["status"] == "confirmed"
    assert client.post(f"/api/bookings/{b['id']}/payment-proof", headers=guest, json={"url": "/uploads/r.jpg"}).json()["payment_status"] == "proof_uploaded"
    assert client.post("/api/bookings/check-in", headers=host, json={"code": b["code"]}).json()["status"] == "checked_in"
    done = client.post(f"/api/bookings/{b['id']}/complete", headers=host).json()
    assert done["status"] == "completed"
    rv = client.post("/api/reviews", headers=guest, json={"booking_id": b["id"], "rating": 5, "comment": "Amazing view"})
    assert rv.status_code == 201
    assert client.get(f"/api/hotels/{hotel['id']}").json()["rating_avg"] == 5
    assert client.post(f"/api/reviews/{rv.json()['id']}/reply", headers=host, json={"reply": "Shukriya!"}).json()["reply"]
    # host rates guest
    assert client.post("/api/reviews", headers=host, json={"booking_id": b["id"], "rating": 5}).json()["target_type"] == "user"

    # chat with idempotent client_ref
    m = client.post(f"/api/chat/{b['id']}", headers=guest, json={"body": "Is there parking?", "client_ref": "m1"}).json()
    assert client.post(f"/api/chat/{b['id']}", headers=guest, json={"body": "Is there parking?", "client_ref": "m1"}).json()["id"] == m["id"]
    assert len(client.get(f"/api/chat/{b['id']}", headers=host).json()) == 1

    # notifications reached host
    assert any("booking" in n["title"].lower() for n in client.get("/api/notifications", headers=host).json())
    earn = client.get("/api/partner/earnings", headers=host).json()
    assert earn["total_bookings"] >= 1 and earn["net"] == round(earn["gross"] - earn["commission"], 2)

    # cancellation of the other booking
    mine = client.get("/api/bookings/mine", headers=guest).json()
    other = [x for x in mine if x["status"] == "pending"][0]
    assert client.post(f"/api/bookings/{other['id']}/cancel", headers=guest).json()["status"] == "cancelled"
    # stranger cannot see booking
    stranger, _ = register(client, "Stranger Danger")
    assert client.get(f"/api/bookings/{b['id']}", headers=stranger).status_code == 403


def test_rides_fixed_and_offers(client, admin):
    drv, drv_u = register(client, "Jeep Driver Karim", "driver")
    rider, _ = register(client, "Rider Ahmed")
    v = client.post("/api/driver/vehicles", headers=drv, json={"type": "jeep", "make_model": "Toyota Land Cruiser",
                                                               "plate_number": "GLT-123", "seats": 6}).json()
    route = client.post("/api/driver/routes", headers=drv, json={"vehicle_id": v["id"], "from_name": "Raikot Bridge",
                                                                 "to_name": "Tato (Fairy Meadows)", "fare": 9000}).json()
    assert client.get("/api/rides/routes", params={"from": "Raikot"}).json() == []  # not verified yet
    client.patch(f"/api/admin/users/{drv_u['id']}", headers=admin, json={"verification": "approved"})
    client.post(f"/api/admin/approve/vehicles/{v['id']}", headers=admin, json={"status": "approved"})
    routes = client.get("/api/rides/routes", params={"from": "Raikot"}).json()
    assert routes[0]["fare"] == 9000 and routes[0]["vehicle"]["type"] == "jeep"
    bk = client.post("/api/bookings", headers=rider, json={"type": "ride", "fixed_route_id": route["id"], "guests": 3,
                                                          "start_date": str(TOMORROW)})
    assert bk.status_code == 201 and bk.json()["amount"] == 9000

    # inDrive style
    client.post("/api/driver/state", headers=drv, json={"is_online": True, "lat": 35.92, "lng": 74.31})
    assert client.get("/api/driver/nearby", params={"lat": 35.92, "lng": 74.30}).json()[0]["driver_id"] == drv_u["id"]
    rr = client.post("/api/rides/requests", headers=rider, json={
        "pickup_name": "Gilgit", "pickup_lat": 35.92, "pickup_lng": 74.31, "drop_name": "Karimabad",
        "drop_lat": 36.32, "drop_lng": 74.66, "vehicle_type": "car", "passengers": 2, "proposed_fare": 7000}).json()
    open_ = client.get("/api/rides/requests/open", headers=drv, params={"lat": 35.92, "lng": 74.31}).json()
    assert any(o["id"] == rr["id"] for o in open_)
    offer = client.post(f"/api/rides/requests/{rr['id']}/offers", headers=drv,
                        json={"vehicle_id": v["id"], "fare": 8000, "message": "AC jeep"}).json()
    offers = client.get(f"/api/rides/requests/{rr['id']}/offers", headers=rider).json()
    assert offers[0]["fare"] == 8000
    booking = client.post(f"/api/rides/offers/{offer['id']}/accept", headers=rider).json()
    assert booking["status"] == "confirmed" and booking["type"] == "ride" and booking["amount"] == 8000
    assert client.post(f"/api/rides/offers/{offer['id']}/accept", headers=rider).status_code == 400


def test_tours(client, admin):
    g, g_u = register(client, "Guide Rehmat", "guide")
    t = client.post("/api/tours", headers=g, json={"title": "Rakaposhi Base Camp 2 days", "kind": "trek", "days": 2,
                                                  "price_per_person": 15000, "max_group": 8, "languages": ["en", "ur"]}).json()
    client.post(f"/api/admin/approve/tours/{t['id']}", headers=admin, json={"status": "approved"})
    assert client.get("/api/tours", params={"q": "Rakaposhi"}).json()[0]["guide_name"] == "Guide Rehmat"
    u, _ = register(client, "Tourist Hina")
    b = client.post("/api/bookings", headers=u, json={"type": "tour", "tour_id": t["id"], "start_date": str(TOMORROW), "guests": 3})
    assert b.status_code == 201 and b.json()["amount"] == 45000
    assert client.post("/api/bookings", headers=u, json={"type": "tour", "tour_id": t["id"], "start_date": str(TOMORROW), "guests": 20}).status_code == 400


def test_search_sync_and_roads(client, admin):
    res = client.get("/api/search", params={"q": "lake", "lat": 36.3, "lng": 74.7}).json()
    assert set(res) == {"hotels", "places", "treks", "tours", "routes"} and res["places"]
    assert "lake" in client.get("/api/search/trending").json()
    full = client.get("/api/sync").json()
    assert full["places"] and full["regions"] and "server_time" in full
    delta = client.get("/api/sync", params={"since": full["server_time"]}).json()
    assert delta["places"] == []
    u, _ = register(client, "Road Reporter")
    rep = client.post("/api/roads/report", headers=u, json={"road_name": "KKH near Tatta Pani", "status": "landslide"}).json()
    assert all(r["id"] != rep["id"] for r in client.get("/api/roads").json())
    client.post(f"/api/admin/approve/roads/{rep['id']}", headers=admin, json={"status": "approved"})
    assert any(r["id"] == rep["id"] for r in client.get("/api/roads").json())
    # soft delete shows up in sync
    pid = client.get("/api/places", params={"q": "Sarfaranga"}).json()[0]["id"]
    assert client.delete(f"/api/admin/places/{pid}", headers=admin).status_code == 204
    assert pid in client.get("/api/sync", params={"since": full["server_time"]}).json()["deleted"]["places"]


def test_routing_weather_fuel_mocked(client, monkeypatch):
    def fake(url, params, headers=None):
        if "open-meteo" in url:
            return {"current": {"temperature_2m": -3, "wind_speed_10m": 10, "weather_code": 73},
                    "daily": {"time": ["2026-12-21"], "weather_code": [75], "temperature_2m_max": [1],
                              "temperature_2m_min": [-9], "snowfall_sum": [12], "precipitation_sum": [8]}}
        if "route" in url:
            return {"routes": [{"distance": 100000, "duration": 7200, "geometry": {"coordinates": [
                [74.30, 35.92], [74.61, 35.69], [74.62, 36.30]]}}]}
        return []
    monkeypatch.setattr(discover, "_cached_get", fake)
    from app import weather_service
    weather_service.reset_cache()
    monkeypatch.setattr(weather_service, "_get_json", fake)
    w = client.get("/api/weather", params={"lat": 36.3, "lng": 74.6}).json()
    assert w["current"]["description"] == "Snow" and w["alerts"] and w["available"] is True
    r = client.get("/api/route", params={"from_lat": 35.92, "from_lng": 74.30, "to_lat": 36.30, "to_lng": 74.62}).json()
    assert r["distance_km"] == 100 and r["duration_min"] == 120 and r["geometry"][0] == [35.92, 74.30]
    f = client.get("/api/route/fuel", params={"from_lat": 35.92, "from_lng": 74.30, "to_lat": 36.30, "to_lng": 74.62}).json()
    assert any("Jaglot" in s["name"] for s in f["stations"])
    assert client.get("/api/geocode", params={"q": "Gilgit"}).json()[0]["source"] == "local"


def test_travel_tools(client, admin):
    u, me = register(client, "Planner Zara")
    friend, f = register(client, "Friend Bilal")
    trip = client.post("/api/trips", headers=u, json={"title": "Hunza week", "start_date": str(TOMORROW), "people": 2}).json()
    trip = client.post(f"/api/trips/{trip['id']}/items", headers=u, json={"day": 1, "title": "Attabad boating"}).json()
    assert trip["items"][0]["title"] == "Attabad boating"
    trip = client.post(f"/api/trips/{trip['id']}/members", headers=u, json={"email_or_phone": "friendbilal@example.com"}).json()
    assert len(trip["members"]) == 2
    client.post(f"/api/trips/{trip['id']}/expenses", headers=u, json={"title": "Jeep", "amount": 10000})
    client.post(f"/api/trips/{trip['id']}/expenses", headers=friend, json={"title": "Dinner", "amount": 2000})
    s = client.get(f"/api/trips/{trip['id']}/split", headers=friend).json()
    assert s["per_person"] == 6000
    assert {b["name"]: b["balance"] for b in s["balances"]} == {"Planner Zara": 4000, "Friend Bilal": -4000}

    bud = client.post("/api/budget", json={"days": 5, "people": 4, "hotel_level": "mid", "vehicle": "jeep", "distance_km": 600}).json()
    assert bud["total"] > 0 and bud["currency"] == "PKR"
    pk = client.get("/api/packing", params={"season": "winter", "activity": "trek"}).json()["items"]
    assert any(i["name"] == "Down jacket" for i in pk)
    em = client.get("/api/emergency", params={"lat": 35.92, "lng": 74.31}).json()
    assert em["numbers"][0]["phone"] == "1122" and em["nearest"][0]["category"] == "hospital"
    sos = client.post("/api/sos", headers=u, json={"lat": 36.3, "lng": 74.6, "message": "Car broke down"})
    assert sos.status_code == 201 and client.get("/api/admin/sos", headers=admin).json()

    sh = client.post("/api/share", headers=u, json={"hours": 2}).json()
    client.post(f"/api/share/{sh['token']}/location", headers=u, json={"lat": 36.1, "lng": 74.5})
    assert client.get(f"/api/share/{sh['token']}").json()["lat"] == 36.1
    assert "leaflet" in client.get(sh["url"]).text

    assert client.get("/api/guides", params={"category": "foreigners"}).json()
    assert client.get("/api/guides/altitude-sickness").json()["category"] == "altitude"
    assert client.get("/api/events", params={"month": 7}).json()[0]["title"] == "Shandur Polo Festival"
    assert client.get("/api/phrasebook").json()[0]["english"] == "Hello"
    pid = client.get("/api/places", params={"q": "Deosai"}).json()[0]["id"]
    assert client.get(f"/api/places/{pid}/season").json()["best_months"] == [6, 7, 8, 9]

    post = client.post(f"/api/places/{pid}/posts", headers=u, json={"body": "Bring warm clothes even in July", "kind": "tip"}).json()
    assert client.get(f"/api/places/{pid}/posts").json() == []
    client.post(f"/api/admin/approve/posts/{post['id']}", headers=admin, json={"status": "approved"})
    assert client.get(f"/api/places/{pid}/posts").json()[0]["author_name"] == "Planner Zara"

    lf = client.post("/api/lost-found", headers=u, json={"kind": "lost", "title": "Black camera bag", "place_name": "Passu"}).json()
    assert client.get("/api/lost-found", params={"q": "camera"}).json()[0]["id"] == lf["id"]
    assert client.post(f"/api/lost-found/{lf['id']}/resolve", headers=u).json()["is_resolved"] is True

    fav = client.post("/api/favorites", headers=u, json={"item_type": "place", "item_id": pid})
    assert fav.status_code == 201 and len(client.get("/api/favorites", headers=u).json()) == 1
    assert client.delete(f"/api/favorites/place/{pid}", headers=u).status_code == 204


def test_upload(client):
    h, _ = register(client, "Uploader Noor")
    r = client.post("/api/uploads", headers=h, files={"file": ("receipt.png", b"\x89PNG fake", "image/png")})
    assert r.status_code == 200 and r.json()["url"].startswith("/uploads/")
    assert client.get(r.json()["url"]).status_code == 200
    assert client.post("/api/uploads", headers=h, files={"file": ("x.exe", b"bad", "application/octet-stream")}).status_code == 400


def test_admin_panel(client, admin):
    u, _ = register(client, "Normal User")
    assert client.get("/api/admin/dashboard", headers=u).status_code == 403
    d = client.get("/api/admin/dashboard", headers=admin).json()
    assert d["users"] > 0 and "commission_revenue" in d
    assert client.get("/api/admin/analytics", headers=admin).json()["by_month"]
    csv_text = client.get("/api/admin/reports/bookings.csv", headers=admin).text
    assert csv_text.startswith("id,code,type")
    assert isinstance(client.get("/api/admin/reports/payouts", headers=admin).json(), list)
    assert client.post("/api/admin/notify", headers=admin, json={"title": "Hi", "body": "Welcome"}).json()["sent_to"] > 0
    ev = client.post("/api/admin/events", headers=admin, json={"title": "Test Fest", "start_date": "2027-08-01"})
    assert ev.status_code == 201
    users = client.get("/api/admin/users", headers=admin, params={"q": "Normal"}).json()
    blocked = client.patch(f"/api/admin/users/{users[0]['id']}", headers=admin, json={"is_active": False}).json()
    assert blocked["is_active"] is False
    assert client.get("/api/auth/me", headers=u).status_code == 401
    assert client.put("/api/admin/settings", headers=admin, params={"commission_percent": 12}).json()["commission_percent"] == 12
    client.put("/api/admin/settings", headers=admin, params={"commission_percent": 10})


def test_websocket_chat(client):
    host, host_u = register(client, "WS Host", "host")
    guest, _ = register(client, "WS Guest")
    token = host["Authorization"].split()[1]
    with client.websocket_connect(f"/ws?token={token}") as ws:
        ws.send_json({"type": "ping"})
        assert ws.receive_json()["type"] == "pong"
