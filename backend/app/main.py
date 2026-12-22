import os
from contextlib import asynccontextmanager

from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import select

from .config import settings
from .database import Base, SessionLocal, engine
from .models import Booking, Role, User
from .realtime import manager
from .routers import admin, assistant, auth, bookings, content, discover, explore, extras, hotels, marketplace, rides, social, tours, uploads
from .security import _user_from_token, hash_password
from .seed import ensure_content, seed
from .demo import ensure_demo_admin, seed_demo, seed_demo_activity
from .utils import referral_code


def init_db():
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        if not db.scalar(select(User).where(User.email == settings.ADMIN_EMAIL.lower())):
            db.add(User(full_name="Admin", email=settings.ADMIN_EMAIL.lower(), role=Role.admin,
                        password_hash=hash_password(settings.ADMIN_PASSWORD), referral_code=referral_code(db)))
            db.commit()
        seed(db)
        ensure_content(db)
        if settings.SEED_DEMO:
            seed_demo(db)
            seed_demo_activity(db)
        ensure_demo_admin(db, settings.SEED_DEMO and settings.DEMO_ADMIN)


@asynccontextmanager
async def lifespan(_: FastAPI):
    os.makedirs(settings.UPLOAD_DIR, exist_ok=True)
    init_db()
    yield


app = FastAPI(
    title=settings.APP_NAME,
    version="1.0.0",
    description="Gilgit-Baltistan travel platform: hotels, rides, guides, offline maps, safety. "
                "100% free stack: FastAPI + SQLite/PostgreSQL + OpenStreetMap.",
    lifespan=lifespan,
)
from fastapi.middleware.gzip import GZipMiddleware  # noqa: E402

app.add_middleware(GZipMiddleware, minimum_size=800)
app.add_middleware(CORSMiddleware, allow_origins=[o.strip() for o in settings.CORS_ORIGINS.split(",")],
                   allow_credentials=False, allow_methods=["*"], allow_headers=["*"])

for r in (auth, uploads, marketplace, content, hotels, rides, tours, bookings, social, discover, extras, explore, assistant, admin):
    app.include_router(r.router)
app.include_router(extras.share_page)
app.include_router(assistant.public)

app.include_router(uploads.files_router)


@app.get("/", tags=["health"])
def root():
    return {"app": settings.APP_NAME, "status": "ok", "docs": "/docs"}


@app.get("/health", tags=["health"])
def health():
    return {"status": "ok"}


@app.websocket("/ws")
async def ws(websocket: WebSocket, token: str):
    """Realtime: chat messages, notifications, driver live location.
    Client sends {"type":"location","lat":..,"lng":..,"booking_id":..} to stream driver position."""
    with SessionLocal() as db:
        user = _user_from_token(token, db)
    if not user:
        await websocket.close(code=4401)
        return
    await manager.connect(user.id, websocket)
    try:
        while True:
            msg = await websocket.receive_json()
            if msg.get("type") == "location" and msg.get("booking_id"):
                with SessionLocal() as db:
                    b = db.get(Booking, int(msg["booking_id"]))
                    if b and user.id in (b.partner_id, b.user_id):
                        other = b.user_id if user.id == b.partner_id else b.partner_id
                        await manager.send(other, {"type": "driver_location", "booking_id": b.id,
                                                   "lat": msg.get("lat"), "lng": msg.get("lng")})
            elif msg.get("type") == "ping":
                await websocket.send_json({"type": "pong"})
    except WebSocketDisconnect:
        manager.disconnect(user.id, websocket)
