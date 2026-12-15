# School Driver

The driver app for School Bus Live Tracking. The driver's phone is the bus GPS:
while a trip runs, it sends the bus position to the school's Laravel API every
10 seconds, also with the screen locked.

Features: today's duties (several runs a day, one trip at a time) · start /
continue trip · background GPS with offline queue · students grouped by stop
with **Check in / Check out / Absent** and per-stop bulk actions · "at school"
bulk check-out (pickup) / check-in (drop) · "Not riding today" guardian notes ·
end trip with unmarked-students check · phone-clock warning · English + Arabic
(RTL) · light/dark theme. SOS is built but hidden in Phase 1 (see below).

## Run

```bash
flutter pub get
flutter run                                   # live server: https://development2.radarschool.com
flutter run --dart-define=BASE_URL=http://demoschool.<lan-ip>.nip.io:8000   # local Laravel
flutter test                                  # unit + widget tests
```

The server can also be changed **inside the app**: tap the server chip
under the Sign in button. The status dot shows whether the server can be
reached, and the choice is saved on the device.

### Google Maps key (not committed)

| Where | File (gitignored) |
|---|---|
| Android SDK | `android/local.properties` → `MAPS_API_KEY=...` |
| iOS SDK | `ios/Flutter/Secrets.xcconfig` → `GOOGLE_MAPS_API_KEY = ...` |
| Routes API (road polyline) | `lib/core/config/secrets.dart` (copy `secrets.example.dart`) |

In Google Cloud Console, enable **Maps SDK for Android**, **Maps SDK for
iOS** and **Routes API**. Then restrict the key to your app's package name
and bundle ID.

The trip map draws the route along real roads using the Routes API (with
the Directions API as a fallback). Each route is cached on the device, so
it costs one request per route, not one per trip. If routing is unavailable,
the map shows a dashed straight-line route.

### Smoke test against a real backend (read-only)

```bash
flutter test integration_test/backend_smoke_test.dart -d <device> \
  --dart-define=TEST_LOGIN=driver@mail.com --dart-define=TEST_PASSWORD=secret
```

### Map preview (no backend, simulated bus)

```bash
flutter run -t tool/map_preview_main.dart
```

## Architecture (MVVM)

```
View (widgets) ──watch──▶ ViewModel (ChangeNotifier) ──▶ Repository (interface) ──▶ ApiClient (Dio)
                                   │
                                   └──▶ Services (TripTrackingService, SessionManager, PermissionService)
```

* **View**: only renders state and forwards user intent. No business logic.
* **ViewModel**: one per screen, holds UI state, extends `BaseViewModel`.
  Dependencies arrive by constructor injection, so ViewModels are unit-tested
  with fakes.
* **Repository**: an interface plus an implementation per backend area. Each
  returns a sealed `Result<T>` (`Success` / `Failure(AppException)`).
* **ApiClient**: adds the headers, unwraps `{status, message, data}`, turns
  `status: false` at HTTP 200 into `BusinessException`, and maps 401, 403, 422,
  5xx and network failures.
* **Composition root**: `lib/app/dependencies.dart` builds everything once and
  exposes it through Provider.

```
lib/
├── app/                 app widget + dependency wiring
├── core/
│   ├── base/            BaseViewModel
│   ├── config/          AppConfig (BASE_URL, media URL resolving)
│   ├── constants/       API endpoints, business constants (10 s, 500 points…)
│   ├── l10n/            context.l10n, error → text, enum labels
│   ├── network/         ApiClient, AppException hierarchy, Result
│   ├── router/          go_router + auth redirect
│   ├── services/        TripTrackingService, LocationQueue, LocationSource,
│   │                    PermissionService, SessionManager, LocaleController
│   ├── storage/         TokenStorage (secure), AppPreferences
│   ├── theme/           colors, spacing, Material 3 theme
│   ├── utils/           JSON parsing, ISO-8601-with-offset dates
│   └── widgets/         shared UI (empty/error/skeleton states, avatar, toasts…)
├── data/
│   ├── models/          DutySchedule, TripSession, RouteStudent, LocationPoint…
│   └── repositories/    auth, schedule, trip, student, sos (Phase 2)
├── features/            one folder per screen: *_view.dart + *_view_model.dart
│   ├── splash/          restores session, resumes a running trip
│   ├── auth/            login
│   ├── schedules/       today's duties
│   ├── trip/            running trip, map, stops, marking, end trip
│   ├── sos/             SOS sheet with hold-to-send (hidden in Phase 1)
│   └── settings/        language, permissions, logout
└── l10n/                app_en.arb, app_ar.arb (+ generated)
```

## How the backend guide is implemented

Section numbers refer to *Driver App: Transport & Live Tracking API*.

| Guide | Where |
|---|---|
| §2 envelope, `status:false` on HTTP 200 **or 4xx** | `ApiClient.parseResponse` → `BusinessException` (server `message` shown as sent). The live server answers refusals with HTTP 400 (e.g. `Invalid Credentials`) and validation with 400 + field errors in `data`; both are mapped (`ValidationException` for field errors). |
| §2 401 → login · 403 → "Access denied", log out | `ApiClient` → `SessionManager.onUnauthorized` / `onForbidden` → login banner via `SignOutReason` |
| §2 times as ISO 8601 with offset | `DateTimeUtils.toIsoWithOffset` |
| §3 login (`keep_logged_in`), `POST /api/logout` | `AuthRepository.login` / `logout` (logout is best effort; local session always cleared) |
| §4 on app start, resume a running trip | `SplashViewModel` → `GET /driver/trip/active` → trip screen → GPS restarts |
| §5.1 several schedules a day | `TodaySchedulesViewModel.sortedByStartTime`; Start disabled on other cards with "End the running trip first" |
| §5.3 "End the running trip first" | the list reloads and the app opens the trip that is really running |
| §5.4 GPS every 10 s, batch ≤ 500, oldest first | `TripTrackingService` + `LocationQueue` (persisted, survives restarts) |
| §5.4 offline: keep points, send later | failed sends stay queued; flushed every tick and on connectivity regain |
| §5.4 background (foreground service / iOS background) | `GeolocatorLocationSource`, manifest + Info.plist |
| §5.4 "No running trip found" → stop | any `status:false` on the location call stops GPS and closes the trip screen |
| §5.5 `status` decides the buttons | `BoardingStatus` (falls back to the older `is_present`); `check_in_time` / `check_out_time` shown on the tile |
| §5.5 stops in pickup order / drop reverse | `TripViewModel.groups` via `TripSession.orderedStops` |
| §5.6 check in / check out / absent | `TripViewModel.mark` — optimistic, rolled back if refused; "Change" corrects a mark |
| §5.6 All: Check In / All: Check Out | per stop: the stop's own action (pickup → check in, drop → check out), one request; at school: `SchoolActionCard` (pickup → check out everyone on the bus, drop → check in everyone), confirmed first |
| §5.7 end trip, `unmarked_students` | flushes GPS first; warns about drop students still on the bus; `showTripEndedSheet`; Today reloads |
| §5.8 SOS hidden in Phase 1 | `AppConfig.sosEnabled` (off). Enable with `--dart-define=SOS_ENABLED=true` once the server has `TRANSPORT_SOS_ENABLED=true` |
| §8 phone clock wrong | `ServerClock` compares the HTTP `Date` header with the phone; the trip screen warns when off by > 2 min |

Bulk check-out is never offered at a home stop on a pickup trip (and bulk
check-in never at a home stop on a drop): one tap there would tell every
guardian "Reached School Safely" while the bus is still on the road.

## Before release

1. **Application ID**: replace `com.example.school_driver` (Android) and
   `com.example.schoolDriver` (iOS).
2. **Push / FCM**: add Firebase (`firebase_core`, `firebase_messaging`) and
   pass the token to `AuthRepository.login(deviceToken: …)` or
   `updateDeviceToken`. The spot is marked `TODO(push)` in `LoginViewModel`.
3. **Maps key**: restrict the key in Google Cloud Console (Android package +
   SHA-1, iOS bundle ID) before release.
4. **Fonts**: Inter and Noto Kufi Arabic ship in `assets/fonts` (OFL, licences
   alongside), so the app needs no network for fonts.
5. **HTTPS**: the default server (`development2.radarschool.com`) is https.
   A local Laravel server over plain http works only in debug/profile builds
   on Android and for `nip.io` on iOS. Production servers must use https.
6. **Play Store**: background location needs the "location in background"
   declaration and a video in the Play Console.
7. **iOS**: in Xcode, enable *Signing & Capabilities → Background Modes →
   Location updates* (already in Info.plist).
