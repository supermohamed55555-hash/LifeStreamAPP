<div align="center">

<img src="assets/images/app_icon.png" alt="LifeStream Aswan Logo" width="110" />

# LifeStream Aswan (نبض الحياة - أسوان)

**An Arabic-first (RTL) Flutter blood donation platform connecting donors, patients, verified doctors, and blood-bank administrators across Aswan Governorate, Egypt.**

[![Release](https://img.shields.io/badge/Release-v1.0.0-D32F2F?style=for-the-badge)](https://github.com/supermohamed55555-hash/LifeStreamAPP/releases/tag/v1.0.0)
[![Flutter](https://img.shields.io/badge/Flutter-Android-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Backend-Supabase%20%2B%20Hive-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)

**[Download APK (v1.0.0)](https://github.com/supermohamed55555-hash/LifeStreamAPP/releases/download/v1.0.0/LifeStream-Aswan-v1.0.0.apk)** · **[Release Notes](https://github.com/supermohamed55555-hash/LifeStreamAPP/releases/tag/v1.0.0)** · **[Final Report Notes](docs/FINAL_REPORT_NOTES.md)**

</div>

---

## Table of Contents
- [Overview](#overview)
- [Key Features](#key-features)
- [User Roles & Permissions](#user-roles--permissions)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Demo Accounts](#demo-accounts)
- [Download Release APK](#download-release-apk)
- [Team Members (Group 5)](#team-members-group-5)
- [Known Limitations & Future Work](#known-limitations--future-work)

---

## Overview

During medical emergencies in Aswan, finding compatible blood donors often relies on scattered social-media posts, manual phone calls, and incomplete hospital directions. **LifeStream Aswan** solves this by centralizing blood requests, verified hospital locations, donor discovery, medical-staff verification, and donation tracking inside a single fast, offline-resilient Android application.

The UI is fully **Arabic RTL**, supports **Light & Dark themes** (persisted across restarts), uses the **Cairo** typeface, and follows a crimson medical visual identity.

---

## Key Features

- **Hybrid Cloud Sync + Offline Cache:** Powered by **Supabase (PostgreSQL REST)** for real-time multi-device synchronization across distributed APKs, with automatic **Hive** local persistence fallback when running offline.
- **Live Hospital Map & Emergency Actions:** Interactive Google Maps tiles (`flutter_map`) with verified GPS coordinates for 6 Aswan hospitals, a **24-hour blood-bank filter**, direct **`tel:`** calling, and one-tap external Google Maps navigation.
- **Two-Stage QR Donation Verification:**
  1. When a donor commits to a request, a **`pending`** QR pass is generated (blood bag counts are **not** prematurely decremented).
  2. At the hospital, authorized staff scan the donor's QR code via live camera (**`mobile_scanner`** at `/verify-donation`) to mark the donation **`completed`**, update `lastDonationDate` and remaining bags, notify the requester, and automatically close fulfilled requests.
- **Doctor Verification Workflow:** Medical staff register by uploading their **Syndicate ID** (`image_picker`). Administrators inspect the zoomable ID document and approve doctors to grant instant-publish authority for urgent requests.
- **Isolated Admin Workspace (`/admin`):** Role-guarded dashboard with its own bottom navigation bar for request approvals/rejections, doctor ID verification, admin creation/promotion/revocation, hospital stock monitoring, general emergency broadcasts, and **PDF/CSV export**.
- **Privacy-First Donor Search:** Filter available donors by governorate, district, and blood type with **Arabic text normalization** (`أ/إ/آ → ا`, `ة → ه`, `ى → ي`). Search results expose abbreviated names only (phone numbers are hidden).
- **Blood Compatibility Guide:** Interactive donation/receiving reference table that passes the selected blood type directly into the Create Request screen.
- **Two-Way Notifications:** Real-time per-user alerts with filtering, mark-as-read, delete, and direct response actions.
- **Security & Account Recovery:** Salted **SHA-256** password hashing (`crypto`), persisted sessions, form validation across all screens, and self-service 6-digit **OTP password reset** (in-app flow).

---

## User Roles & Permissions

| Role | Capabilities |
|---|---|
| **Guest** | Browse Home, active requests, Donor Search (abbreviated names), Hospital Map, and Compatibility Guide. Protected actions redirect to Sign In. |
| **Donor / Requester** | Create urgent blood requests (`pending` until approved), respond to active requests with a QR pass, send direct donation requests, manage notifications, edit profile & availability, view donation history, and switch themes. |
| **Verified Doctor** | All requester capabilities plus **instant publishing** of verified blood requests and access to hospital QR donation verification. |
| **Administrator** | Isolated `/admin` workspace: approve/reject pending requests, inspect Syndicate IDs and verify doctors, manage admins, monitor hospital blood stock, broadcast emergency alerts, and export PDF/CSV reports. |

---

## Architecture

LifeStream follows a clean, layered architecture using **Provider** for state management and the **Repository Pattern** to keep UI screens completely decoupled from storage:

```text
UI (Screens & Widgets)
   │
   ▼
Providers (ChangeNotifier — loading / data / empty / error states)
   │
   ▼
Repositories (Abstract Interfaces)
   │
   ├── Supabase REST Implementation (multi-device cloud sync via --dart-define)
   └── Hive Local Implementation (offline persistence & settings cache)
```

---

## Tech Stack

| Category | Packages & Tools |
|---|---|
| **Core** | Flutter, Dart, Material 3, Cairo (`google_fonts`), Arabic RTL |
| **State & Routing** | `provider`, `go_router` (`StatefulShellRoute` + role-based redirects) |
| **Cloud & Local Data** | Supabase (PostgreSQL REST), `http`, `hive_flutter` |
| **Maps & Navigation** | `flutter_map` (Google Maps tiles), `latlong2`, `url_launcher` |
| **QR & Verification** | `qr_flutter`, `mobile_scanner` (with R8 ProGuard keep rules), `image_picker` |
| **Security & Export** | `crypto` (salted SHA-256), `pdf`, `share_plus` |

---

## Project Structure

```text
android/app/proguard-rules.pro         # R8/ProGuard keep rules for MLKit QR scanner
assets/images/                         # Brand logo, launcher icons & onboarding visuals
docs/
  ├── FINAL_REPORT_NOTES.md            # ERD, collections, test scenarios & delivery notes
  ├── ADMIN_BACKEND_DATA_DESIGN.md     # Admin backend design documentation
  └── TEAM_DATA_GUIDE.md               # Team data-layer reference guide
lib/
  ├── main.dart                        # App entry point & MultiProvider wiring
  ├── core/                            # Theme, constants, router, password hasher, ViewState
  ├── data/
  │   ├── local/                       # AppDependencies, HiveService, seed data
  │   ├── remote/                      # SupabaseConfig, REST client & cloud repositories
  │   └── repositories/                # Abstract interfaces + Hive implementations
  ├── models/                          # User, Hospital, BloodRequest, Donation, Notification
  ├── providers/                       # Auth, Requests, DonorsSearch, Donations, Hospitals, Notifications, Admin
  ├── services/                        # BloodCompatibility, Export (PDF/CSV), ExternalActions (tel/maps)
  ├── features/                        # auth, home, search, map, requests (+ verify_donation_qr), compatibility, notifications, profile, admin
  └── widgets/                         # Shared reusable UI components (Loading/Empty/Error views, cards, buttons)
```

---

## Getting Started

### Prerequisites
- Flutter SDK (stable channel)
- Android Studio / Android SDK (for running or building APKs)

### Installation & Run (Offline Hive Mode)
```bash
git clone https://github.com/supermohamed55555-hash/LifeStreamAPP.git
cd LifeStreamAPP
flutter pub get
flutter run
```

### Run / Build with Supabase Cloud Sync
Supabase credentials are injected at compile time via `--dart-define` and are **never** hardcoded in the repository:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://<your-project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-publishable-key>
```

---

## Demo Accounts

> These accounts are seeded strictly for academic demonstration and testing purposes.

| Role | Phone Number | Password | Notes |
|---|---|---|---|
| **Donor** | `01012345678` | `12345678` | Blood type `O-`, Aswan (includes sample history & notifications) |
| **Administrator** | `01000000000` | `admin1234` | Opens the isolated `/admin` workspace |

---

## Download Release APK

The latest signed/release Android build (**`v1.0.0`**, `78.09 MB`) is published under GitHub Releases:

- **Direct APK Download:** [`LifeStream-Aswan-v1.0.0.apk`](https://github.com/supermohamed55555-hash/LifeStreamAPP/releases/download/v1.0.0/LifeStream-Aswan-v1.0.0.apk)
- **Release Page:** [github.com/supermohamed55555-hash/LifeStreamAPP/releases/tag/v1.0.0](https://github.com/supermohamed55555-hash/LifeStreamAPP/releases/tag/v1.0.0)

> **Note:** APK files run on **Android** devices only and cannot be installed on iOS (which requires an `.ipa` built on macOS with Xcode).

---

## Team Members (Group 5)

**Course:** Mobile Applications · **Instructor:** Eng. Beshoy Mark

| # | Name | Student ID |
|---|---|---|
| 1 | Mohamed Hamdy | `241008660` |
| 2 | Fawzy Ahmed | `241009230` |
| 3 | Mohamed Ahmed | `241008562` |
| 4 | Kerolos Ashraf | `241008624` |
| 5 | Mark Montasser | `241008808` |
| 6 | Shrouk Ezz | `241008755` |
| 7 | Nathalie Bishoy | `241008776` |
| 8 | Menna Allah Hegazy | `241008924` |
| 9 | Yousra Abdelrady | `241009026` |
| 10 | Nahed Ahmed | `241008575` |

---

## Known Limitations & Future Work

- **OTP Delivery:** Password recovery currently uses an in-app OTP verification flow rather than a paid external SMS gateway.
- **Background Push Alerts:** Notifications are stored and synced inside the app; background OS push notifications (FCM) are planned for future work.
- **Rate Limiting & Audit Logs:** Login attempt throttling and server-side audit logging are outside the current academic release scope.
- **iOS Build:** Currently distributed for Android (`.apk`); an iOS `.ipa` release can be built using macOS/Xcode in future iterations.
