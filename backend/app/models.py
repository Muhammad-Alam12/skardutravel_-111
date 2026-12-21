"""Database tables for the Gilgit-Baltistan travel platform.

Every table has created_at/updated_at so the mobile app can do offline
"delta sync": ask for everything changed since its last sync time.
"""
from datetime import date, datetime, timezone
from enum import Enum

from sqlalchemy import (
    Boolean, Date, DateTime, Enum as SAEnum, Float, ForeignKey, Integer, JSON,
    LargeBinary, String, Text, UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .database import Base


def utcnow() -> datetime:
    return datetime.now(timezone.utc).replace(tzinfo=None)


class Role(str, Enum):
    user = "user"
    host = "host"
    driver = "driver"
    guide = "guide"
    admin = "admin"
    support = "support"


class Status(str, Enum):
    pending = "pending"
    approved = "approved"
    rejected = "rejected"


class BookingStatus(str, Enum):
    pending = "pending"          # waiting for host/driver/guide
    confirmed = "confirmed"
    checked_in = "checked_in"
    completed = "completed"
    cancelled = "cancelled"
    rejected = "rejected"


class BookingType(str, Enum):
    hotel = "hotel"
    ride = "ride"
    tour = "tour"
    rental = "rental"


class PaymentMethod(str, Enum):
    cash = "cash"                      # pay on arrival, free
    jazzcash_manual = "jazzcash_manual"  # user sends money to partner's number + uploads receipt
    easypaisa_manual = "easypaisa_manual"
    bank_transfer = "bank_transfer"


class Timestamped:
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, index=True)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, onupdate=utcnow, index=True)


# ---------------------------------------------------------------- users
class User(Timestamped, Base):
    __tablename__ = "users"
    id: Mapped[int] = mapped_column(primary_key=True)
    email: Mapped[str | None] = mapped_column(String(255), unique=True, index=True)
    phone: Mapped[str | None] = mapped_column(String(30), unique=True, index=True)
    full_name: Mapped[str] = mapped_column(String(120))
    password_hash: Mapped[str] = mapped_column(String(255))
    role: Mapped[Role] = mapped_column(SAEnum(Role), default=Role.user, index=True)
    verification: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.approved)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    cnic_or_passport: Mapped[str | None] = mapped_column(String(40))
    nationality: Mapped[str | None] = mapped_column(String(60))
    avatar_url: Mapped[str | None] = mapped_column(String(500))
    payout_account: Mapped[str | None] = mapped_column(String(120))  # JazzCash/Easypaisa/IBAN for partners
    emergency_contact: Mapped[str | None] = mapped_column(String(60))
    loyalty_points: Mapped[int] = mapped_column(Integer, default=0)
    documents: Mapped[list | None] = mapped_column(JSON, default=list)  # uploaded file urls for verification
    referral_code: Mapped[str | None] = mapped_column(String(20), unique=True, index=True)
    referred_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    badges: Mapped[list | None] = mapped_column(JSON, default=list)  # verified, superhost, top_guide


# ---------------------------------------------------------------- map content
class Region(Timestamped, Base):
    """Offline map pack region: Gilgit, Hunza-Nagar, Skardu-Shigar-Khaplu..."""
    __tablename__ = "regions"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(120), unique=True)
    slug: Mapped[str] = mapped_column(String(120), unique=True, index=True)
    min_lat: Mapped[float] = mapped_column(Float)
    min_lng: Mapped[float] = mapped_column(Float)
    max_lat: Mapped[float] = mapped_column(Float)
    max_lng: Mapped[float] = mapped_column(Float)
    pack_url: Mapped[str | None] = mapped_column(String(500))  # .pmtiles/.mbtiles you host for free (GitHub Releases, Cloudflare R2 free tier, own server)
    pack_size_mb: Mapped[float | None] = mapped_column(Float)
    pack_version: Mapped[int] = mapped_column(Integer, default=1)


class Place(Timestamped, Base):
    """Any point of interest: viewpoint, lake, fort, fuel, ATM, hospital, checkpost, campsite..."""
    __tablename__ = "places"
    id: Mapped[int] = mapped_column(primary_key=True)
    osm_id: Mapped[str | None] = mapped_column(String(40), unique=True, index=True)
    name: Mapped[str] = mapped_column(String(200), index=True)
    name_ur: Mapped[str | None] = mapped_column(String(200))
    category: Mapped[str] = mapped_column(String(60), index=True)
    description: Mapped[str | None] = mapped_column(Text)
    lat: Mapped[float] = mapped_column(Float, index=True)
    lng: Mapped[float] = mapped_column(Float, index=True)
    region_id: Mapped[int | None] = mapped_column(ForeignKey("regions.id"))
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    tags: Mapped[dict | None] = mapped_column(JSON, default=dict)
    is_featured: Mapped[bool] = mapped_column(Boolean, default=False)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)
    # places added by travelers wait for admin approval; seeded/OSM/admin places are approved
    approval: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.approved, index=True)
    submitted_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    address: Mapped[str | None] = mapped_column(String(300))
    entry_fee: Mapped[float | None] = mapped_column(Float)
    opening_hours: Mapped[str | None] = mapped_column(String(120))


class RoadStatus(Timestamped, Base):
    """Road / pass status: KKH, Skardu Road, Babusar, Deosai, Shandur, Khunjerab..."""
    __tablename__ = "road_status"
    id: Mapped[int] = mapped_column(primary_key=True)
    road_name: Mapped[str] = mapped_column(String(150), index=True)
    status: Mapped[str] = mapped_column(String(30))  # open | closed | partial | landslide | snow
    note: Mapped[str | None] = mapped_column(Text)
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    reported_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"))
    approval: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.pending)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)


class Trek(Timestamped, Base):
    __tablename__ = "treks"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(200), index=True)
    region_id: Mapped[int | None] = mapped_column(ForeignKey("regions.id"))
    difficulty: Mapped[str] = mapped_column(String(20))  # easy | moderate | hard | extreme
    distance_km: Mapped[float | None] = mapped_column(Float)
    elevation_gain_m: Mapped[int | None] = mapped_column(Integer)
    max_altitude_m: Mapped[int | None] = mapped_column(Integer)
    days: Mapped[int | None] = mapped_column(Integer)
    description: Mapped[str | None] = mapped_column(Text)
    gpx_url: Mapped[str | None] = mapped_column(String(500))
    start_lat: Mapped[float | None] = mapped_column(Float)
    start_lng: Mapped[float | None] = mapped_column(Float)
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)


# ---------------------------------------------------------------- hotels
class Hotel(Timestamped, Base):
    __tablename__ = "hotels"
    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    name: Mapped[str] = mapped_column(String(200), index=True)
    type: Mapped[str] = mapped_column(String(40), default="hotel")  # hotel | guesthouse | camp | homestay
    description: Mapped[str | None] = mapped_column(Text)
    address: Mapped[str | None] = mapped_column(String(300))
    city: Mapped[str | None] = mapped_column(String(80), index=True)
    lat: Mapped[float] = mapped_column(Float)
    lng: Mapped[float] = mapped_column(Float)
    region_id: Mapped[int | None] = mapped_column(ForeignKey("regions.id"))
    amenities: Mapped[list | None] = mapped_column(JSON, default=list)  # heater, hot_water, backup_power, wifi, parking
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    phone: Mapped[str | None] = mapped_column(String(30))
    free_cancellation_hours: Mapped[int] = mapped_column(Integer, default=24)
    approval: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.pending, index=True)
    is_featured: Mapped[bool] = mapped_column(Boolean, default=False)
    rating_avg: Mapped[float] = mapped_column(Float, default=0)
    rating_count: Mapped[int] = mapped_column(Integer, default=0)
    badges: Mapped[list | None] = mapped_column(JSON, default=list)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)
    # extra details hosts can fill in
    check_in_time: Mapped[str | None] = mapped_column(String(10))   # "14:00"
    check_out_time: Mapped[str | None] = mapped_column(String(10))  # "12:00"
    policies: Mapped[str | None] = mapped_column(Text)
    meal_plans: Mapped[list | None] = mapped_column(JSON, default=list)      # [{"name":"Breakfast","price":800}]
    extra_services: Mapped[list | None] = mapped_column(JSON, default=list)  # [{"name":"Airport pickup","price":3000}]
    whatsapp: Mapped[str | None] = mapped_column(String(30))
    email: Mapped[str | None] = mapped_column(String(120))
    website: Mapped[str | None] = mapped_column(String(200))

    rooms: Mapped[list["Room"]] = relationship(back_populates="hotel", cascade="all, delete-orphan")


class Room(Timestamped, Base):
    __tablename__ = "rooms"
    id: Mapped[int] = mapped_column(primary_key=True)
    hotel_id: Mapped[int] = mapped_column(ForeignKey("hotels.id", ondelete="CASCADE"), index=True)
    name: Mapped[str] = mapped_column(String(120))
    capacity: Mapped[int] = mapped_column(Integer, default=2)
    quantity: Mapped[int] = mapped_column(Integer, default=1)  # how many identical rooms
    price_per_night: Mapped[float] = mapped_column(Float)      # PKR
    peak_price_per_night: Mapped[float | None] = mapped_column(Float)  # June-August
    photos: Mapped[list | None] = mapped_column(JSON, default=list)

    hotel: Mapped[Hotel] = relationship(back_populates="rooms")


class RoomBlock(Base):
    """Host closes a room for given dates (offline bookings, maintenance)."""
    __tablename__ = "room_blocks"
    id: Mapped[int] = mapped_column(primary_key=True)
    room_id: Mapped[int] = mapped_column(ForeignKey("rooms.id", ondelete="CASCADE"), index=True)
    day: Mapped[date] = mapped_column(Date, index=True)
    count: Mapped[int] = mapped_column(Integer, default=1)


# ---------------------------------------------------------------- vehicles / rides
class Vehicle(Timestamped, Base):
    __tablename__ = "vehicles"
    id: Mapped[int] = mapped_column(primary_key=True)
    driver_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    type: Mapped[str] = mapped_column(String(30))  # car | jeep | 4x4 | coaster | bike
    make_model: Mapped[str] = mapped_column(String(120))
    plate_number: Mapped[str] = mapped_column(String(30))
    seats: Mapped[int] = mapped_column(Integer, default=4)
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    documents: Mapped[list | None] = mapped_column(JSON, default=list)
    approval: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.pending)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)
    # car rental (by the day)
    rent_per_day: Mapped[float | None] = mapped_column(Float)   # PKR; empty = not for rent
    with_driver: Mapped[bool] = mapped_column(Boolean, default=True)
    self_drive: Mapped[bool] = mapped_column(Boolean, default=False)
    fuel_included: Mapped[bool] = mapped_column(Boolean, default=False)
    city: Mapped[str | None] = mapped_column(String(80), index=True)
    features: Mapped[list | None] = mapped_column(JSON, default=list)  # ac, 4wd, roof_rack, music
    description: Mapped[str | None] = mapped_column(Text)


class FixedRoute(Timestamped, Base):
    """Driver's fixed fare, e.g. Raikot Bridge -> Fairy Meadows (Tato) by jeep."""
    __tablename__ = "fixed_routes"
    id: Mapped[int] = mapped_column(primary_key=True)
    driver_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    vehicle_id: Mapped[int] = mapped_column(ForeignKey("vehicles.id"))
    from_name: Mapped[str] = mapped_column(String(150), index=True)
    to_name: Mapped[str] = mapped_column(String(150), index=True)
    fare: Mapped[float] = mapped_column(Float)
    notes: Mapped[str | None] = mapped_column(Text)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)


class DriverState(Base):
    __tablename__ = "driver_state"
    driver_id: Mapped[int] = mapped_column(ForeignKey("users.id"), primary_key=True)
    is_online: Mapped[bool] = mapped_column(Boolean, default=False)
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)


class RideRequest(Timestamped, Base):
    """inDrive style: traveler proposes a fare, drivers counter-offer, traveler accepts one."""
    __tablename__ = "ride_requests"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    pickup_name: Mapped[str] = mapped_column(String(200))
    pickup_lat: Mapped[float] = mapped_column(Float)
    pickup_lng: Mapped[float] = mapped_column(Float)
    drop_name: Mapped[str] = mapped_column(String(200))
    drop_lat: Mapped[float] = mapped_column(Float)
    drop_lng: Mapped[float] = mapped_column(Float)
    vehicle_type: Mapped[str] = mapped_column(String(30), default="car")
    passengers: Mapped[int] = mapped_column(Integer, default=1)
    depart_at: Mapped[datetime | None] = mapped_column(DateTime)
    proposed_fare: Mapped[float] = mapped_column(Float)
    status: Mapped[str] = mapped_column(String(20), default="open", index=True)  # open | accepted | cancelled | expired
    accepted_offer_id: Mapped[int | None] = mapped_column(Integer)


class RideOffer(Timestamped, Base):
    __tablename__ = "ride_offers"
    __table_args__ = (UniqueConstraint("request_id", "driver_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    request_id: Mapped[int] = mapped_column(ForeignKey("ride_requests.id", ondelete="CASCADE"), index=True)
    driver_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    vehicle_id: Mapped[int] = mapped_column(ForeignKey("vehicles.id"))
    fare: Mapped[float] = mapped_column(Float)
    message: Mapped[str | None] = mapped_column(String(300))
    status: Mapped[str] = mapped_column(String(20), default="pending")  # pending | accepted | declined


# ---------------------------------------------------------------- guides / tours
class TourPackage(Timestamped, Base):
    """Guide treks, jeep safaris, and experiences (cooking with a Hunza family...)."""
    __tablename__ = "tour_packages"
    id: Mapped[int] = mapped_column(primary_key=True)
    guide_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    trek_id: Mapped[int | None] = mapped_column(ForeignKey("treks.id"))
    title: Mapped[str] = mapped_column(String(200), index=True)
    kind: Mapped[str] = mapped_column(String(30), default="trek")  # trek | experience | city_tour | safari
    description: Mapped[str | None] = mapped_column(Text)
    days: Mapped[int] = mapped_column(Integer, default=1)
    price_per_person: Mapped[float] = mapped_column(Float)
    max_group: Mapped[int] = mapped_column(Integer, default=10)
    languages: Mapped[list | None] = mapped_column(JSON, default=list)
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    approval: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.pending)
    rating_avg: Mapped[float] = mapped_column(Float, default=0)
    rating_count: Mapped[int] = mapped_column(Integer, default=0)
    badges: Mapped[list | None] = mapped_column(JSON, default=list)
    is_deleted: Mapped[bool] = mapped_column(Boolean, default=False)


# ---------------------------------------------------------------- bookings / payments
class Booking(Timestamped, Base):
    __tablename__ = "bookings"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(20), unique=True, index=True)  # shown as QR for check-in
    type: Mapped[BookingType] = mapped_column(SAEnum(BookingType), index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    partner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)  # host / driver / guide
    hotel_id: Mapped[int | None] = mapped_column(ForeignKey("hotels.id"))
    room_id: Mapped[int | None] = mapped_column(ForeignKey("rooms.id"))
    rooms_count: Mapped[int] = mapped_column(Integer, default=1)
    check_in: Mapped[date | None] = mapped_column(Date)
    check_out: Mapped[date | None] = mapped_column(Date)
    ride_request_id: Mapped[int | None] = mapped_column(ForeignKey("ride_requests.id"))
    fixed_route_id: Mapped[int | None] = mapped_column(ForeignKey("fixed_routes.id"))
    tour_id: Mapped[int | None] = mapped_column(ForeignKey("tour_packages.id"))
    vehicle_id: Mapped[int | None] = mapped_column(ForeignKey("vehicles.id"))
    end_date: Mapped[date | None] = mapped_column(Date)
    offer_id: Mapped[int | None] = mapped_column(ForeignKey("offers.id"))
    extras: Mapped[list | None] = mapped_column(JSON, default=list)  # chosen meal plans / services
    start_date: Mapped[date | None] = mapped_column(Date)
    guests: Mapped[int] = mapped_column(Integer, default=1)
    amount: Mapped[float] = mapped_column(Float)
    discount: Mapped[float] = mapped_column(Float, default=0)
    commission: Mapped[float] = mapped_column(Float, default=0)
    payment_method: Mapped[PaymentMethod] = mapped_column(SAEnum(PaymentMethod), default=PaymentMethod.cash)
    payment_status: Mapped[str] = mapped_column(String(20), default="unpaid")  # unpaid | proof_uploaded | paid | refunded
    payment_proof_url: Mapped[str | None] = mapped_column(String(500))
    status: Mapped[BookingStatus] = mapped_column(SAEnum(BookingStatus), default=BookingStatus.pending, index=True)
    notes: Mapped[str | None] = mapped_column(Text)
    promo_code: Mapped[str | None] = mapped_column(String(40))
    client_ref: Mapped[str | None] = mapped_column(String(64), unique=True)  # idempotency key from offline queue


class PromoCode(Timestamped, Base):
    __tablename__ = "promo_codes"
    id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(String(40), unique=True)
    percent_off: Mapped[float] = mapped_column(Float, default=0)
    max_discount: Mapped[float | None] = mapped_column(Float)
    valid_until: Mapped[date | None] = mapped_column(Date)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)


class Dispute(Timestamped, Base):
    __tablename__ = "disputes"
    id: Mapped[int] = mapped_column(primary_key=True)
    booking_id: Mapped[int] = mapped_column(ForeignKey("bookings.id"))
    raised_by_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    reason: Mapped[str] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(20), default="open")  # open | resolved | refunded
    resolution: Mapped[str | None] = mapped_column(Text)


class Payout(Timestamped, Base):
    """Money the app sent to a partner for completed bookings (admin 'mark paid')."""
    __tablename__ = "payouts"
    id: Mapped[int] = mapped_column(primary_key=True)
    partner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    amount: Mapped[float] = mapped_column(Float, default=0)
    booking_ids: Mapped[list | None] = mapped_column(JSON, default=list)
    note: Mapped[str | None] = mapped_column(Text)


# ---------------------------------------------------------------- social
class Review(Timestamped, Base):
    __tablename__ = "reviews"
    __table_args__ = (UniqueConstraint("booking_id", "author_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    booking_id: Mapped[int] = mapped_column(ForeignKey("bookings.id"))
    author_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    target_type: Mapped[str] = mapped_column(String(20))  # hotel | driver | tour | user
    target_id: Mapped[int] = mapped_column(Integer, index=True)
    rating: Mapped[int] = mapped_column(Integer)
    comment: Mapped[str | None] = mapped_column(Text)
    reply: Mapped[str | None] = mapped_column(Text)


class Favorite(Base):
    __tablename__ = "favorites"
    __table_args__ = (UniqueConstraint("user_id", "item_type", "item_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    item_type: Mapped[str] = mapped_column(String(20))  # place | hotel | trek | tour
    item_id: Mapped[int] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class Message(Base):
    __tablename__ = "messages"
    id: Mapped[int] = mapped_column(primary_key=True)
    booking_id: Mapped[int | None] = mapped_column(ForeignKey("bookings.id"), index=True)
    sender_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    receiver_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    body: Mapped[str] = mapped_column(Text)
    client_ref: Mapped[str | None] = mapped_column(String(64), unique=True)
    is_read: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, index=True)


class Notification(Base):
    __tablename__ = "notifications"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), index=True)  # None = broadcast
    title: Mapped[str] = mapped_column(String(200))
    body: Mapped[str] = mapped_column(Text)
    data: Mapped[dict | None] = mapped_column(JSON, default=dict)
    is_read: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, index=True)


class SOSAlert(Base):
    __tablename__ = "sos_alerts"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    lat: Mapped[float] = mapped_column(Float)
    lng: Mapped[float] = mapped_column(Float)
    message: Mapped[str | None] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(20), default="open")  # open | handled
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class SearchLog(Base):
    __tablename__ = "search_logs"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int | None] = mapped_column(Integer)
    query: Mapped[str] = mapped_column(String(200), index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, index=True)


# ---------------------------------------------------------------- extras
class ShareLink(Base):
    """Family follows the traveler's live location on a public link."""
    __tablename__ = "share_links"
    id: Mapped[int] = mapped_column(primary_key=True)
    token: Mapped[str] = mapped_column(String(40), unique=True, index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    booking_id: Mapped[int | None] = mapped_column(ForeignKey("bookings.id"))
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    expires_at: Mapped[datetime] = mapped_column(DateTime)
    updated_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow, onupdate=utcnow)


class Guide(Timestamped, Base):
    """Info articles: foreigner NOC/permits, altitude sickness, safety, culture."""
    __tablename__ = "guides"
    id: Mapped[int] = mapped_column(primary_key=True)
    slug: Mapped[str] = mapped_column(String(120), unique=True, index=True)
    title: Mapped[str] = mapped_column(String(200))
    category: Mapped[str] = mapped_column(String(40))
    body_markdown: Mapped[str] = mapped_column(Text)


class Trip(Timestamped, Base):
    __tablename__ = "trips"
    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    title: Mapped[str] = mapped_column(String(200))
    start_date: Mapped[date | None] = mapped_column(Date)
    end_date: Mapped[date | None] = mapped_column(Date)
    people: Mapped[int] = mapped_column(Integer, default=1)
    notes: Mapped[str | None] = mapped_column(Text)


class TripItem(Base):
    __tablename__ = "trip_items"
    id: Mapped[int] = mapped_column(primary_key=True)
    trip_id: Mapped[int] = mapped_column(ForeignKey("trips.id", ondelete="CASCADE"), index=True)
    day: Mapped[int] = mapped_column(Integer, default=1)
    time: Mapped[str | None] = mapped_column(String(10))
    title: Mapped[str] = mapped_column(String(200))
    place_id: Mapped[int | None] = mapped_column(ForeignKey("places.id"))
    hotel_id: Mapped[int | None] = mapped_column(ForeignKey("hotels.id"))
    notes: Mapped[str | None] = mapped_column(Text)


class TripMember(Base):
    __tablename__ = "trip_members"
    __table_args__ = (UniqueConstraint("trip_id", "user_id"),)
    id: Mapped[int] = mapped_column(primary_key=True)
    trip_id: Mapped[int] = mapped_column(ForeignKey("trips.id", ondelete="CASCADE"), index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)


class TripExpense(Base):
    __tablename__ = "trip_expenses"
    id: Mapped[int] = mapped_column(primary_key=True)
    trip_id: Mapped[int] = mapped_column(ForeignKey("trips.id", ondelete="CASCADE"), index=True)
    title: Mapped[str] = mapped_column(String(200))
    amount: Mapped[float] = mapped_column(Float)
    paid_by_user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)


class PlacePost(Timestamped, Base):
    """Traveler photos & tips on a place; admin moderates."""
    __tablename__ = "place_posts"
    id: Mapped[int] = mapped_column(primary_key=True)
    place_id: Mapped[int] = mapped_column(ForeignKey("places.id"), index=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    kind: Mapped[str] = mapped_column(String(10), default="tip")  # tip | photo
    body: Mapped[str] = mapped_column(Text)
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    approval: Mapped[Status] = mapped_column(SAEnum(Status), default=Status.pending, index=True)


class Event(Timestamped, Base):
    """Shandur Polo Festival, Silk Route Festival, Navroz, cherry blossom..."""
    __tablename__ = "events"
    id: Mapped[int] = mapped_column(primary_key=True)
    title: Mapped[str] = mapped_column(String(200))
    description: Mapped[str | None] = mapped_column(Text)
    start_date: Mapped[date] = mapped_column(Date, index=True)
    end_date: Mapped[date | None] = mapped_column(Date)
    place_name: Mapped[str | None] = mapped_column(String(200))
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    photos: Mapped[list | None] = mapped_column(JSON, default=list)


class LostFound(Timestamped, Base):
    __tablename__ = "lost_found"
    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    kind: Mapped[str] = mapped_column(String(10))  # lost | found
    title: Mapped[str] = mapped_column(String(200))
    description: Mapped[str | None] = mapped_column(Text)
    place_name: Mapped[str | None] = mapped_column(String(200))
    lat: Mapped[float | None] = mapped_column(Float)
    lng: Mapped[float | None] = mapped_column(Float)
    booking_id: Mapped[int | None] = mapped_column(ForeignKey("bookings.id"))
    contact: Mapped[str | None] = mapped_column(String(120))
    photos: Mapped[list | None] = mapped_column(JSON, default=list)
    is_resolved: Mapped[bool] = mapped_column(Boolean, default=False)


class Offer(Timestamped, Base):
    """Deals partners or admin publish: '20% off in winter', 'Free breakfast', 'Jeep + driver 3 days for 30,000'."""
    __tablename__ = "offers"
    id: Mapped[int] = mapped_column(primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    target_type: Mapped[str] = mapped_column(String(20), index=True)  # hotel | vehicle | tour | general
    target_id: Mapped[int | None] = mapped_column(Integer, index=True)
    title: Mapped[str] = mapped_column(String(200))
    description: Mapped[str | None] = mapped_column(Text)
    discount_percent: Mapped[float] = mapped_column(Float, default=0)
    special_price: Mapped[float | None] = mapped_column(Float)
    image: Mapped[str | None] = mapped_column(String(500))
    valid_from: Mapped[date | None] = mapped_column(Date)
    valid_to: Mapped[date | None] = mapped_column(Date)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)


class StoredFile(Base):
    """Uploads kept inside the database, for free hosts whose disk is wiped on restart."""
    __tablename__ = "stored_files"
    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(200), unique=True, index=True)
    content_type: Mapped[str] = mapped_column(String(80))
    data: Mapped[bytes] = mapped_column(LargeBinary)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=utcnow)
