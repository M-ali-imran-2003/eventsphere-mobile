# EventSphere Mobile (Flutter)

Attendee + organizer companion app for EventSphere. This repo has the
base project structure set up (no real feature logic yet, aside from
auth + events as a working example) so the whole team starts from the
same layout.

## Getting started

1. Install Flutter (stable channel), run `flutter doctor` to confirm your setup.
2. `flutter pub get`
3. Copy `.env.example` to `.env` and set `API_BASE_URL` (use `http://10.0.2.2:8080/api`
   for the Android emulator talking to a backend on your own machine; use your
   machine's LAN IP for a physical device).
4. `flutter run`

`.env` is gitignored — every dev keeps their own local copy, never commit it.

## Project structure

Kept intentionally simple — organized **by type**, not by feature. For a
project this size (4 people, one semester), this is easier for everyone to
navigate than splitting every screen into its own feature folder with
data/domain/presentation layers.

```
lib/
├── main.dart              # entry point — loads .env, starts the app
├── app.dart                # MaterialApp.router + theme + riverpod scope
│
├── config/                 # typed access to .env values
├── constants/               # app-wide constants + API endpoint paths
├── theme/                   # colors, text styles, ThemeData
├── utils/                   # validators, logger
│
├── models/                  # one file per data model (User, Event, Ticket...)
│                             # — plain classes with fromJson(), no business logic
│
├── services/                 # one file per "talks to the backend" concern
│                             # (ApiClient, AuthService, EventService, ...)
│                             # — this is the ONLY layer that calls Dio directly
│
├── providers/                # riverpod state — one file per concern,
│                             # pulls from services/, exposed to screens
│
├── screens/                  # one subfolder per section of the app
│   ├── auth/                   # login_screen.dart, register_screen.dart
│   ├── events/                 # event_list_screen.dart, event_detail_screen.dart
│   ├── tickets/                 # my_tickets_screen.dart, ticket_detail_screen.dart
│   ├── checkout/                 # checkout_screen.dart (Week 5)
│   └── scanner/                  # scan_ticket_screen.dart, attendance_roster_screen.dart
│                                 # (organizer-only)
│
├── widgets/                   # small reusable widgets used across multiple screens
│                             # (LoadingIndicator, ErrorView, buttons, etc.)
│
└── routes/
    └── app_router.dart        # all go_router route definitions in one file
```

## The rule of thumb when adding something new

- **A new screen** → its own file inside the matching `screens/<section>/` folder.
- **A new backend-facing model** → a new file in `models/`, with a `fromJson()`.
- **Anything that calls the backend** → add a method to the relevant file in
  `services/` (create a new service file if it's a new area, e.g. `notification_service.dart`).
  Screens and providers never call `Dio` directly — always go through a service.
- **New state for a screen to watch** → a riverpod provider in `providers/`.
- **A new backend route** → add it to `constants/api_endpoints.dart` first, then
  reference it from the relevant service.
- **A widget only one screen uses** → keep it private to that screen's file, or put
  it in the same `screens/<section>/` folder. **A widget used by 2+ screens** →
  `widgets/`.

## State management

Using [Riverpod](https://riverpod.dev/). `providers/core_providers.dart` holds
app-wide singletons (`ApiClient`, `StorageService`). `auth_provider.dart` and
`event_provider.dart` are filled in as **working examples of the full
pattern** — service → provider → screen — copy that shape for new providers.

## What's already wired vs. what's a placeholder

- **Fully wired (example to copy):** `auth_service.dart` + `auth_provider.dart`
  + the login/register screens, and `event_service.dart` + `event_provider.dart`
  + the event list/detail screens. Real API calls, real state, real UI.
- **Structure only, logic is a `TODO`:** `ticket_service.dart`, `checkout_service.dart`,
  `scanner_service.dart` and their matching screens/providers. These get filled
  in as we hit their weeks in the plan.

## Conventions

- Don't call `Dio` or `dotenv` directly outside `services/` / `config/`.
- Don't store tokens in `SharedPreferences` — use `StorageService` (secure storage).
- Keep one model = one file in `models/`. Don't nest JSON parsing inside a screen.

---

## Setting this up on GitHub

Everything below assumes you've already downloaded and unzipped the project
folder (`eventsphere_mobile.zip`) somewhere on your machine.

### 1. Unzip it

**Windows (PowerShell):**
```powershell
Expand-Archive -Path eventsphere_mobile.zip -DestinationPath eventsphere_mobile
cd eventsphere_mobile
```

**macOS / Linux:**
```bash
unzip eventsphere_mobile.zip
cd eventsphere_mobile
```

### 2. Create the repo on GitHub

1. Go to [github.com/new](https://github.com/new).
2. Repository name: `eventsphere-mobile` (or whatever the team agrees on).
3. Leave it **empty** — do **not** check "Add a README", "Add .gitignore", or
   "Choose a license". This project already has those files; letting GitHub
   generate its own will conflict with your first push.
4. Choose Private or Public (Private is the safer default for a student project).
5. Click **Create repository**. GitHub will show you a page with a remote URL —
   keep that tab open, you'll need the URL in step 4 below.

### 3. Initialize git locally (skip if `git log` already shows a commit)

```bash
git init
git add -A
git commit -m "chore: initial Flutter project structure"
```

### 4. Connect it to the GitHub repo and push

Replace `YOUR-USERNAME` with the GitHub username or org that owns the repo:

```bash
git remote add origin https://github.com/YOUR-USERNAME/eventsphere-mobile.git
git branch -M main
git push -u origin main
```

If prompted for credentials and a password doesn't work, GitHub now requires
a [Personal Access Token](https://github.com/settings/tokens) instead of your
account password — generate one with `repo` scope and use that as the password,
or use `gh auth login` if the GitHub CLI is installed.

### 5. Everyone else on the team clones it

```bash
git clone https://github.com/YOUR-USERNAME/eventsphere-mobile.git
cd eventsphere-mobile
cp .env.example .env   # then fill in API_BASE_URL
flutter pub get
```

### 6. Day-to-day workflow

- Create a branch per feature: `git checkout -b feature/ticket-list`
- Commit as you go: `git add -A && git commit -m "..."`
- Push the branch: `git push -u origin feature/ticket-list`
- Open a Pull Request on GitHub into `main`, get someone else on the team to
  glance at it, then merge. Avoid everyone pushing straight to `main` once
  more than one person is touching the code — merge conflicts in a Flutter
  project are painful to resolve blind.
