<div align="center">
  <img src="docs/assets/logo.svg" alt="ClientVelo Logo" width="280" />
  <h1>ClientVelo</h1>
  <p><b>Cross-Platform Lead Generation &amp; Automated Outreach Dashboard</b></p>

  [![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
  [![Flutter](https://img.shields.io/badge/Flutter-3.50%2B-02569B?logo=flutter)](https://flutter.dev)
  [![Node.js](https://img.shields.io/badge/Node.js-%3E%3D20.0.0-success?logo=node.js)](https://nodejs.org)
  [![Tests](https://img.shields.io/badge/tests-110%20passing-brightgreen)](#testing--verification)
</div>

---

## 📖 Overview

**ClientVelo** is a full-stack, offline-first B2B lead generation and outreach platform built by **Mohammed Tanvir (ID: 232-134-001)** for the *Mobile App Development Practice Lab*.

It combines:
1. **`clientvelo_app/` — Cross-Platform Flutter Client (Dart):** Runs seamlessly on Android, iOS, macOS, Windows, and Web with Provider MVVM state management, Hive + SharedPreferences offline caching, REST/WebSocket sync, Free vs. Pro tier gating, and real-time reply notifications.
2. **`clientvelo-engine/` — Node.js / TypeScript Backend & CLI Engine:** Discovers local businesses via OpenStreetMap, enriches contact info with Playwright, audits mobile sites, validates MX records, generates personalized pitches, and streams real-time events over WebSockets (`/ws`).

---

## 🚀 Development Milestones (All 3 Phases Complete)

### Phase 1: Project Setup, UI Structure, Navigation & Basic Screens
- Cross-platform Flutter targets (`android/`, `ios/`, `macos/`, `windows/`, `web/`).
- **Adaptive Responsive Navigation:** Bottom `NavigationBar` on mobile (`<= 700px`) and `NavigationRail` sidebar on tablet/desktop (`> 700px`).
- **ClientVelo Slate Design System:** Navy (`#0F172A`) & Teal (`#14B8A6`) theme with instant **Light / Dark Mode** switching.
- **4 Core Screens:** Dashboard Overview (with `fl_chart` analytics), Lead Discovery List, Campaign Tracker, and Settings.
- Data models & mock datasets for **Free Plan** vs. **Pro Plan** users.

### Phase 2: Core Features, Forms, Validation, Data Handling & State Management
- **REST API & WebSocket Integration:** `ApiService` (`X-CV-Token` auth, `GET`/`POST`/`PUT`/`DELETE`) and `WebSocketService` (`/ws` live event stream).
- **Provider MVVM + Repository Pattern:** `AppViewModel`, `LeadsViewModel`, and `CampaignsViewModel` backed by `LeadRepository` and `CampaignRepository`.
- **Offline-First Storage:** Local **Hive CE** + **SharedPreferences** persistence with an automatic offline mutation queue (`SyncQueueItem`) that drains upon reconnection.
- **Validated Forms & Tier Gating:** Lead CRUD (`LeadDetailScreen` via `Navigator.push`, `FutureBuilder`, `RegExp` email/URL validators, `AlertDialog` delete confirmation, `SnackBar` feedback), Discovery form, Campaign creation form, and Free vs. Pro tier limits (max 10 vs. 50 leads/run, max 2 active campaigns, Pro-only score filters & unlimited CSV export).

### Phase 3: Testing, Bug Fixing, UI Improvements & Final Delivery
- **Real-Time Notifications:** Native OS notifications (`flutter_local_notifications`) + in-app floating `RealtimeNotificationBanner` + alert history drawer for live client reply triggers.
- **Automated Test Suites:** Unit, offline-sync, and widget tests (`flutter test`) + backend Node.js test suites (`npm test`).
- **Deployment Readiness:** Static Web bundle (`clientvelo_app/build/web`) configured with root `vercel.json` for Vercel hosting, and Android Studio Gradle configured with `coreLibraryDesugaring`, `multiDexEnabled`, and emulator cleartext HTTP (`10.0.2.2:3000`).

---

## 🏗️ System Architecture

```mermaid
graph TD
    subgraph Client["Flutter Cross-Platform App (clientvelo_app)"]
        UI[Adaptive UI: Dashboard, Leads, Campaigns, Settings]
        VM[Provider ViewModels]
        Repo[Offline-First Repositories]
        Hive[(Hive Cache + Sync Queue)]
        Alerts[Notification Service]
    end

    subgraph Backend["Node.js / Express Engine (clientvelo-engine)"]
        API[REST API /api/*]
        WS[WebSocket Server /ws]
        Jobs[CLI Job Runner]
        Store[(Atomic JSON Store)]
    end

    UI --> VM --> Repo
    Repo --> Hive
    Repo -- "HTTP + X-CV-Token" --> API
    WS -- "Real-Time Reply & Job Events" --> Alerts
    API --> Store
    Jobs -- "child_process.spawn" --> Store
```

---

## ⚙️ Getting Started

### 1. Run the Flutter App (Android Studio / Chrome / Offline)
- **Android Studio:** Open `clientvelo_app/`, wait for Gradle sync, select an emulator/device, and click **Run (▶)**. Works immediately in Offline Cache mode.
- **Web / Chrome:**
  ```powershell
  cd clientvelo_app
  flutter pub get
  flutter run -d chrome
  ```

### 2. Run the Node.js Backend (`clientvelo-engine`)
```powershell
cd clientvelo-engine
npm install
cp .env.example .env
npm run dev -- serve
```
- Copy the **Session Token** printed in the terminal.
- In the Flutter app's **Settings** tab, enter `http://127.0.0.1:3000` (or `http://10.0.2.2:3000` on Android Emulator) and paste the token, then tap **Connect & Sync**.

---

## 🧪 Testing & Verification

| Component | Command | Result |
| :--- | :--- | :--- |
| **Backend (`clientvelo-engine`)** | `npm test` | **98/98 tests passing** (21 suites) |
| **Flutter Unit & Widget Tests** | `flutter test` | **12/12 tests passing** |
| **Flutter Static Analysis** | `flutter analyze` | **0 errors, 0 warnings** |
| **Flutter Web Release Build** | `flutter build web --release` | **Built cleanly** (`clientvelo_app/build/web`) |

---

## 🛡️ Security & Disclaimers

- **Session Token Protection:** Express APIs and `/ws` require a per-session `X-CV-Token` / `token` and restrict host headers (`127.0.0.1`, `localhost`, `10.0.2.2`, or configured `ALLOWED_HOSTS`).
- **Safe Process Spawning:** CLI jobs are spawned using `child_process.spawn` with `shell: false` and strict argument allowlisting.
- **Compliance:** Intended strictly for legitimate B2B outreach in compliance with CAN-SPAM, GDPR, and CASL.
