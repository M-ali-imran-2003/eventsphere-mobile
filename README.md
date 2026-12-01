# EventSphere Mobile (Flutter)

Organizer app for EventSphere (FYP). Mirrors the organizer features of the web panel.
Attendee/buyer screens are out of scope for now and only get built if time allows.

## Getting started

1. Install Flutter (stable), run `flutter doctor`.
2. `flutter pub get`
3. Copy `.env.example` to `.env` and set `API_BASE_URL` to the backend server URL (must end with `/api`).
    - Deployed backend: `https://YOUR-BACKEND-URL/api`
    - Android emulator + local backend: `http://10.0.2.2:8080/api`
    - Real phone + local backend: `http://YOUR-PC-LAN-IP:8080/api`
4. `flutter run`

`.env` is gitignored. Never commit it.
Android main manifest already has the INTERNET permission and `usesCleartextTraffic="true"` (needed for plain http during development; can be removed when only https is used).

## Backend facts (verified from the backend repo)

- Stack: Spring Boot, PostgreSQL, Redis, JWT. Swagger UI is enabled: `/swagger-ui/index.html`.
- Base path: `/api`. Roles: `ADMIN`, `ORGANIZER`, `ATTENDEE`. This app only allows `ORGANIZER`.
- Login: `POST /auth/login` with `{ username, password }` (username OR email). Response: `{ accessToken, refreshToken, role }`.
- Expired access token returns 401. App calls `POST /auth/refresh` with `{ refreshToken }`, which returns a new pair (refresh tokens rotate).
- Errors come as `{ message }` or `{ detail }`.
- Organizer flow: `GET /organization/my-org` gives the organization id, then `GET /event/get-org-events/{orgId}`.
- All organizer paths are listed in `lib/constants/api_endpoints.dart`.
- Organizer signup is a 3-step OTP flow (`/auth/signup/initiate`, `/verify`, `/complete`). Not in the app yet; organizers sign up on the web.
- Payment is currently a mock on the backend (`MockPaymentServiceImpl`). No WebSocket or FCM in the backend yet.
- Check-in distance is validated only by the backend (`DISTANCE_RADIUS`). The app just sends the phone's latitude/longitude and shows the result or error. No radius setting in the app.

## Project structure

Organized by type, not by feature.

```
lib/
├── main.dart              # entry point, loads .env, starts the app
├── app.dart               # MaterialApp.router + theme + riverpod scope
├── config/                # typed access to .env values
├── constants/             # app constants + API endpoint paths
├── theme/                 # colors, text styles, ThemeData
├── utils/                 # validators, logger, api_error (error to message)
├── models/                # one file per model, plain classes with fromJson()
├── services/              # the ONLY layer that calls Dio (ApiClient, AuthService, ...)
├── providers/             # riverpod state, one file per concern
├── screens/               # one subfolder per section (auth, events, tickets, checkout, scanner)
├── widgets/               # reusable widgets used by 2+ screens
└── routes/app_router.dart # all go_router routes
```

## Rules of thumb

- New screen: its own file in `screens/<section>/`.
- New model: its own file in `models/`, with `fromJson()` written by hand (no code generation).
- Anything that calls the backend: a method in a file in `services/`. Screens and providers never call Dio directly.
- New backend route: add it to `constants/api_endpoints.dart` first.
- New state for a screen: a riverpod provider in `providers/`.
- Widget used by 2+ screens goes in `widgets/`; otherwise keep it with its screen.

## Conventions

- Don't call `Dio` or `dotenv` directly outside `services/` / `config/`.
- Tokens only through `StorageService` (secure storage), never SharedPreferences.
- Show backend errors to users with `apiErrorMessage(error)`.
- One model = one file.
- Full-screen pages use `AppScaffold`. Tab screens inside `MainShell` use a plain `Scaffold(backgroundColor: Colors.transparent)`.
- User feedback only through `AppMessage` (success/error/info/confirm), never raw SnackBars.
- Colors only from `AppColors`, never hardcoded hex in screens.

## Status

Working:
- Organizer login, organizer-only role check, auto token refresh, session restore
- Router redirects: logged out goes to login, logged in goes to dashboard, session expiry logs out
- Theme: web-panel brand palette + Outfit font, light and dark, gradient background
- Reusable UI: `AppScaffold`, `AppBackground`, `AppCard`, `AppMessage` (snackbars + confirm dialog)
- Bottom navigation shell: Dashboard, Events, Wallet, Profile
- Profile with sign out

Known gaps / TODO:
- Dashboard, Events and Wallet tabs are placeholders (real data from Day 3)
- Old attendee-side screens/services (event_service, ticket_service, checkout_service, register_screen) are unused leftovers, removed or replaced as we go
- Old scan/attendance screens exist but are not yet connected to the new endpoints
- `AppTextStyles` still uses fixed light-mode text colors (new screens use the theme text styles)

## Roadmap

- Week 1: theme (match web panel), router redirect + organizer bottom navigation, dashboard, events (list, create, edit, publish)
- Week 2: ticket tiers, sub-events, discounts, orders, attendees, QR check-in scanner
- Week 3: wallet, FCM push notifications + live updates (payments stay backend-only; the app only shows orders and wallet results)
- Week 4: polish, testing, FYP demo flow

## Realtime plan (Week 3)

FCM (push, works when the app is closed), in priority order:
1. New ticket purchase / new order alert to the organizer
2. Tier sold out or event almost full (for example 90% sold), and wallet credited
3. Organization approved/rejected, and event-starts-soon reminder
4. Optional: demand-prediction alert ("this tier is forecast to sell out soon")

WebSocket (live while the app is open), only if time is left:
- Live check-in counter on event day (multiple scanners update each other)
- Live sales counter on the dashboard

Backend work needed: a Firebase project, an endpoint to register the device token, and a hook in the checkout success flow that sends the push and the live update together.

## Dev log

- Day 1: Fixed login to match the backend (username + password, accessToken/refreshToken, ORGANIZER only). Added token refresh, session restore, `api_error.dart`, full organizer endpoint constants, Android manifest setup, updated `.env.example` and this README.
- Day 1 (later): Removed the app-side check-in radius setting (backend is the source of truth). Planned FCM/WebSocket use cases for Week 3.
- Day 2: Applied web-panel theme (brand palette, Outfit, light/dark, gradient). Added AppMessage, AppScaffold, AppCard, router redirect with splash and session-expiry logout, bottom-nav shell, profile with sign out, restyled login.

## Git workflow

- One branch per feature: `git checkout -b feature/events-list`
- Commit small and often, push the branch, then merge into `main`.