from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, EmailStr, Field, model_validator


# ---------- auth
class RegisterIn(BaseModel):
    full_name: str = Field(min_length=2, max_length=120)
    email: EmailStr | None = None
    phone: str | None = Field(default=None, max_length=30)
    password: str = Field(min_length=6, max_length=72)
    role: Literal["user", "host", "driver", "guide"] = "user"
    referral_code: str | None = None

    @model_validator(mode="after")
    def need_contact(self):
        if not self.email and not self.phone:
            raise ValueError("Give an email or a phone number")
        return self


class LoginIn(BaseModel):
    login: str  # email or phone
    password: str


class ProfileUpdate(BaseModel):
    full_name: str | None = None
    phone: str | None = None
    nationality: str | None = None
    cnic_or_passport: str | None = None
    emergency_contact: str | None = None
    payout_account: str | None = None
    avatar_url: str | None = None
    documents: list[str] | None = None


# ---------- content
class RegionIn(BaseModel):
    name: str
    slug: str
    min_lat: float
    min_lng: float
    max_lat: float
    max_lng: float
    pack_url: str | None = None
    pack_size_mb: float | None = None
    pack_version: int = 1


class PlaceIn(BaseModel):
    name: str
    name_ur: str | None = None
    category: str
    description: str | None = None
    lat: float
    lng: float
    region_id: int | None = None
    photos: list[str] = []
    tags: dict = {}
    is_featured: bool = False


class RoadReportIn(BaseModel):
    road_name: str
    status: Literal["open", "closed", "partial", "landslide", "snow"]
    note: str | None = None
    lat: float | None = None
    lng: float | None = None


class TrekIn(BaseModel):
    name: str
    region_id: int | None = None
    difficulty: Literal["easy", "moderate", "hard", "extreme"] = "moderate"
    distance_km: float | None = None
    elevation_gain_m: int | None = None
    max_altitude_m: int | None = None
    days: int | None = None
    description: str | None = None
    gpx_url: str | None = None
    start_lat: float | None = None
    start_lng: float | None = None
    photos: list[str] = []


# ---------- hotels
class HotelIn(BaseModel):
    name: str
    type: Literal["hotel", "guesthouse", "camp", "homestay", "resort"] = "hotel"
    description: str | None = None
    address: str | None = None
    city: str | None = None
    lat: float
    lng: float
    region_id: int | None = None
    amenities: list[str] = []
    photos: list[str] = []
    phone: str | None = None
    free_cancellation_hours: int = 24


class HotelUpdate(BaseModel):
    name: str | None = None
    type: str | None = None
    description: str | None = None
    address: str | None = None
    city: str | None = None
    lat: float | None = None
    lng: float | None = None
    region_id: int | None = None
    amenities: list[str] | None = None
    photos: list[str] | None = None
    phone: str | None = None
    free_cancellation_hours: int | None = None


class RoomIn(BaseModel):
    name: str
    capacity: int = Field(2, ge=1)
    quantity: int = Field(1, ge=1)
    price_per_night: float = Field(gt=0)
    peak_price_per_night: float | None = None
    photos: list[str] = []


class RoomUpdate(BaseModel):
    name: str | None = None
    capacity: int | None = None
    quantity: int | None = None
    price_per_night: float | None = None
    peak_price_per_night: float | None = None
    photos: list[str] | None = None


class RoomBlockIn(BaseModel):
    days: list[date]
    count: int = 1


# ---------- rides
class VehicleIn(BaseModel):
    type: Literal["car", "jeep", "4x4", "coaster", "bike", "van"] = "car"
    make_model: str
    plate_number: str
    seats: int = 4
    photos: list[str] = []
    documents: list[str] = []


class FixedRouteIn(BaseModel):
    vehicle_id: int
    from_name: str
    to_name: str
    fare: float = Field(gt=0)
    notes: str | None = None


class DriverStateIn(BaseModel):
    is_online: bool
    lat: float | None = None
    lng: float | None = None


class RideRequestIn(BaseModel):
    pickup_name: str
    pickup_lat: float
    pickup_lng: float
    drop_name: str
    drop_lat: float
    drop_lng: float
    vehicle_type: str = "car"
    passengers: int = 1
    depart_at: datetime | None = None
    proposed_fare: float = Field(gt=0)


class RideOfferIn(BaseModel):
    vehicle_id: int
    fare: float = Field(gt=0)
    message: str | None = None


# ---------- tours
class TourIn(BaseModel):
    title: str
    kind: Literal["trek", "experience", "city_tour", "safari"] = "trek"
    trek_id: int | None = None
    description: str | None = None
    days: int = 1
    price_per_person: float = Field(gt=0)
    max_group: int = 10
    languages: list[str] = []
    photos: list[str] = []
    lat: float | None = None
    lng: float | None = None


class TourUpdate(BaseModel):
    title: str | None = None
    description: str | None = None
    days: int | None = None
    price_per_person: float | None = None
    max_group: int | None = None
    languages: list[str] | None = None
    photos: list[str] | None = None


# ---------- bookings
class BookingIn(BaseModel):
    type: Literal["hotel", "ride", "tour"]
    room_id: int | None = None
    rooms_count: int = 1
    check_in: date | None = None
    check_out: date | None = None
    fixed_route_id: int | None = None
    tour_id: int | None = None
    start_date: date | None = None
    guests: int = 1
    payment_method: Literal["cash", "jazzcash_manual", "easypaisa_manual", "bank_transfer"] = "cash"
    promo_code: str | None = None
    notes: str | None = None
    client_ref: str | None = None


class CheckInIn(BaseModel):
    code: str


class ProofIn(BaseModel):
    url: str


class ReviewIn(BaseModel):
    booking_id: int
    rating: int = Field(ge=1, le=5)
    comment: str | None = None


class ReplyIn(BaseModel):
    reply: str


class FavoriteIn(BaseModel):
    item_type: Literal["place", "hotel", "trek", "tour"]
    item_id: int


class MessageIn(BaseModel):
    body: str = Field(min_length=1, max_length=4000)
    client_ref: str | None = None


class SOSIn(BaseModel):
    lat: float
    lng: float
    message: str | None = None


# ---------- admin
class PromoIn(BaseModel):
    code: str
    percent_off: float = Field(gt=0, le=100)
    max_discount: float | None = None
    valid_until: date | None = None
    is_active: bool = True


class BroadcastIn(BaseModel):
    title: str
    body: str
    user_id: int | None = None  # None = everyone
    role: str | None = None     # or everyone with a role


class DecisionIn(BaseModel):
    status: Literal["approved", "rejected"]


class UserAdminUpdate(BaseModel):
    role: Literal["user", "host", "driver", "guide", "admin", "support"] | None = None
    is_active: bool | None = None
    verification: Literal["pending", "approved", "rejected"] | None = None


class DisputeIn(BaseModel):
    booking_id: int
    reason: str


class DisputeResolveIn(BaseModel):
    status: Literal["resolved", "refunded"]
    resolution: str


# ---------- extras
class ShareIn(BaseModel):
    booking_id: int | None = None
    hours: int = Field(24, ge=1, le=168)


class LocationIn(BaseModel):
    lat: float
    lng: float


class TripIn(BaseModel):
    title: str
    start_date: date | None = None
    end_date: date | None = None
    people: int = 1
    notes: str | None = None


class TripUpdate(BaseModel):
    title: str | None = None
    start_date: date | None = None
    end_date: date | None = None
    people: int | None = None
    notes: str | None = None


class TripItemIn(BaseModel):
    day: int = Field(1, ge=1)
    time: str | None = None
    title: str
    place_id: int | None = None
    hotel_id: int | None = None
    notes: str | None = None


class TripMemberIn(BaseModel):
    email_or_phone: str


class TripExpenseIn(BaseModel):
    title: str
    amount: float = Field(gt=0)
    paid_by_user_id: int | None = None


class BudgetIn(BaseModel):
    days: int = Field(ge=1, le=60)
    people: int = Field(1, ge=1, le=50)
    hotel_level: Literal["budget", "mid", "luxury"] = "mid"
    vehicle: Literal["none", "car", "jeep", "4x4"] = "car"
    distance_km: float = 0
    meals_per_day: int = 3


class PostIn(BaseModel):
    body: str = Field(min_length=2, max_length=3000)
    photos: list[str] = []
    kind: Literal["tip", "photo"] = "tip"


class EventIn(BaseModel):
    title: str
    description: str | None = None
    start_date: date
    end_date: date | None = None
    place_name: str | None = None
    lat: float | None = None
    lng: float | None = None
    photos: list[str] = []


class LostFoundIn(BaseModel):
    kind: Literal["lost", "found"]
    title: str
    description: str | None = None
    place_name: str | None = None
    lat: float | None = None
    lng: float | None = None
    booking_id: int | None = None
    contact: str | None = None
    photos: list[str] = []


class GuideIn(BaseModel):
    slug: str
    title: str
    category: Literal["foreigners", "altitude", "safety", "culture"]
    body_markdown: str


class BadgesIn(BaseModel):
    badges: list[str]
