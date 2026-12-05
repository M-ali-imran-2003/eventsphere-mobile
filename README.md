# EventSphere Mobile (Flutter)

Organizer app for EventSphere (FYP). Mirrors the organizer features of the web panel.
Attendee/buyer screens are out of scope and only get built if time allows.
Payments stay backend-only (buyers pay on the web); the app only shows orders and wallet results.

## Getting started

1. Install Flutter (stable), run `flutter doctor`.
2. `flutter pub get`
3. Copy `.env.example` to `.env` and set `API_BASE_URL` to the backend server URL (must end with `/api`).
   - Deployed backend: `https://YOUR-BACKEND-URL/api`
   - Android emulator + local backend: `http://10.0.2.2:8080/api`
   - Real phone + local backend: `http://YOUR-PC-LAN-IP:8080/api`
4. `flutter run`

Notes:
- `.env` is gitignored and bundled as an asset: after changing it, STOP the app and run again (hot reload does not pick it up; if it still looks stale, run `flutter clean`).
- Android main manifest has the INTERNET permission and `usesCleartextTraffic="true"` (needed for plain http during development).
- Outfit font loads through `google_fonts` (needs internet on first run).
- Logo files: `assets/images/logo_color.png` (light mode) and `assets/images/logo_white.png` (dark mode). After changing them run `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`, then uninstall and reinstall the app. Config lives at the bottom of `pubspec.yaml`. Icon files (`app_icon*.png`) and splash files (`splash_logo_*.png`) are padded versions made for Android's icon/splash masks; the raw logos are only used inside the app (`AppLogo`).
- `.env` also needs `CSC_API_KEY` (countrystatecity.in key for the country/state/city pickers). Never commit the real key or paste it in chats.

## Backend facts (verified from the backend repo)

- Stack: Spring Boot, PostgreSQL, Redis, JWT. Swagger UI: `/swagger-ui/index.html`.
- Base path `/api`. Roles: `ADMIN`, `ORGANIZER`, `ATTENDEE`. This app only allows `ORGANIZER`.
- Login: `POST /auth/login` with `{ username, password }` (username OR email). Response: `{ accessToken, refreshToken, role }`.
- Access token is short-lived (about 5 minutes). Expired token returns 401. App calls `POST /auth/refresh` with `{ refreshToken }` and gets a new pair (refresh tokens rotate). `/api/auth/**` ignores the Authorization header.
- Errors come as `{ message }` or `{ detail }`.
- Organizer flow: `GET /organization/my-org` returns the organization (or an empty body if none), then `GET /event/get-org-events/{orgId}` returns a list of EventDTO. The org must be ACTIVE or the backend returns an error.
- EventDTO fields: id, organizationName, categoryName, title, description, venue, imageUrl, address, city, state, country, lat, lon, startDateTime, endDateTime, status, layoutType, tags, typeSpecificData, createdAt, createdBy, modifiedAt, modifiedBy.
- Event status values: DRAFT, PUBLISHED, ACTIVE, INACTIVE, CANCELLED. "Published" in the app = PUBLISHED or ACTIVE.
- Organization fields used: id, name, email, imageUrl, status (ACTIVE/INACTIVE), pendingBalance.
- All organizer paths are in `lib/constants/api_endpoints.dart`.
- Organizer signup is a 3-step OTP flow on the backend. Not in the app; organizers sign up on the web.
- Check-in distance is validated only by the backend (`DISTANCE_RADIUS`). The app sends the phone's latitude/longitude and shows the result or error. No radius setting in the app.
- Payment is a mock on the backend (`MockPaymentServiceImpl`). No WebSocket or FCM in the backend yet.
- Image URLs (organization `imageUrl`, user `profilePic`, event `imageUrl`) are full public Supabase URLs; the app loads them directly with `Image.network` (no base URL needed).
- Publish (`POST /event/publish/{id}`) fails unless the event has at least one ticket tier AND a landing page (built on the web). Unpublish moves the event back to DRAFT. Both return plain text; errors come as `{ message }`.
- User profile: `GET /users/get-profile` returns name, username, email, phoneNo, profilePic (CNIC is intentionally not used in the app).
- Create event: `POST /event/create-draft/{orgId}` with JSON `{ title, categoryId, startDatetime, endDatetime }` (note: lowercase "t" in `...Datetime`, ISO local time without zone). Start and end must be in the future, end after start, title unique per organization, only the organization OWNER can create. Returns plain text "Event Draft Created" (no event id).
- Categories: `GET /categories/get-active-categories` returns `[{ id, name, code, status }]`.
- Update event: `PATCH /event/update-event/{id}` as multipart form (not JSON). Fields: title, categoryId, startDatetime, endDatetime, description, venue, address, city, state, country, tags (repeated field), image (file), plus web-only layoutType / typeSpecificData / lat / lon. Only fields that are sent and not blank are updated (a field cannot be cleared). Only the organization OWNER can edit. Image must be JPEG or PNG (backend checks the real content) and within the backend size limit. The app does not edit lat/lon (set on the web map), so existing coordinates are kept.
- Sessions: access token about 5 minutes. Refresh token is a random token stored in the database with a hardcoded lifetime of 1 hour (`TokenService.createRefreshToken`; the `JWT_LONG_EXPIRY` env value is currently unused). Every login or refresh revokes all other refresh tokens of that account, so one account has one active session: do not use the same account on web and mobile at the same time.
- Ticket tiers (organization OWNER only): `GET /event/get-all-ticket-tiers/{eventId}`, `POST /event/add-ticket-tier/{eventId}` (JSON `{ tierName, price, totalCapacity }`), `PATCH /event/update-ticket-tier/{eventId}/{tierId}`, `DELETE /event/delete-ticket-tier/{eventId}/{tierId}`. A tier has id, eventId, tierName, price, totalCapacity, quantitySold. Rules: tier name unique per event, price >= 0 (0 = free), capacity >= 1, capacity cannot go below quantitySold, a tier with sold tickets cannot be deleted. Publishing an event needs at least one tier AND a landing page designed on the web.
- Landing page is a separate table (`LandingPage`: slug + `themeConfigJson`), designed on the web only. The app only reads status: `GET /event/get-landing-page-settings/{eventId}` returns 200 with the page or 204 when none exists. Publishing only checks that the row exists. (The event's own `typeSpecificData`/`layoutType` are different fields; the mobile edit screen never sends them, so web data is never overwritten.)
- Discount codes (organization OWNER only): `GET /event/get-discounts/{eventId}`, `POST /event/add-discount/{eventId}`, `PUT /event/update-discount/{eventId}/{codeId}` (full update), `PATCH /event/toggle-discount-status/{eventId}/{codeId}`, `DELETE /event/delete-discount-code/{eventId}/{codeId}`. Body: `{ code, discountValue (percent 1-100), maxUses (>= 1), validUntil (future, not after the event end) }`. Codes are stored uppercase and unique per event. Max uses cannot go below timesUsed. Status values: ACTIVE / INACTIVE.
- Orders (organization OWNER only): `GET /event/orders/{eventId}` returns `[{ orderId, orderReference, buyerName, buyerEmail, buyerCnic, buyerPhone, totalAmount, paymentStatus, createdAt }]`, newest first. `paymentStatus` is SUCCESS, FAILED, CANCELLED or REFUNDED. The app does not read or show `buyerCnic`.
- Tickets / attendees: `GET /event/get-all-tickets/{eventId}` returns `[{ ticketId, ticketReference, orderReference, eventName, eventDate, tierName, assignedName, assignedCnic, assignedEmail, assignedPhone, checkedIn, checkedInTime }]`. The boolean arrives as `checkedIn` (Lombok naming); the app accepts `checkedIn` or `isCheckedIn`. The app does not read or show `assignedCnic`.
- Location fields of an event: `country`, `state`, `city` (names as plain text, taken from countrystatecity.in), `venue` (free text), `address` (full address text), and `lat`/`lon` (stored as a point; the update endpoint only changes the point when BOTH are sent). Check-in (`POST /event/scan-ticket/{id}`) compares the scanner's location with the event's point (`distance.radius`); an event with no point makes check-in fail on the server, so the app warns when coordinates are missing.
- Check-in: `POST /event/scan-ticket/{eventId}` with `{ qrCodeHash, latitude, longitude }` (organization OWNER only). The QR on a ticket contains only the ticket's secret code (`qrCodeHash`, a UUID). Success returns `{ assignedName, tierName, checkInTime, distanceMeters }`. Failures return `{ message }`: "Invalid QR code.", "This ticket does not belong to this event.", "Ticket payment not completed.", "Already checked in at ...", "Scan location is too far from the venue (N m away)." The allowed distance is the backend setting `distance.radius`; the app has no radius setting.

## Project structure

Organized by type, not by feature.

```
lib/
├── main.dart              # entry point, loads .env, starts the app
├── app.dart               # MaterialApp.router + light/dark theme
├── config/                # typed access to .env values
├── constants/             # app constants + API endpoint paths
├── theme/                 # AppColors (web-panel brand palette), AppTheme (Outfit, light/dark)
├── utils/                 # validators, api_error, app_message, formatters
├── models/                # one file per model, plain classes with fromJson()
├── services/              # the ONLY layer that calls Dio (ApiClient, AuthService, ...)
├── providers/             # riverpod state, one file per concern
├── screens/               # one subfolder per section (auth, shell, dashboard, events, ...)
├── widgets/               # reusable widgets (AppScaffold, AppCard, EventCard, ErrorView, ...)
└── routes/app_router.dart # routerProvider: all routes + auth redirect + bottom-nav shell
```

## Rules of thumb

- New screen: its own file in `screens/<section>/`.
- New model: its own file in `models/`, `fromJson()` written by hand (no code generation).
- Anything that calls the backend: a method in a file in `services/`. Screens and providers never call Dio directly.
- New backend route: add it to `constants/api_endpoints.dart` first.
- New state for a screen: a riverpod provider in `providers/`.
- Widget used by 2+ screens goes in `widgets/`.

## Conventions

- Don't call `Dio` or `dotenv` directly outside `services/` / `config/`.
- Tokens only through `StorageService` (secure storage), never SharedPreferences.
- Show backend errors with `apiErrorMessage(error)`.
- User feedback only through `AppMessage` (success / error / info / confirm), never raw SnackBars.
- Colors only from `AppColors`, text from the theme (`Theme.of(context).textTheme`), no hardcoded hex in screens.
- Full-screen pages use `AppScaffold`. Tab screens inside `MainShell` use `Scaffold(backgroundColor: Colors.transparent)`.
- Every data screen handles loading (`LoadingIndicator`), error (`ErrorView` with retry), and empty (`EmptyView`) states, and supports pull-to-refresh.
- Every day's work ends with: `flutter analyze` clean, README updated, PR to `main`.
- Remote images (avatars, covers) always go through `AppAvatar` or an `Image.network` with an `errorBuilder` placeholder.
- Logo only through `AppLogo` (picks colored/white by theme). Used on splash and login only.
- Forms: validate with `Validators`, show backend errors with `AppMessage.error(apiErrorMessage(e))`, disable the submit button while submitting.
- Date/time inputs use `AppDateTimeField`. Photos are picked with `image_picker` (gallery, max width 1600, quality 85) and uploaded as multipart through `EventService`.
- Prices only through `formatPrice` (0 shows "Free"; currency label is `AppConstants.currencyLabel`).
- Small forms (add/edit tier) open as a bottom sheet (`showModalBottomSheet`) and show errors inside the sheet, not in a snackbar.
- Event details sub-sections (tiers, discounts, landing page) are summary cards on `event_detail_screen.dart` that open their own screens or re-check status.
- Sensitive personal data (CNIC numbers) is never read into models or shown in the app unless explicitly needed.
- List screens with many rows use `AppSearchField` + `ChoiceChip` filters applied on the client, a summary card on top, and a bottom sheet (with `DetailRow`) for the details of one row.
- Small colored labels use `StatusBadge`; event status uses `StatusChip`.
- Third-party APIs (countrystatecity.in, OpenStreetMap Nominatim) use their own Dio inside their own service (`GeoService`, `PlaceSearchService`) and throw `LookupException`. Never send our JWT to them and never reuse `ApiClient` for them.
- Nominatim rules: send a User-Agent, max 1 request per second, no search-as-you-type (search only on the Search button / keyboard search key).
- Long pick-lists (countries, cities) use `PickerField` + `showOptionPicker` (searchable bottom sheet), cascading country, then state, then city, clearing the lower levels when a higher one changes.
- Maps use `EventMap` (flutter_map + OpenStreetMap tiles, no API key, with attribution).
- Device permissions always show a visible status with an action: camera errors come from `MobileScanner.errorBuilder` (Open settings / Try again); location uses `Geolocator` with explicit states (checking, ready, denied, denied forever, service off, failed) and Allow / Settings / Turn on / Retry buttons.
- The scanner screen refuses to open the camera for an event without coordinates and offers Edit event instead.
- Scanning guards: one request at a time, the same code is ignored for 3 seconds, a position younger than 20 seconds is reused for speed, haptic feedback on success/failure.

## Auth and navigation (how it works)

- `authControllerProvider` holds the logged-in organizer (null = logged out). On app start it restores the session from secure storage.
- `routerProvider` redirects: logged out goes to `/login`, logged in goes to `/dashboard`, `/splash` shows while restoring.
- `ApiClient` adds the JWT, refreshes it on 401, and if refresh fails it clears storage and bumps `sessionExpiredProvider`, which logs the user out.
- Bottom navigation (`MainShell`): Dashboard, Events, Wallet, Profile.
- `ApiClient` clones multipart bodies when it retries a request after a token refresh. If the refresh fails, the user is logged out and `apiErrorMessage` shows "Your session expired. Please sign in again." for 401 errors (except on the login call).

## Status

Working:
- Organizer login, organizer-only check, token refresh, session restore, sign out
- Brand theme (light + dark), gradient background, reusable UI widgets
- Organization lookup, events list (real data), dashboard with stats and next event
- Event details screen with publish / unpublish (backend rules shown as messages)
- Organization image on the dashboard; profile screen with real user photo and details, plus organization card
- Logo on app icon, native startup screen, in-app splash and login (light/dark variants)
- Create event (draft) form with category dropdown and date/time pickers
- Edit event (title, category, dates, description, tags, location text, cover image upload from the gallery)
- Token refresh verified end to end (access token expiry, refresh rotation, retry of a multipart save)
- Ticket tiers: list with sold/capacity progress, add, edit, delete (rules enforced by the backend, delete disabled when tickets are sold), tier summary card on the event details screen
- Discount codes: list, add, edit, on/off switch, delete, with status badges (Active / Off / Expired / Used up) and the backend rules
- Landing page status card (Ready / not set up, tap to re-check) and a Publish hint that lists only what is missing
- Orders per event: summary (count, paid revenue), search, filters, order details sheet
- Attendees per event: checked-in progress, search, filters, ticket details sheet
- Edit event location like the web panel: cascading country/state/city pickers, venue name, OpenStreetMap address search that fills the full address and lat/lon, map preview
- Map with pin on the event details screen (warning card when the event has no coordinates)
- QR check-in scanner: camera scan, location permission and fix, geofenced check-in through the backend, clear success / failure results, flashlight and camera switch, attendee list refreshes after a scan

Known gaps / TODO:
- Wallet tab is a placeholder
- Old scanner screens/services are stubs from the original skeleton, rebuilt on Day 10-11
- `register_screen.dart` is a leftover (registration happens on the web)
- Light mode looks a bit flatter than the web panel; tune glows/cards in `app_background.dart`, `app_card.dart`, `app_colors.dart` during polish
- Event map coordinates (lat/lon) can only be set on the web panel. iOS builds will need the photo library usage text in Info.plist for the image picker.
- Refresh token lifetime is hardcoded to 1 hour on the backend and one account has one active session; to be reviewed later.
- Publishing still needs a landing page designed on the web panel; the app shows the backend's message if it is missing
- Currency label is a constant (`AppConstants.currencyLabel`), set to match the web panel
- The landing page itself is designed on the web panel only (by decision); the app only shows its status
- `attendance_roster_screen.dart` (old skeleton stub) is unused; the Attendees screen is the roster. Remove the stub and its route on Day 12.
- iOS builds will need `NSCameraUsageDescription` and `NSLocationWhenInUseUsageDescription` in Info.plist (Android only is tested)
- Events created before this change may have no coordinates; open Edit event, search the address, and save so check-in works
- OSM public tile server is for light use (fine for the FYP demo)

## Roadmap (day by day, about 3 hours per day)

| Day   | Work                                                                     | Status |
|-------|--------------------------------------------------------------------------|--------|
| 1     | Login fix, token refresh, endpoints                                      | Done   |
| 2     | Theme, router redirect, bottom navigation                                | Done   |
| 3     | Organization, events list, real dashboard, cleanup                       | Done   |
| 4     | Event details, publish / unpublish, org and profile images               | Done   |
| 5     | Logo (icon, splash, login) + create event form                           | Done   |
| 6     | Edit event, categories, image upload                                     | Done   |
| 7     | Ticket tiers                                                             | Done   |
| 8     | Landing page status + discount codes                                     | Done   |
| 9     | Orders and attendee list                                                 | Done   |
| 10    | Location: country/state/city pickers, address search with lat/lon, map   | Done   |
| 11    | QR scanner (camera, location permission, geofence check)                 | Done   |
| 12    | Scanner polish (session scan history, edge cases) + cleanup of old stubs | Next   |
| 13    | Wallet                                                                   |        |
| 14    | Analytics screens                                                        |        |
| 15    | Sub-events and sponsors                                                  |        |
| 16    | Profile, organization info, email broadcasts                             |        |
| 17    | FCM part 1 (Firebase setup, backend endpoint for device token)           |        |
| 18    | FCM part 2 (new purchase, sold-out, wallet alerts)                       |        |
| 19    | WebSocket live counter (optional)                                        |        |
| 20    | Polish, light-mode tuning, empty/error states                            |        |
| 21    | Full testing, demo flow, final README                                    |        |
| 22-24 | Buffer                                                                   |        |

If time gets short, cut in this order: Day 19 (WebSocket), Day 15 (sub-events/sponsors), Day 16 (email broadcasts).
Never cut: events, tiers, orders, scanner, wallet, FCM purchase alert (this is the demo).

## Realtime plan (Days 17-19)

FCM (push, works when the app is closed), in priority order:
1. New ticket purchase / new order alert to the organizer
2. Tier sold out or event almost full (for example 90% sold), and wallet credited
3. Organization approved/rejected, and event-starts-soon reminder
4. Optional: demand-prediction alert ("this tier is forecast to sell out soon")

WebSocket (live while the app is open), only if time is left:
- Live check-in counter on event day, live sales counter on the dashboard

Backend work needed: a Firebase project, an endpoint to register the device token, and a hook in the checkout success flow that sends the push and the live update together.

## How to continue in a new chat (for teammates)

1. Upload this README plus fresh ZIPs of BOTH repos (the chatbot cannot open GitHub folders, only zips).
2. Say which day from the roadmap is next.
3. Ask for code file by file in the existing structure, each snippet in its own code block, small steps.
4. At the end of the day, ask for the README update (Status, Roadmap, Dev log) and commit it with the code.

If two people work in parallel, split by area (for example events + tiers vs scanner + wallet), use one branch per feature, and merge to `main` often to avoid conflicts.

## Dev log

- Day 1: Fixed login to match the backend (username + password, accessToken/refreshToken, ORGANIZER only). Added token refresh, session restore, `api_error.dart`, full organizer endpoint constants, Android manifest setup, `.env.example`, README.
- Day 1 (later): Removed the app-side check-in radius setting (backend is the source of truth). Planned FCM/WebSocket use cases.
- Day 2: Web-panel theme (brand palette, Outfit, light/dark, gradient). AppMessage, AppScaffold, AppCard, router redirect with splash and session-expiry logout, bottom-nav shell, profile with sign out, restyled login.
- Day 3: Organization model/service/provider, EventModel matched to backend EventDTO, events list with cards/status chips/pull-to-refresh, real dashboard stats, ErrorView/EmptyView, removed old attendee-side files.
- Day 4: Added AppAvatar, ProfileModel/service/provider, real profile screen (photo, details, organization card), organization image on the dashboard, event details screen with publish/unpublish, event card taps open the details.
- Day 5: Added logo (app icon, native splash, in-app splash, login) with light/dark variants, AppLogo widget, category model/service/provider, create-draft event form with date/time pickers, New event button on the Events tab. Fixed icon/splash cropping with padded assets (adaptive icon foreground, monochrome themed icon, Android 12 splash).
- Day 6: Edit event screen (multipart PATCH with gallery image upload, category change, dates, location text, tags), shared AppDateTimeField, create screen refactored to use it, ApiClient retry fix for multipart bodies, friendly session-expired message, refresh logging for debugging, Edit button on event details. Token refresh tested end to end.
- Day 7: Ticket tier model/service/provider, tiers screen with progress bars, add/edit bottom sheet form, delete with confirm, tiers summary card on event details, formatPrice helper.
- Day 8: Landing page status (model/service/provider, status card, smarter Publish hint) and discount codes (model/service/provider, list screen with on/off switch, add/edit bottom sheet with event-end validation, delete).
- Day 9: Order and attendee models/services/providers, orders screen (summary, search, filters, details sheet), attendees screen (check-in progress, search, filters, details sheet), shared AppSearchField / DetailRow / StatusBadge, Orders and Attendees cards on event details.
- Day 10: Location work to match the web panel: GeoService (countrystatecity.in) + PlaceSearchService (Nominatim) with their own Dio clients, cascading Country/State/City searchable pickers, venue name, address search that fills the full address and lat/lon, EventMap preview in the edit form and on event details with a warning when coordinates are missing; lat/lon now sent on update. Scanner moved to Day 11.
- Day 11: QR check-in scanner (mobile_scanner + geolocator): permission handling for camera and location, geofenced check-in via the backend, live result card (success / failure), no-venue-location guard, flashlight and camera switch, Scan tickets card on event details, formatTime helper.

## Git workflow

- One branch per feature or day: `git checkout -b feature/events-details`
- Commit small and often, push the branch, open a PR into `main`, merge, then `git checkout main && git pull origin main` before starting the next branch.