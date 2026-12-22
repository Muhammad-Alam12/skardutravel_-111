"""Demo (dummy) data so every screen of the app has something to show.

Runs once on startup when SEED_DEMO is on (default). Safe to run again: it stops if the demo host exists.
All demo accounts use the password DEMO_PASSWORD. Remove them any time from the admin panel.
"""
from datetime import date, datetime, time, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from .models import (Booking, BookingStatus, BookingType, DriverState, FixedRoute, Hotel, LostFound, Message,
                     Notification,
                     Offer, PaymentMethod, Place, PlacePost, Region, Review, Role, Room, Status, TourPackage, Trek, utcnow,
                     User, Vehicle)
from .security import hash_password, verify_password
from .utils import referral_code

DEMO_PASSWORD = "demo1234"
D = "@demo.skardutravel.pk"


def pic(seed: str, w: int = 900, h: int = 600) -> str:
    return f"https://picsum.photos/seed/{seed}/{w}/{h}"


USERS = [  # key, name, role, phone, badges
    ("traveler", "Ayesha Khan", Role.user, "03001110001", []),
    ("traveler2", "Bilal Ahmed", Role.user, "03001110002", []),
    ("host", "Karim Baig (Hunza Host)", Role.host, "03001110003", ["verified", "superhost"]),
    ("host2", "Sakina Hussain (Skardu Host)", Role.host, "03001110004", ["verified"]),
    ("driver", "Ali Raza (Driver)", Role.driver, "03001110005", ["verified"]),
    ("driver2", "Nadir Shah (Jeep Driver)", Role.driver, "03001110006", ["verified"]),
    ("guide", "Ghulam Abbas (Guide)", Role.guide, "03001110007", ["verified", "top_guide"]),
    ("support", "Support Desk", Role.support, "03001110008", []),
]

HOTELS = [  # owner, name, type, city, lat, lng, region slug, amenities, rooms[(name, cap, qty, price, peak)]
    ("host", "Eagle's Nest Hotel", "hotel", "Duikar, Hunza", 36.3346, 74.6997, "hunza-nagar",
     ["heater", "hot_water", "wifi", "parking", "backup_power", "restaurant"],
     [("Deluxe Double", 2, 6, 14000, 19000), ("Family Suite", 4, 2, 24000, 32000)]),
    ("host", "Karimabad Heritage Guesthouse", "guesthouse", "Karimabad, Hunza", 36.3237, 74.6667, "hunza-nagar",
     ["hot_water", "wifi", "parking"], [("Standard Room", 2, 5, 6500, 9000), ("Triple Room", 3, 3, 8500, 11500)]),
    ("host", "Attabad Lake Camps", "camp", "Attabad Lake", 36.3221, 74.8578, "hunza-nagar",
     ["heater", "parking", "bonfire"], [("Glamping Tent", 2, 8, 9000, 13000)]),
    ("host2", "Shangrila View Resort", "hotel", "Lower Kachura, Skardu", 35.4296, 75.4562, "skardu",
     ["heater", "hot_water", "wifi", "parking", "restaurant", "backup_power"],
     [("Lake View Room", 2, 10, 18000, 26000), ("Executive Suite", 4, 3, 32000, 42000)]),
    ("host2", "Skardu Inn", "hotel", "Skardu City", 35.2971, 75.6333, "skardu",
     ["hot_water", "wifi", "parking"], [("Budget Double", 2, 8, 5000, 7000)]),
    ("host2", "Khaplu Homestay", "homestay", "Khaplu", 35.1569, 76.3369, "skardu",
     ["hot_water", "home_food"], [("Family Room", 4, 2, 7000, 9000)]),
    ("host", "Fairy Meadows Cottages", "camp", "Fairy Meadows", 35.3860, 74.5836, "fairy-meadows",
     ["heater", "hot_water", "bonfire"], [("Wooden Cottage", 3, 6, 10000, 15000)]),
    ("host2", "Deosai Base Camp", "camp", "Sadpara Road", 35.1930, 75.6230, "astore-deosai",
     ["heater", "bonfire"], [("Camping Tent", 2, 6, 4500, 6000)]),
    ("host", "Gilgit Serena Lodge (demo)", "hotel", "Gilgit City", 35.9208, 74.3089, "gilgit",
     ["heater", "hot_water", "wifi", "parking", "restaurant"], [("Superior Room", 2, 12, 16000, 21000)]),
    ("host", "Phander Lake Guesthouse", "guesthouse", "Phander, Ghizer", 36.1600, 72.9350, "ghizer",
     ["hot_water", "parking"], [("Lake Room", 2, 4, 5500, 7500)]),
]

MEALS = [{"name": "Breakfast", "price": 900}, {"name": "Half board (breakfast + dinner)", "price": 2500}]
SERVICES = [{"name": "Airport/bus stand pickup", "price": 2500}, {"name": "Bonfire evening", "price": 1500},
            {"name": "Laundry", "price": 800}]

VEHICLES = [  # owner, type, model, plate, seats, rent/day, city, self_drive, features
    ("driver", "car", "Toyota Corolla GLi", "GLT-1234", 4, 8500, "Gilgit", False, ["ac"]),
    ("driver", "4x4", "Toyota Prado TX", "SKD-772", 7, 19000, "Skardu", False, ["4wd", "ac", "roof_rack"]),
    ("driver2", "jeep", "Toyota Land Cruiser 70 (Fairy Meadows)", "RKT-55", 6, 13000, "Raikot", False, ["4wd"]),
    ("driver2", "coaster", "Toyota Coaster 22-seater", "ISB-909", 22, 28000, "Islamabad", False, ["ac", "music"]),
    ("driver", "car", "Suzuki Alto (self-drive)", "HZA-21", 4, 5500, "Hunza", True, []),
    ("driver2", "bike", "Honda CG125 (self-drive)", "SKD-125", 2, 2500, "Skardu", True, []),
]

ROUTES = [  # owner, vehicle plate, from, to, fare
    ("driver", "GLT-1234", "Gilgit", "Karimabad, Hunza", 9000),
    ("driver", "SKD-772", "Skardu", "Deosai Plains (day trip)", 18000),
    ("driver", "SKD-772", "Skardu", "Shigar Fort & Cold Desert", 9000),
    ("driver2", "RKT-55", "Raikot Bridge", "Fairy Meadows trailhead (Tato)", 12000),
    ("driver2", "ISB-909", "Islamabad", "Gilgit", 75000),
]

TOURS = [  # title, kind, days, price, group, lat, lng, desc
    ("Hunza Valley 5-Day Classic", "city_tour", 5, 55000, 12, 36.3167, 74.65,
     "Karimabad, Altit & Baltit forts, Attabad Lake boating, Passu Cones and Khunjerab Pass."),
    ("Fairy Meadows & Nanga Parbat Base Camp", "trek", 4, 48000, 10, 35.386, 74.5836,
     "Jeep from Raikot, hike to Fairy Meadows, day trek to Beyal Camp and Nanga Parbat base camp."),
    ("Skardu & Deosai Jeep Safari", "safari", 3, 39000, 8, 35.0, 75.4,
     "Sheosar Lake, Deosai plains wildlife spotting, Upper Kachura and Shangrila."),
    ("Khaplu & Shigar Heritage Weekend", "experience", 2, 22000, 10, 35.15, 76.33,
     "Stay near Khaplu Palace, Chaqchan Mosque, Shigar Fort and the Sarfaranga cold desert."),
    ("Rakaposhi Base Camp Day Hike", "trek", 1, 9000, 12, 36.1440, 74.4890,
     "Start from Minapin, hike through Tagaphari meadows to Rakaposhi base camp."),
]

REVIEWS = ["Spotless rooms and the view was unreal.", "Hot water and heater worked all night, very helpful staff.",
           "Great value for Hunza, food was tasty.", "Driver was careful on the KKH and on time.",
           "Our guide knew every peak by name. Highly recommended!"]

POSTS = ["Go early morning, the lake is glass-still before 9 am.", "Boating costs about PKR 1,000 per person.",
         "Carry a jacket, it gets cold after sunset even in June.", "Road was open today, minor repairs near the tunnel."]


def seed_demo(db: Session):
    if db.scalar(select(User).where(User.email == f"host{D}")):
        return
    pw = hash_password(DEMO_PASSWORD)
    u: dict[str, User] = {}
    for key, name, role, phone, badges in USERS:
        u[key] = User(full_name=name, email=f"{key}{D}", phone=phone, role=role, password_hash=pw,
                      badges=badges, referral_code=referral_code(db), nationality="Pakistani",
                      payout_account=f"JazzCash {phone}" if role in (Role.host, Role.driver, Role.guide) else None)
        db.add(u[key])
        db.flush()
    regions = {r.slug: r.id for r in db.scalars(select(Region))}
    today = date.today()

    hotels, rooms = [], []
    for i, (owner, name, typ, city, lat, lng, reg, amen, rms) in enumerate(HOTELS):
        h = Hotel(owner_id=u[owner].id, name=name, type=typ, city=city, address=city, lat=lat, lng=lng,
                  region_id=regions.get(reg), amenities=amen, approval=Status.approved, is_featured=i < 4,
                  photos=[pic(f"gbhotel{i}a"), pic(f"gbhotel{i}b"), pic(f"gbhotel{i}c")],
                  description=f"{name} in {city}. Comfortable rooms, mountain views and warm Gilgit-Baltistan hospitality.",
                  phone=u[owner].phone, whatsapp=u[owner].phone, email=f"{owner}{D}",
                  check_in_time="14:00", check_out_time="12:00", meal_plans=MEALS, extra_services=SERVICES,
                  policies="Free cancellation up to 24 hours before check-in. Valid CNIC/passport required. No smoking in rooms.",
                  badges=["verified"] + (["superhost"] if owner == "host" else []), free_cancellation_hours=24)
        db.add(h)
        db.flush()
        hotels.append(h)
        for j, (rn, cap, qty, price, peak) in enumerate(rms):
            r = Room(hotel_id=h.id, name=rn, capacity=cap, quantity=qty, price_per_night=price,
                     peak_price_per_night=peak, photos=[pic(f"gbroom{i}{j}")])
            db.add(r)
            db.flush()
            rooms.append((h, r))

    vehicles = {}
    for i, (owner, typ, model, plate, seats, rent, city, self_drive, feats) in enumerate(VEHICLES):
        v = Vehicle(driver_id=u[owner].id, type=typ, make_model=model, plate_number=plate, seats=seats,
                    rent_per_day=rent, city=city, self_drive=self_drive, with_driver=not self_drive,
                    fuel_included=not self_drive and typ != "coaster", features=feats, approval=Status.approved,
                    photos=[pic(f"gbcar{i}")], description=f"{model}, well maintained, ideal for {city} and nearby valleys.")
        db.add(v)
        db.flush()
        vehicles[plate] = v
    for owner, plate, a, b, fare in ROUTES:
        db.add(FixedRoute(driver_id=u[owner].id, vehicle_id=vehicles[plate].id, from_name=a, to_name=b, fare=fare,
                          notes="Fuel included. Stops for photos on the way."))
    db.add(DriverState(driver_id=u["driver"].id, is_online=True, lat=35.9208, lng=74.3089))
    db.add(DriverState(driver_id=u["driver2"].id, is_online=True, lat=35.2971, lng=75.6333))

    treks = list(db.scalars(select(Trek)))
    tours = []
    for i, (title, kind, days, price, group, lat, lng, desc) in enumerate(TOURS):
        t = TourPackage(guide_id=u["guide"].id, title=title, kind=kind, days=days, price_per_person=price,
                        max_group=group, languages=["English", "Urdu", "Burushaski" if i == 0 else "Balti"],
                        photos=[pic(f"gbtour{i}a"), pic(f"gbtour{i}b")], lat=lat, lng=lng, description=desc,
                        approval=Status.approved, badges=["top_guide"],
                        trek_id=treks[i].id if kind == "trek" and i < len(treks) else None)
        db.add(t)
        db.flush()
        tours.append(t)

    # Offers on real listings
    db.add(Offer(owner_id=hotels[0].owner_id, target_type="hotel", target_id=hotels[0].id, title="Winter deal: 20% off",
                 description="Stay 2+ nights this winter and save 20%.", discount_percent=20, image=pic("gboffer1"),
                 valid_from=today, valid_to=today + timedelta(days=90)))
    db.add(Offer(owner_id=hotels[3].owner_id, target_type="hotel", target_id=hotels[3].id, title="Honeymoon package",
                 description="Lake-view room with candle-light dinner, 15% off.", discount_percent=15, image=pic("gboffer2"),
                 valid_from=today, valid_to=today + timedelta(days=120)))
    db.add(Offer(owner_id=u["driver"].id, target_type="vehicle", target_id=vehicles["SKD-772"].id,
                 title="Prado weekly rental -10%", description="Rent 5+ days and get 10% off.", discount_percent=10,
                 image=pic("gboffer3"), valid_from=today, valid_to=today + timedelta(days=60)))
    db.add(Offer(owner_id=u["guide"].id, target_type="tour", target_id=tours[0].id, title="Early bird Hunza tour",
                 description="Book the spring Hunza tour now and save 12%.", discount_percent=12, image=pic("gboffer4"),
                 valid_from=today, valid_to=today + timedelta(days=100)))

    # Bookings in every state, with reviews
    t1, t2 = u["traveler"], u["traveler2"]
    specs = [
        (t1, rooms[0], -20, 2, BookingStatus.completed, "paid", PaymentMethod.cash),
        (t2, rooms[6], -10, 3, BookingStatus.completed, "paid", PaymentMethod.jazzcash_manual),
        (t1, rooms[5], 14, 2, BookingStatus.confirmed, "proof_uploaded", PaymentMethod.easypaisa_manual),
        (t2, rooms[2], 30, 1, BookingStatus.pending, "unpaid", PaymentMethod.cash),
    ]
    done = []
    for n, (who, (h, r), offset, nights, st, pay, pm) in enumerate(specs):
        ci = today + timedelta(days=offset)
        b = Booking(code=f"DEMO{n + 1:04d}", type=BookingType.hotel, user_id=who.id, partner_id=h.owner_id,
                    hotel_id=h.id, room_id=r.id, check_in=ci, check_out=ci + timedelta(days=nights), guests=2,
                    amount=r.price_per_night * nights, commission=r.price_per_night * nights * 0.05,
                    payment_method=pm, payment_status=pay, status=st)
        db.add(b)
        db.flush()
        if st == BookingStatus.completed:
            done.append((b, h, who))
    rb = Booking(code="DEMO0005", type=BookingType.rental, user_id=t1.id, partner_id=u["driver"].id,
                 vehicle_id=vehicles["SKD-772"].id, start_date=today + timedelta(days=7),
                 end_date=today + timedelta(days=10), guests=4, amount=19000 * 3, status=BookingStatus.confirmed,
                 payment_method=PaymentMethod.cash)
    tb = Booking(code="DEMO0006", type=BookingType.tour, user_id=t2.id, partner_id=u["guide"].id, tour_id=tours[0].id,
                 start_date=today - timedelta(days=30), guests=2, amount=tours[0].price_per_person * 2,
                 status=BookingStatus.completed, payment_status="paid", payment_method=PaymentMethod.cash)
    db.add_all([rb, tb])
    db.flush()
    for k, (b, h, who) in enumerate(done):
        db.add(Review(booking_id=b.id, author_id=who.id, target_type="hotel", target_id=h.id, rating=5 - k % 2,
                      comment=REVIEWS[k], reply="Thank you for staying with us!" if k == 0 else None))
        h.rating_avg, h.rating_count = 5 - k % 2, 1
    db.add(Review(booking_id=tb.id, author_id=t2.id, target_type="tour", target_id=tours[0].id, rating=5,
                  comment=REVIEWS[4]))
    tours[0].rating_avg, tours[0].rating_count = 5, 1

    # Community content
    places = list(db.scalars(select(Place).where(Place.is_deleted.is_(False)).limit(6)))
    for i, p in enumerate(places):
        if not p.photos:
            p.photos = [pic(f"gbplace{i}a"), pic(f"gbplace{i}b")]
        db.add(PlacePost(place_id=p.id, user_id=(t1 if i % 2 else t2).id, kind="tip", body=POSTS[i % len(POSTS)],
                         approval=Status.approved))
    db.add(Place(name="Borith Lake (traveler added)", category="lake", lat=36.4370, lng=74.8650,
                 description="Small quiet lake above Gulmit, good for birdwatching.", photos=[pic("gbborith")],
                 approval=Status.pending, submitted_by_id=t1.id, entry_fee=0, opening_hours="Open all day",
                 address="Near Gulmit, Upper Hunza"))
    db.add(LostFound(user_id=t2.id, kind="lost", title="Black backpack with camera", place_name="Attabad Lake jetty",
                     description="Lost near the boat jetty on the last trip.", contact=t2.phone))
    db.add(Notification(user_id=None, title="Welcome to Skardu Travel",
                        body="Explore hotels, rides and tours across Gilgit-Baltistan. Use WELCOME10 for 10% off."))
    db.commit()


# ------------------------------------------------ recent activity (admin dashboard chart and approvals)
GUESTS = [("guest1", "Hina Javed", "+923001110011"), ("guest2", "Faraz Qureshi", "+923001110012"),
          ("guest3", "Sara Malik", "+923001110013"), ("guest4", "Usman Ali", "+923001110014")]

PENDING_LISTINGS = {  # shown in the admin app's "Pending approvals" until an admin decides
    "hotel": ("host", "Hotel Serene (Gilgit)", "hotel", "Gilgit City", 35.9180, 74.3140, "gilgit",
              ["heater", "hot_water", "wifi", "parking"], [("Standard Double", 2, 6, 9000, 12000)]),
    "tour": ("Jeep Safari Tour (Deosai, 4 days)", "safari", 4, 42000, 8, 35.03, 75.44,
             "Four days across Deosai: Sheosar Lake, Bara Pani camp and wildlife spotting at sunrise."),
    "tour2": ("Baltit Fort Visit (group of 12)", "experience", 1, 4500, 12, 36.3262, 74.6696,
              "Guided morning visit of Baltit Fort and old Karimabad, with apricot tea in the bazaar."),
    "vehicle": ("driver", "4x4", "Toyota Hilux Revo (new)", "GLT-4455", 5, 16000, "Gilgit", False, ["4wd", "ac"]),
}


def _bookings_for(day: date) -> int:
    """A steady, made-up but realistic number of demo bookings for a day (2-9, busier at weekends)."""
    return 2 + (day.toordinal() * 7 + 3) % 6 + (2 if day.weekday() >= 4 else 0)


def seed_demo_activity(db: Session, days: int = 14):
    """Keeps the admin dashboard looking alive with demo data:

    - bookings by four demo guests on each of the last `days` days (codes DA<yymmdd><n>, made once per day,
      so the chart stays full however long the server runs);
    - a pending hotel, two pending tours and a pending vehicle for the approvals list (made once).

    Needs the demo hosts from `seed_demo`. Safe to run on every start-up."""
    host = db.scalar(select(User).where(User.email == f"host{D}"))
    if not host:
        return
    pw = None
    guests = []
    for key, name, phone in GUESTS:
        u = db.scalar(select(User).where(User.email == f"{key}{D}"))
        if not u:
            pw = pw or hash_password(DEMO_PASSWORD)
            u = User(full_name=name, email=f"{key}{D}", phone=phone, role=Role.user, password_hash=pw,
                     referral_code=referral_code(db), nationality="Pakistani")
            db.add(u)
            db.flush()
        guests.append(u)

    rooms = list(db.execute(select(Room, Hotel).join(Hotel, Room.hotel_id == Hotel.id)
                            .where(Hotel.approval == Status.approved, Hotel.owner_id.isnot(None), Room.quantity >= 4)
                            .order_by(Room.id).limit(12)).all())
    tours = list(db.scalars(select(TourPackage).where(TourPackage.approval == Status.approved).order_by(TourPackage.id)))
    if rooms:
        today = date.today()
        existing = set(db.scalars(select(Booking.code).where(Booking.code.like("DA%"))))
        for back in range(days):
            day = today - timedelta(days=back)
            for n in range(_bookings_for(day)):
                code = f"DA{day:%y%m%d}{n}"
                if code in existing:
                    continue
                k = day.toordinal() + n
                who = guests[k % len(guests)]
                created = datetime.combine(day, time(8 + (k * 5) % 12, (k * 17) % 60))
                if tours and n % 4 == 3:
                    t = tours[k % len(tours)]
                    b = Booking(code=code, type=BookingType.tour, user_id=who.id, partner_id=t.guide_id, tour_id=t.id,
                                start_date=day + timedelta(days=10 + k % 20), guests=2,
                                amount=t.price_per_person * 2, commission=t.price_per_person * 2 * 0.05)
                else:
                    r, h = rooms[k % len(rooms)]
                    nights = 1 + k % 3
                    ci = day + timedelta(days=5 + k % 25)
                    b = Booking(code=code, type=BookingType.hotel, user_id=who.id, partner_id=h.owner_id,
                                hotel_id=h.id, room_id=r.id, check_in=ci, check_out=ci + timedelta(days=nights),
                                guests=min(2, r.capacity), amount=r.price_per_night * nights,
                                commission=r.price_per_night * nights * 0.05)
                b.payment_method = PaymentMethod.cash if k % 3 else PaymentMethod.easypaisa_manual
                paid = back > 2 or n % 2 == 0
                b.status = BookingStatus.confirmed if paid else BookingStatus.pending
                b.payment_status = "paid" if paid else "unpaid"
                b.created_at = created
                db.add(b)

    # pending listings (only once; an admin's approve / reject sticks)
    users = {u.email: u for u in db.scalars(select(User).where(User.email.like(f"%{D}")))}
    owner, name, typ, city, lat, lng, reg, amen, rms = PENDING_LISTINGS["hotel"]
    if not db.scalar(select(Hotel).where(Hotel.name == name)):
        region = db.scalar(select(Region).where(Region.slug == reg))
        h = Hotel(owner_id=users[f"{owner}{D}"].id, name=name, type=typ, city=city, address=city, lat=lat, lng=lng,
                  region_id=region.id if region else None, amenities=amen, approval=Status.pending,
                  photos=[pic("gbserena1"), pic("gbserena2")], phone=users[f"{owner}{D}"].phone,
                  description=f"{name}: new listing waiting for approval. Quiet rooms near the river.",
                  check_in_time="14:00", check_out_time="12:00", free_cancellation_hours=24)
        db.add(h)
        db.flush()
        for rn, cap, qty, price, peak in rms:
            db.add(Room(hotel_id=h.id, name=rn, capacity=cap, quantity=qty, price_per_night=price,
                        peak_price_per_night=peak, photos=[pic("gbserenaroom")]))
    guide = users.get(f"guide{D}")
    for key in ("tour", "tour2"):
        title, kind, tdays, price, group, lat, lng, desc = PENDING_LISTINGS[key]
        if guide and not db.scalar(select(TourPackage).where(TourPackage.title == title)):
            db.add(TourPackage(guide_id=guide.id, title=title, kind=kind, days=tdays, price_per_person=price,
                               max_group=group, languages=["English", "Urdu"], photos=[pic(f"gb{key}pending")],
                               lat=lat, lng=lng, description=desc, approval=Status.pending))
    owner, typ, model, plate, seats, rent, city, self_drive, feats = PENDING_LISTINGS["vehicle"]
    if f"{owner}{D}" in users and not db.scalar(select(Vehicle).where(Vehicle.plate_number == plate)):
        db.add(Vehicle(driver_id=users[f"{owner}{D}"].id, type=typ, make_model=model, plate_number=plate, seats=seats,
                       rent_per_day=rent, city=city, self_drive=self_drive, with_driver=not self_drive,
                       fuel_included=True, features=feats, approval=Status.pending, photos=[pic("gbhiluxpending")],
                       description=f"{model}, newly listed and waiting for approval."))
    db.commit()
    seed_demo_chat(db)


CHAT = [  # who, minutes after the first message, text
    ("traveler", 0, "Salaam! We land in Skardu at 11:30. Can someone pick us up from the airport?"),
    ("support", 6, "Wa alaikum salaam Ayesha! Yes, the hotel offers an airport pickup for Rs 2,500. "
                   "I have asked the host to arrange it for your arrival."),
    ("host2", 15, "Pickup is confirmed. Our driver Abbas will wait outside arrivals with a Skardu Travel sign."),
    ("traveler", 21, "Shukriya! Is the Deosai road open in our dates?"),
    ("support", 30, "Deosai normally opens in June, so it will be closed then. We suggest Shangrila and "
                    "Upper Kachura instead; both are open all year."),
]


def seed_demo_chat(db: Session):
    """A booking conversation between traveler@demo, support@demo and the host, so chat is never empty."""
    b = db.scalar(select(Booking).where(Booking.code == "DEMO0003"))
    if not b or db.scalar(select(Message).where(Message.booking_id == b.id)):
        return
    users = {u.email.split("@")[0]: u for u in db.scalars(select(User).where(User.email.like(f"%{D}")))}
    if not all(k in users for k in ("traveler", "support")):
        return
    start = utcnow() - timedelta(hours=3)
    for i, (who, minutes, text) in enumerate(CHAT):
        sender = users.get(who) or db.get(User, b.partner_id)
        receiver = b.partner_id if sender.id == b.user_id else b.user_id
        db.add(Message(booking_id=b.id, sender_id=sender.id, receiver_id=receiver, body=text,
                       client_ref=f"demo-chat-{b.id}-{i}", is_read=i < len(CHAT) - 1,
                       created_at=start + timedelta(minutes=minutes)))
    db.commit()


DEMO_ADMIN_EMAIL = f"admin{D}"
DEMO_ADMIN_PASSWORD = "admin1234"


def ensure_demo_admin(db: Session, enabled: bool):
    """The admin app's "Demo accounts" button signs in with admin@demo.skardutravel.pk / admin1234.
    Creates (or turns back into an admin) that account while DEMO_ADMIN is on; blocks it when it is off."""
    u = db.scalar(select(User).where(User.email == DEMO_ADMIN_EMAIL))
    if not enabled:
        if u and u.role == Role.admin:
            u.is_active = False
            db.commit()
        return
    if not u:
        u = User(full_name="Demo Admin", email=DEMO_ADMIN_EMAIL, role=Role.admin,
                 password_hash=hash_password(DEMO_ADMIN_PASSWORD), referral_code=referral_code(db))
        db.add(u)
    else:
        u.role = Role.admin
        u.is_active = True
        if not verify_password(DEMO_ADMIN_PASSWORD, u.password_hash or ""):
            u.password_hash = hash_password(DEMO_ADMIN_PASSWORD)
    db.commit()
