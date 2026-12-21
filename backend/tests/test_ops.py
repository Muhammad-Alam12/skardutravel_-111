"""Safety & money: disputes, payouts, room calendar breakdown, daily analytics."""
from datetime import date, timedelta

from .conftest import register

START = date.today() + timedelta(days=40)


def test_disputes_payouts_calendar(client, admin):
    host, host_u = register(client, "Ops Host", "host")
    guest, _ = register(client, "Ops Guest")
    hotel = client.post("/api/hotels", headers=host, json={"name": "Ops Inn", "city": "Skardu", "lat": 35.3, "lng": 75.6}).json()
    room = client.post(f"/api/hotels/{hotel['id']}/rooms", headers=host, json={
        "name": "Twin", "capacity": 2, "quantity": 3, "price_per_night": 5000}).json()
    client.post(f"/api/admin/approve/hotels/{hotel['id']}", headers=admin, json={"status": "approved"})
    b = client.post("/api/bookings", headers=guest, json={
        "type": "hotel", "room_id": room["id"], "check_in": str(START), "check_out": str(START + timedelta(days=2)),
        "guests": 1, "client_ref": "ops-1"}).json()

    # calendar: booked vs blocked
    assert client.post(f"/api/rooms/{room['id']}/block", headers=host, json={"days": [str(START)], "count": 1}).json()["ok"]
    cal = client.get(f"/api/rooms/{room['id']}/calendar", headers=host, params={"start": str(START), "days": 3}).json()
    assert cal[0] == {"day": str(START), "available": 1, "booked": 1, "blocked": 1, "quantity": 3}
    assert cal[2]["booked"] == 0 and cal[2]["available"] == 3
    client.post(f"/api/rooms/{room['id']}/block", headers=host, json={"days": [str(START)], "count": 0})
    assert client.get(f"/api/rooms/{room['id']}/calendar", headers=host,
                      params={"start": str(START), "days": 1}).json()[0]["blocked"] == 0

    # traveler reports a problem, sees status; admin refunds
    assert client.post("/api/disputes", headers=guest, json={"booking_id": b["id"], "reason": " "}).status_code == 400
    d = client.post("/api/disputes", headers=guest, json={"booking_id": b["id"], "reason": "Room was cold"})
    assert d.status_code == 201
    assert client.post("/api/disputes", headers=guest, json={"booking_id": b["id"], "reason": "again"}).status_code == 400
    mine = client.get(f"/api/bookings/{b['id']}/disputes", headers=guest).json()
    assert mine[0]["status"] == "open"
    row = [x for x in client.get("/api/admin/disputes", headers=admin).json() if x["id"] == d.json()["id"]][0]
    assert row["booking_code"] == b["code"] and row["raised_by_name"] == "Ops Guest"
    assert client.post(f"/api/admin/disputes/{row['id']}/resolve", headers=admin,
                       json={"status": "resolved", "resolution": "Heater fixed"}).json()["status"] == "resolved"
    assert client.get(f"/api/bookings/{b['id']}/disputes", headers=guest).json()[0]["resolution"] == "Heater fixed"

    # complete -> owed -> mark paid -> no longer owed
    client.post(f"/api/bookings/{b['id']}/confirm", headers=host)
    client.post("/api/bookings/check-in", headers=host, json={"code": b["code"]})
    client.post(f"/api/bookings/{b['id']}/complete", headers=host)
    owed = [r for r in client.get("/api/admin/reports/payouts", headers=admin).json() if r["partner_id"] == host_u["id"]]
    assert owed and owed[0]["bookings"] == 1
    p = client.post(f"/api/admin/payouts/{host_u['id']}/paid", headers=admin, json={"note": "JazzCash ref 1"})
    assert p.status_code == 201 and p.json()["amount"] == owed[0]["net"]
    assert all(r["partner_id"] != host_u["id"] for r in client.get("/api/admin/reports/payouts", headers=admin).json())
    assert client.post(f"/api/admin/payouts/{host_u['id']}/paid", headers=admin, json={}).status_code == 400
    assert client.get("/api/admin/payouts", headers=admin).json()[0]["name"] == "Ops Host"

    a = client.get("/api/admin/analytics", headers=admin).json()
    assert len(a["by_day"]) == 30 and a["by_day"][-1]["bookings"] >= 1
