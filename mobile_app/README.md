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
    bookings/   booking form (promo, payment method), trips tab, booking detail with QR
    rides/      fixed routes, ride requests & fare offers, driver mode (online toggle, vehicles, routes)
    tours/      guided tours, altitude warning
    places/     place detail (photos, best months, weather, traveler posts, directions), treks list/detail
    map/        OSM map, categories, routing + fuel stops, offline regions
    roads/      road/pass status + reports
    feedback/   reviews, favorites
    messaging/  booking chat (REST + websocket + offline queue), notifications
    profile/    profile tab, edit profile, language & dark mode, referral share, favorites, partner info
    partner/    host hotels/rooms/blocked dates, incoming bookings, QR check-in (+ SMS fallback), earnings, guide tours
    planner/    trip planner: days, members, expenses, split
    extras/     weather, emergency + SOS, live trip share, guides, budget, packing, fuel stops, events,
                phrasebook, lost & found
    my_places/  "Add a place" (photos, map pin, entry fee, hours) and "My places" with review status
    offers/     live deals (Offers page, home strip, badges), partner/admin "My offers" with target picker
    rentals/    "Rent a car" list with filters, detail with date range + total, shared vehicle form
    admin/      admin & support panel: dashboard, analytics, approvals, manage listings, users, promo codes,
                broadcast, events & guides
test/            unit + widget tests (no network)
```

## Features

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
- Free hosting friendly: 60 s timeouts and a "Server is waking up, please wait…" banner while the sleeping server
  starts.
- Profile: edit, English/Urdu toggle (persisted), dark mode, referral code sharing, favorites, loyalty points, badges.
- Partner area by role:
  - Host: my hotels, add/edit hotel (photos, location), room types, block dates, incoming bookings
    (confirm / reject / complete / mark paid), QR check-in scanner, earnings.
  - Driver: driver mode (online toggle, open requests, vehicles incl. rental fields with edit/delete, fixed routes),
    bookings, earnings.
  - All partners: My offers (deals on their own listings).
  - Guide: my tours, add/edit tour, bookings, QR check-in, earnings.

## Run it

Requirements: Flutter (stable, Dart 3.3+), Android SDK for device builds, the backend running (`../backend`).

```bash
cd mobile_app
flutter create . --platforms android,ios --project-name skardu_travel --org com.skardutravel   # generates the platform folders (keeps our AndroidManifest.xml)
flutter pub get
flutter run                                               # uses the hosted API
flutter run --dart-define=API_BASE_URL=http://PC_IP:8000  # or your own backend
```

- By default the app talks to `https://skardu-travel-api.onrender.com` (free plan: the first request after a quiet
  spell can take ~50 s while the server wakes up; the app shows a banner meanwhile).
- Android emulator with a local backend: `--dart-define=API_BASE_URL=http://10.0.2.2:8000`.
- Real phone on the same Wi-Fi: use your PC's LAN IP (`ipconfig` / `ip addr`), and start the backend with `--host 0.0.0.0`.
- Cleartext HTTP is allowed in `AndroidManifest.xml` for local testing; use HTTPS in production.
- iOS: after `flutter create`, add `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription` and
  `NSPhotoLibraryUsageDescription` to `ios/Runner/Info.plist`.

Optional build-time settings:

| define | default | use |
|---|---|---|
| `API_BASE_URL` | `https://skardu-travel-api.onrender.com` | backend address |
| `TILE_URL` | `https://tile.openstreetmap.org/{z}/{x}/{y}.png` | raster tile server |

Checks:

```bash
flutter analyze
flutter test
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
5. `flutter build apk --release --dart-define=API_BASE_URL=<input>` and uploads `app-release.apk` as an artifact.

The release APK is signed with the debug key that `flutter create` sets up; configure a real keystore before
publishing to Play Store.
