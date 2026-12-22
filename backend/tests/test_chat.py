"""Booking chat: who may read / post, staff replies, the conversations list with unread counts."""
from app.database import SessionLocal
from app.demo import seed_demo, seed_demo_activity

D = "@demo.skardutravel.pk"


def _login(client, login, pw="demo1234"):
    r = client.post("/api/auth/login", json={"login": login, "password": pw})
    assert r.status_code == 200, r.text
    return {"Authorization": f"Bearer {r.json()['access_token']}"}


def _setup(client):
    with SessionLocal() as db:
        seed_demo(db)
        seed_demo_activity(db)
    return {k: _login(client, f"{k}{D}") for k in ("traveler", "traveler2", "host", "host2", "support")}


def _traveler_booking(client, h):
    mine = client.get("/api/bookings/mine", headers=h["traveler"]).json()
    return next(b for b in mine if b["code"] == "DEMO0003")


def test_demo_conversation_is_seeded(client):
    h = _setup(client)
    b = _traveler_booking(client, h)
    msgs = client.get(f"/api/chat/{b['id']}", headers=h["traveler"]).json()
    assert len(msgs) >= 5
    roles = {m["sender_role"] for m in msgs}
    assert {"user", "support", "host"} <= roles and all(m["sender_name"] for m in msgs)


def test_chat_permissions_and_staff_reply(client, admin):
    h = _setup(client)
    b = _traveler_booking(client, h)
    bid = b["id"]
    # outsiders cannot read or post
    assert client.get(f"/api/chat/{bid}", headers=h["traveler2"]).status_code == 403
    assert client.post(f"/api/chat/{bid}", headers=h["traveler2"], json={"body": "hi"}).status_code == 403
    assert client.get(f"/api/chat/{bid}", headers=h["host"]).status_code == 403  # host of another hotel
    assert client.get(f"/api/chat/{bid}").status_code == 401
    # traveler, host of this hotel, support and admin can
    t = client.post(f"/api/chat/{bid}", headers=h["traveler"], json={"body": "Is breakfast included?", "client_ref": "c-1"})
    assert t.status_code == 201 and t.json()["sender_role"] == "user"
    assert client.post(f"/api/chat/{bid}", headers=h["traveler"], json={"body": "   "}).status_code == 422

    # support sees it in the conversations list with an unread count, then replies
    convs = client.get("/api/chats", headers=h["support"]).json()
    c = next(c for c in convs if c["booking_id"] == bid)
    assert c["unread"] >= 1 and c["last_message"] == "Is breakfast included?" and c["traveler_name"]
    r = client.post(f"/api/chat/{bid}", headers=h["support"], json={"body": "Yes, breakfast is included."})
    assert r.status_code == 201 and r.json()["receiver_id"] == b["user_id"]
    c = next(c for c in client.get("/api/chats", headers=h["support"]).json() if c["booking_id"] == bid)
    assert c["unread"] == 0
    # admin too
    assert client.post(f"/api/chat/{bid}", headers=admin, json={"body": "Admin here."}).status_code == 201
    assert client.get(f"/api/chat/{bid}", headers=h["host2"]).status_code == 200

    # traveler sees the replies and an unread badge until the chat is opened
    tc = next(c for c in client.get("/api/chats", headers=h["traveler"]).json() if c["booking_id"] == bid)
    assert tc["unread"] >= 2 and tc["last_message"] == "Admin here."
    msgs = client.get(f"/api/chat/{bid}", headers=h["traveler"]).json()
    assert [m["body"] for m in msgs][-2:] == ["Yes, breakfast is included.", "Admin here."]
    tc = next(c for c in client.get("/api/chats", headers=h["traveler"]).json() if c["booking_id"] == bid)
    assert tc["unread"] == 0

    # people only see their own conversations
    assert all(c["booking_id"] != bid for c in client.get("/api/chats", headers=h["traveler2"]).json())
