# Skardu Travel API (Python backend)

Backend for the Gilgit-Baltistan travel app: hotels, car/jeep rides, guides and tours, offline maps,
road status, safety tools and an admin panel. **Everything is free and open source**: no paid APIs.

| Part | Free tool |
|---|---|
| API | FastAPI + Uvicorn |
| Database | SQLite (zero setup) or PostgreSQL/PostGIS (docker-compose) |
| Auth | JWT + bcrypt (phone or email login, roles) |
| Files | Saved on your server, served at `/uploads` |
| Maps & POIs | OpenStreetMap (Overpass import, Planetiler PMTiles packs) |
| Routing | OSRM (public demo or self-hosted) |
| Geocoding | Local places + Nominatim |
| Weather | Open-Meteo (no API key) |
| Realtime | FastAPI WebSockets (chat, driver location, notifications) |
| Payments | Cash on arrival, or JazzCash/Easypaisa/bank transfer with receipt upload (no gateway fees) |

## Run it

```bash
cd backend
python -m venv .venv && source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env        # change SECRET_KEY and ADMIN_PASSWORD
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Open **http://localhost:8000/docs**: interactive Swagger UI for every endpoint (also works as a quick admin panel).
Log in with the admin email/password from `.env` using the **Authorize** button.

The first start creates the database and seeds GB regions, 30 places, road/pass status, 5 treks, guides and events.
Import thousands of real POIs (fuel, ATMs, hospitals, hotels, viewpoints…) from OpenStreetMap:

```bash
python -m scripts.import_osm              # all regions (takes a few minutes)
python -m scripts.import_osm hunza-nagar  # one region
```

Offline map packs: see `scripts/build_map_pack.md`.

### Phone on the same Wi-Fi
Run with `--host 0.0.0.0`, then build the app with `--dart-define=API_BASE_URL=http://YOUR_PC_IP:8000`.
Android emulator uses `http://10.0.2.2:8000`.

### Free hosting ideas
Any VPS you own, Oracle Cloud Always Free VM, or a home PC with Cloudflare Tunnel (free).

## Tests

```bash
pytest -q
```
11 end-to-end tests cover auth and referrals, hotel booking (availability, promo, idempotent offline retry,
QR check-in, reviews, chat), fixed-fare and inDrive-style rides, tours, search and offline sync, routing,
weather and fuel stops (mocked), trip planner with group cost split, budget, packing, emergency, SOS,
live share page, guides, events, posts moderation, lost and found, uploads, admin panel and websockets.

## Roles
`user` (traveler) · `host` · `driver` · `guide` · `support` · `admin`.
Partners (host/driver/guide) start as `pending`; admin approves them and each listing.

## API map (all under `/api`)

- **auth**: `POST /auth/register` (optional `referral_code`), `POST /auth/login`, `POST /auth/token`, `GET|PATCH /auth/me`
- **uploads**: `POST /uploads` (multipart `file`)
- **maps & content**: `GET /regions`, `GET /places` (q, category, region_id, lat/lng/radius_km), `GET /places/categories`, `GET /places/{id}`, `GET /places/{id}/season`, `GET /roads`, `POST /roads/report`, `GET /treks`, `GET /treks/{id}`
- **hotels**: `GET /hotels` (dates, guests, price, amenity, free_cancellation, sort), `GET /hotels/{id}`, host: `GET /hotels/mine`, `POST /hotels`, `PATCH|DELETE /hotels/{id}`, `POST /hotels/{id}/rooms`, `PATCH|DELETE /rooms/{id}`, `POST /rooms/{id}/block`, `GET /rooms/{id}/calendar`
- **rides**: `GET /rides/routes?from&to`, `POST /rides/requests`, `GET /rides/requests/mine`, `GET /rides/requests/{id}/offers`, `POST /rides/offers/{id}/accept`, `POST /rides/requests/{id}/cancel`; driver: `GET /rides/requests/open`, `POST /rides/requests/{id}/offers`, `GET|POST /driver/vehicles`, `GET|POST /driver/routes`, `DELETE /driver/routes/{id}`, `POST /driver/state`, `GET /driver/nearby`
- **tours**: `GET /tours`, `GET /tours/{id}`, guide: `GET /tours/mine`, `POST /tours`, `PATCH|DELETE /tours/{id}`
- **bookings**: `POST /bookings` (hotel/ride/tour, promo, `client_ref` for offline retry), `GET /bookings/mine`, `GET /bookings/partner`, `GET /bookings/{id}`, `POST /bookings/{id}/cancel|confirm|reject|complete|payment-proof|mark-paid`, `POST /bookings/check-in` (QR code), `GET /promo/{code}`, `POST /disputes`, `GET /partner/earnings`
- **social**: `POST /reviews`, `GET /reviews`, `POST /reviews/{id}/reply`, `GET|POST /favorites`, `DELETE /favorites/{type}/{id}`, `GET|POST /chat/{booking_id}`, `GET /notifications`, `POST /notifications/{id}/read`, `POST /notifications/read-all`, `POST /sos`
- **search & offline**: `GET /search`, `GET /search/trending`, `GET /sync?since=`, `GET /route`, `GET /route/fuel`, `GET /geocode`
- **travel tools**: `GET /weather`, `GET /emergency`, `POST /share`, `POST /share/{token}/location`, `GET /share/{token}` (+ public page `/s/{token}`), `GET /guides`, `GET /guides/{slug}`, `GET|POST /trips`, `GET|PATCH|DELETE /trips/{id}`, `POST /trips/{id}/items|members|expenses`, `GET /trips/{id}/split`, `POST /budget`, `GET /packing`, `GET|POST /places/{id}/posts`, `GET /events`, `GET /phrasebook`, `GET /referral`, `GET|POST /lost-found`, `POST /lost-found/{id}/resolve`
- **explore & smart planner**: `GET /destinations?month=`, `GET /itinerary/suggest?days&regions&month&interests&pace&people&hotel_level`, `POST /itinerary/save` (auth; creates a planner trip), `GET /currency?base=USD` (open.er-api.com, cached 6 h)
- **assistant & flights**: `POST /assistant` ({message}), `GET /flights/conditions`, `GET /permits/check?q=`, public `GET /privacy`
- **admin**: `GET /admin/dashboard`, `GET /admin/analytics`, `GET|PATCH /admin/users`, `PUT /admin/users/{id}/badges`, `GET /admin/pending/{hotels|vehicles|tours|roads|posts}`, `POST /admin/approve/{kind}/{id}`, `PUT /admin/hotels/{id}/feature`, `PUT /admin/{hotels|tours}/{id}/badges`, `GET /admin/bookings`, `GET /admin/disputes`, `POST /admin/disputes/{id}/resolve`, `GET /admin/sos`, `POST /admin/sos/{id}/handled`, CRUD `/admin/places|regions|treks|roads|guides|events`, `GET|POST /admin/promo`, `POST /admin/notify`, `GET|PUT /admin/settings`, `GET /admin/reports/bookings.csv`, `GET /admin/reports/payouts`
- **websocket**: `ws://HOST/ws?token=JWT` pushes `message`, `notification`, `driver_location`; send `{"type":"location","lat":..,"lng":..,"booking_id":..}`

## Project layout
```
backend/
  app/
    main.py        app, websocket, startup
    config.py      settings from .env
    database.py    SQLAlchemy engine/session
    models.py      all tables
    schemas.py     request bodies (Pydantic)
    security.py    JWT, bcrypt, role guards
    services.py    commission, ratings, loyalty
    realtime.py    websocket hub
    seed.py        starter GB data
    routers/       auth, uploads, content, hotels, rides, tours, bookings, social, discover, extras, admin
  scripts/         import_osm.py, build_map_pack.md
  tests/           pytest suite
```
