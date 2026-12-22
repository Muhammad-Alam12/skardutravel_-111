# Skardu Travel – Flutter app

Android (and iOS) client for the Skardu Travel backend (`../backend`, FastAPI).
Hotels, rides, tours & treks, offline maps, road status, safety tools, trip planner and a partner area
for hosts, drivers and guides. English and Urdu UI.

## Architecture

**GetX + Clean Architecture, feature-first.** Each feature has three layers that only depend inwards:

```
presentation  ->  domain  <-  data
(GetX pages,      (entities,     (remote/local data sources,
 controllers,      repository     JSON models, repository
 bindings)         interfaces,    implementations)
                   use cases)
```

- Repositories return `Result<T>` (`Ok` / `Err(Failure)`, see `lib/core/utils/result.dart`); data sources throw
  `ServerException` / `NetworkException`, and `guard()` converts them into failures.
- Every use case is one class with `call(params)` (`lib/core/usecase/usecase.dart`).
- Repositories are app-wide singletons registered in `lib/app/bindings/initial_binding.dart`;
  controllers are created per page by the feature bindings wired in `lib/app/routes/app_pages.dart`.
- Offline-first where it matters: hotels/places/treks/tours/roads fall back to the `/api/sync` copy,
  bookings and chat messages are queued with a `client_ref` (`lib/core/offline/offline_queue.dart`) and replayed
  when the connection returns (the backend de-duplicates by `client_ref`), emergency numbers, guides,
  phrasebook, packing lists and planner trips are cached.

### Folder layout

```
lib/
  main.dart                       app entry: storage + tile cache init, GetMaterialApp
  app/
    bindings/initial_binding.dart core services + all repositories
    routes/app_routes.dart        route names
    routes/app_pages.dart         GetPage list (page + binding for every route)
    theme/app_theme.dart          Material 3 light/dark
    translations/                 GetX Translations: en_US + ur_PK
  core/
    network/   api_client.dart (Dio + JWT), network_info.dart, realtime_service.dart (websocket)
    offline/   offline_queue.dart
    storage/   local_storage.dart (GetStorage wrapper)
    map/       tile_cache.dart (on-disk OSM tile cache for flutter_map)
    utils/     result, json readers, formatters, validators, location, client_ref ids
    widgets/   state views, snack, network image, badge chips, offline banner, simple markdown
  features/
    auth/       splash, login, register, session
    home/       bottom-nav shell + home tab (search bar, road banner, tools grid, featured hotels, nearby places)
    search/     global search (/search, /search/trending, recent searches, offline search over /sync data)
    hotels/     list with filters, detail with rooms/availability
    bookings/   booking form (promo, payment method), trips tab, booking detail with QR and "Report a problem"
    rides/      fixed routes, ride requests & fare offers, driver mode (online toggle, vehicles, routes)
    tours/      guided tours, altitude warning
    places/     place detail (photos, best months, weather, traveler posts, directions), treks list/detail
    map/        OSM map, categories, routing + fuel stops, offline regions
    roads/      road/pass status + reports
    feedback/   reviews, favorites
    messaging/  booking chat (REST + websocket + offline queue), notifications
    profile/    profile tab, edit profile, language & dark mode, referral share, favorites, partner info
    partner/    host hotels/rooms, room availability calendar, reviews & replies, incoming bookings,
                QR check-in (+ SMS fallback), earnings, guide tours
    planner/    trip planner: days, members, expenses, split
    extras/     weather, emergency + SOS, live trip share, guides, budget, packing, fuel stops, events,
                phrasebook, lost & found
    my_places/  "Add a place" (photos, map pin, entry fee, hours) and "My places" with review status
    offers/     live deals (Offers page, home strip, badges), partner/admin "My offers" with target picker
    rentals/    "Rent a car" list with filters, detail with date range + total, shared vehicle form
    admin/      admin & support panel: dashboard, analytics charts (fl_chart), approvals, manage listings, users,
                promo codes, broadcast, events & guides, safety & money (SOS alerts, disputes, payouts, all bookings)
test/            unit + widget tests (no network); test/e2e/ = live API suite (skipped unless E2E_BASE_URL is set)
```

## Features

### New in v1.2 (Ask Skardu, flight delays, offline pack)

- **Ask Skardu**: a chat assistant (home button) that plans trips, checks roads and flights, answers permit,
  cash, SIM and season questions, lists hotels and treks, and links straight to the right screen
  (`POST /api/assistant`, rule-based on our own data, no paid AI).
- **Flight-delay predictor**: chance of weather delays for the morning flights at Skardu, Gilgit and Islamabad
  from cloud, visibility, gusts and weather (`GET /api/flights/conditions`, Open-Meteo). Home card + full page.
- **Permit checker** (`GET /api/permits/check?q=`): restricted (K2, Concordia, Gondogoro), border areas, or open.
- **Phone notifications**: booking updates, driver offers, chat messages and broadcasts arriving on the websocket,
  plus road / pass status changes checked every 30 minutes (flutter_local_notifications, no Firebase needed).
- **Offline pack**: one tap saves places, hotels, roads, emergency numbers, guides, phrasebook, destinations,
  exchange rates, flight conditions, your trips and your bookings with QR codes.
- My bookings now open offline (cached on the phone).
- **Smaller APKs**: one APK per phone type (`--split-per-abi`).
- **Play Store ready**: release signing from GitHub secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`); without them CI signs with the debug key. Privacy policy at `/privacy`.

### New in v1.1 (Explore & Smart Planner)

- **First-launch welcome**: three full-screen slides (discover, plan, stay safe) shown once before login.
- **Redesigned home**: gradient header with greeting and search, a "Smart trip planner" banner and an
  **Explore destinations** strip (Skardu, Deosai, Fairy Meadows, Gilgit, Hunza, Ghizer) with photos and an
  "In season" chip for the current month.
- **Destination pages**: big photo, best months, altitude, ideal days, hotels and sights open now, highlights,
  how to get there, and "Plan a trip here".
- **Smart trip planner** (`/api/itinerary/suggest`): pick regions, interests, days, people, month or start date,
  pace and stay level; get a day-by-day plan in road order with drive times, a stay each night, a weather buffer
  day, season / road / altitude warnings and a budget estimate. "Save to my trips" turns it into a normal planner
  trip (members, expenses and split keep working).
- **Currency converter**: PKR against USD, EUR, GBP, CNY, AED, SAR and more, rates cached for offline use.
- **2026 travel guides**: foreigner registration and permits, cash and ATMs, SIM cards, best time to visit,
  getting to Skardu.
- New theme: glacier blue with an apricot accent, softer cards, smoother page transitions.
- `--dart-define=SHOW_DEMO_LOGINS=false` hides the demo-account helper for a production build.


- Home: search, road-status banner, travel tools grid, featured hotels, nearby places.
- Search across hotels, places, treks, tours and ride routes; trending + recent searches; works offline on synced data.
- Hotels (filters: price, guests, amenity, free cancellation, sort), rooms with "only N left", booking with promo codes.
- Rides: fixed routes, request a ride and accept driver offers, live driver location.
- Tours & treks with altitude-sickness warnings, weather at the trailhead.
- Map with OpenStreetMap tiles, categories (food, handicrafts, fuel, hospitals…), routing and fuel stops.
- Safety: SOS (sends location; falls back to SMS to 1122 offline), emergency numbers and nearest help (cached),
  live trip sharing link, weather with snow alerts, road status.
- Trip planner with group members, shared expenses and the split, budget calculator, packing checklist (saved on device),
  events, phrasebook (Urdu/Balti/Burushaski), lost & found, travel guides.
- Chat per booking and notifications (websocket + offline queue).
- Add a place: any signed-in traveler can add a lake, viewpoint, waterfall, café… with photos (uploaded to
  `/api/uploads`), a map pin (tap or drag; "use my location"), address, entry fee and opening hours. It goes live after
  admin approval; "My places" (Profile) shows pending / approved / rejected and lets you edit (back to pending) or delete.
  Entry points: Home tools grid, the map's add-place button, Profile. Place detail shows address, entry fee and hours.
- Offers: Offers page and a Home strip of live deals, "-20%" badges on hotel cards, hotel/tour detail and rental cards.
  Partners manage their own offers (Partner area → My offers: pick one of their hotels / vehicles / tours);
  the admin can also post app-wide offers. Bookings get the best live offer automatically (or a promo code, whichever
  saves more).
- Rent a car: cars, jeeps, 4x4s and coasters by the day, with or without a driver; filters for dates, driver /
  self-drive, type, city, seats, max price and sort. Detail shows availability and the total for the chosen dates, and
  books through the normal booking flow (`type: rental`). Drivers set rent per day, self-drive, fuel, city and features
  on their vehicles and can edit or delete them.
- Hotel extra details: check-in/out times, policies, meal plans and extra services (with prices), WhatsApp, email and
  website. Guests tick extras on the booking form (priced per stay); the WhatsApp button opens `wa.me`.
- Admin panel (Profile → Admin panel, only for `admin` / `support`): dashboard numbers incl. pending items, analytics,
  approval queues (hotels, vehicles, tours, places, road reports, posts), manage every listing (search, create, edit,
  delete; add/edit rooms; fixed routes), users (role, verification, block, create, delete), promo codes, broadcast
  notifications, events and guides. The hotel, tour and vehicle forms are shared with the partner screens.
- Admin analytics: bookings per day (last 30 days, bar chart), revenue per month (line chart), bookings by type (pie)
  and top cities, from `GET /api/admin/analytics`.
- Admin "Safety & money" (drawer section + dashboard tiles):
  - SOS alerts: who, when, message, emergency contact, "Open map" (Google Maps link to the position), call,
    "Mark handled".
  - Disputes: problems travelers reported, with booking code and amount; resolve with a note, or refund (marks the
    payment refunded and cancels the booking). Both sides get a notification.
  - Payouts: what each partner is owed for completed bookings (gross, commission, net, payout account), total owed,
    "Mark paid" with an optional transfer reference (`POST /api/admin/payouts/{partner_id}/paid`; paid bookings drop
    out of the list).
  - All bookings with status filter chips.
- Report a problem: on a booking's detail the traveler describes what went wrong; it opens a dispute and the detail
  shows its status and support's answer (one open report per booking).
- Free hosting friendly: 60 s timeouts and a "Server is waking up, please wait…" banner while the sleeping server
  starts.
- Profile: edit, English/Urdu toggle (persisted), dark mode, referral code sharing, favorites, loyalty points, badges.
- Partner area by role:
  - Host: my hotels, add/edit hotel (photos, location), room types, availability calendar per room (month view with
    free / booked / blocked nights; tap days, then Block or Reopen), incoming bookings
    (confirm / reject / complete / mark paid), QR check-in scanner, earnings.
  - Hosts, guides and drivers: Reviews & replies (reviews on each hotel / tour / their rides, reply or edit the reply).
  - Driver: driver mode (online toggle, open requests, vehicles incl. rental fields with edit/delete, fixed routes),
    bookings, earnings.
  - All partners: My offers (deals on their own listings).
  - Guide: my tours, add/edit tour, bookings, QR check-in, earnings.

## Run it

Requirements: Flutter (stable, Dart 3.3+), Android SDK for device builds, the backend running (`../backend`).

### Two apps from one code base (flavors)

| flavor | entry point | app name / id | who signs in |
|---|---|---|---|
| `user` (default) | `lib/main.dart` | Skardu Travel, `com.skardutravel.skardu_travel` | travelers, hosts, drivers, guides |
| `admin` | `lib/main_admin.dart` | Skardu Admin, `…skardu_travel.admin` | `admin` and `support` accounts only |

Both flavors share every feature; the admin app opens on the admin dashboard with a drawer for every tool
(approvals, manage listings, users, promo codes, broadcast, analytics, events & guides, Safety & money).
The flavors are defined in `android/app/build.gradle.kts` (`productFlavors`) and installed side by side.

```bash
cd mobile_app
flutter create . --platforms android,ios --project-name skardu_travel --org com.skardutravel   # generates the platform folders (keeps our AndroidManifest.xml)
flutter pub get

# run
flutter run --flavor user  -t lib/main.dart                  # traveler / partner app (hosted API)
flutter run --flavor admin -t lib/main_admin.dart            # admin app
flutter run --flavor user  -t lib/main.dart --dart-define=API_BASE_URL=http://PC_IP:8000   # your own backend

# release APKs (what CI does)
flutter build apk --release --flavor user  -t lib/main.dart       --dart-define=API_BASE_URL=https://skardu-travel-api.onrender.com
flutter build apk --release --flavor admin -t lib/main_admin.dart --dart-define=API_BASE_URL=https://skardu-travel-api.onrender.com
# -> build/app/outputs/flutter-apk/app-user-release.apk and app-admin-release.apk
```

Plain `flutter run` / `flutter build apk` use the `user` flavor (`default-flavor: user` in `pubspec.yaml`).

- Live server: **https://skardu-travel-api.onrender.com** (the default `API_BASE_URL`; API docs at `/docs`).
  Free plan: the first request after a quiet spell can take ~50 s while the server wakes up; the app shows a banner
  meanwhile.
- Android emulator with a local backend: `--dart-define=API_BASE_URL=http://10.0.2.2:8000`.
- Real phone on the same Wi-Fi: use your PC's LAN IP (`ipconfig` / `ip addr`), and start the backend with `--host 0.0.0.0`.
- Cleartext HTTP is allowed in `AndroidManifest.xml` for local testing; use HTTPS in production.
- iOS: after `flutter create`, add `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription` and
  `NSPhotoLibraryUsageDescription` to `ios/Runner/Info.plist`.

### Demo accounts

When the backend runs with `SEED_DEMO=true` (the live server does), these logins exist. Password for all of them:
**`demo1234`**. The login screens have a "Demo accounts" helper that fills them in.

| email | role |
|---|---|
| `traveler@demo.skardutravel.pk` | traveler (also `traveler2@…`) |
| `host@demo.skardutravel.pk` | host (Hunza hotels) |
| `host2@demo.skardutravel.pk` | host (Skardu hotels) |
| `driver@demo.skardutravel.pk` | driver |
| `driver2@demo.skardutravel.pk` | driver (jeeps) |
| `guide@demo.skardutravel.pk` | guide |
| `support@demo.skardutravel.pk` | support staff (admin app: read, approvals, SOS, disputes) |

**Admin login:** the admin account is created from the server's `ADMIN_EMAIL` / `ADMIN_PASSWORD` environment
variables (on Render: the service's Environment settings), so sign in to the admin app with whatever those are set to.
For a local backend started as below that is `admin@demo.skardutravel.pk` / `admin1234`.

Optional build-time settings:

| define | default | use |
|---|---|---|
| `API_BASE_URL` | `https://skardu-travel-api.onrender.com` | backend address |
| `TILE_URL` | `https://tile.openstreetmap.org/{z}/{x}/{y}.png` | raster tile server |

Checks:

```bash
flutter analyze
flutter test                                    # unit + widget tests (the live API suite is skipped)

# live API suite against a local backend with demo data
cd ../backend && DATABASE_URL=sqlite:////tmp/qa.db UPLOAD_DIR=/tmp/qa_up SEED_DEMO=true \
  ADMIN_EMAIL=admin@demo.skardutravel.pk ADMIN_PASSWORD=admin1234 uvicorn app.main:app --port 8000 &
cd ../mobile_app && E2E_BASE_URL=http://127.0.0.1:8000 flutter test test/e2e
```

## Offline maps

- The map uses `flutter_map` with OpenStreetMap raster tiles. Every tile you look at is saved on disk
  (`lib/core/map/tile_cache.dart`), so areas you have browsed keep working without signal.
- **OSM tile usage policy:** `tile.openstreetmap.org` is a donated, shared service. Normal browsing with a proper
  User-Agent (set via `userAgentPackageName`) is fine, but **bulk downloading / prefetching areas is not allowed**.
  The "Offline maps → download region" screen prefetches tiles, so before publishing the app point
  `--dart-define=TILE_URL=...` at a tile server you run or pay for (e.g. a self-hosted tile server, or a commercial
  provider whose terms allow offline caching), or disable region prefetching. Always keep the
  "© OpenStreetMap contributors" attribution visible.
- **PMTiles packs (recommended for real offline use):** the backend's regions carry `pack_url`, `pack_size_mb` and
  `pack_version`, pointing at free vector packs built with Planetiler from the Geofabrik Pakistan extract
  (see `../backend/scripts/build_map_pack.md`). Rendering them needs a vector-tile layer
  (e.g. `vector_map_tiles` + `vector_map_tiles_pmtiles`), which is not wired in yet; the packs are the path to
  policy-friendly, compact offline maps for whole valleys.
- Region download also calls `/api/sync` so hotels, places, treks, tours and roads are searchable offline.

## How CI builds the APK

`.github/workflows/build-apk.yml` (runs on pushes to `mobile_app/**` or manually with an `api_base_url` input):

1. `flutter create . --platforms android --project-name skardu_travel --org com.skardutravel` – generates the
   Gradle project around the committed `lib/`, `test/` and `android/app/src/main/AndroidManifest.xml`
   (existing files are not overwritten; `test/widget_test.dart` exists so the default counter test is not added).
2. `flutter pub get`
3. `flutter analyze --no-fatal-infos --no-fatal-warnings` (must have zero errors)
4. `flutter test`
5. `flutter build apk --release --flavor user -t lib/main.dart` and `--flavor admin -t lib/main_admin.dart`
   (with `--dart-define=API_BASE_URL=<input>`, default the live server) and uploads `skardu-travel-user.apk` and
   `skardu-travel-admin.apk` as the `skardu-travel-apks` artifact.

The release APK is signed with the debug key that `flutter create` sets up; configure a real keystore before
publishing to Play Store.
