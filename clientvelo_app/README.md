# ClientVelo – Cross-Platform Flutter Client (Phases 1–3)

**ClientVelo** is a cross-platform Lead Generation & Automated Outreach Dashboard built with Flutter (Dart) for Android, iOS, macOS, Windows, and Web, paired with the Node.js/Express `clientvelo-engine` backend.

---

## Completed Phases

### Phase 1 – Project Setup, UI Structure, Navigation & Basic Screens
- Cross-platform project structure (`android/`, `ios/`, `web/`, `windows/`, `macos/`)
- Adaptive responsive layout (`NavigationBar` on mobile `<= 700px`, `NavigationRail` sidebar on tablet/desktop `> 700px`)
- ClientVelo Slate theme (`#0F172A` Navy, `#14B8A6` Teal) with Light & Dark Mode switching
- 4 core screens: **Dashboard Overview**, **Lead Discovery**, **Campaign Tracker**, and **Settings**
- Domain models & mock data structures for **Free Plan** vs. **Pro Plan** users

### Phase 2 – Core Features, Forms, Validation, Data Handling & State Management
- **REST & WebSocket Integration:** `ApiService` (`X-CV-Token` auth) and `WebSocketService` (`/ws` live event listener) wired to `clientvelo-engine`
- **Provider MVVM Architecture:** `AppViewModel`, `LeadsViewModel`, and `CampaignsViewModel` with `LeadRepository` and `CampaignRepository`
- **Offline-First Storage:** `LocalCacheService` backed by **Hive CE** (`hive_ce_flutter`) with an automatic offline mutation queue (`SyncQueueItem`) that syncs on reconnection
- **Validated Forms & Tier Gating:** Discovery form, Campaign creation form, and Backend Connection form with `Form` validation and Free vs. Pro tier limits (max 10 vs. 50 leads/run, max 2 active campaigns, Pro-only score filters & unlimited CSV export)

### Phase 3 – Testing, Bug Fixing, UI Improvements & Final Delivery
- **Real-Time OS & In-App Notifications:** `NotificationService` (`flutter_local_notifications`) + floating `RealtimeNotificationBanner` + notification history sheet
- **Analytics Chart:** `fl_chart` weekly outreach & reply bar chart on Dashboard Overview
- **Automated Tests (`flutter test`):** Unit tests for models, tier limits, CSV export, offline-first sync queue, and widget tests for adaptive layout, theme switching, Pro gating, and form validation

---

## Architecture & Deployment Separation

1. **Static Web Frontend (`clientvelo_app/build/web`):**
   - Built via `flutter build web --release`
   - Deployable directly to **Vercel** (`vercel.json` included) or any static CDN
2. **Backend Server & Background CLI Engine (`clientvelo-engine/`):**
   - Runs as a persistent Node.js/Express server (`npm run dev -- serve`) with WebSocket `/ws`, atomic JSON storage, and spawned Playwright/SMTP CLI processes
   - Deployable on **cPanel Node.js**, a VPS, or run locally on `http://127.0.0.1:3000` (with `http://10.0.2.2:3000` for Android Emulator)

---

## Commands

```bash
# Run Flutter unit & widget tests
flutter test

# Static analysis
flutter analyze

# Build static Web output (for Vercel)
flutter build web --release

# Run on Chrome / Windows Desktop
flutter run -d chrome
flutter run -d windows
```
