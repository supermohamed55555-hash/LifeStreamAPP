# Final Report Technical Notes — LifeStream Aswan (v1.0.0)

This document consolidates the finalized technical documentation for **LifeStream Aswan** (`main` @ `v1.0.0`) for use in the final report and project defense.

---

## 1. Entity Relationship Diagram (ERD)

```mermaid
erDiagram
    USERS {
        string id PK
        string name
        string phone UK
        string passwordHash
        string passwordSalt
        string role
        string bloodType
        string city
        string area
        int age
        double weightKg
        datetime lastDonationDate
        bool isAvailable
        bool isVerified
        string staffApprovalStatus
        string staffTitle
        string staffLicense
        string staffHospital
        string staffIdImagePath
        string staffNotes
        datetime createdAt
    }

    HOSPITALS {
        string id PK
        string name
        string address
        double latitude
        double longitude
        string phone
        string workingHours
        bool has24hBank
        map stock
        string stockStatus
        int stockPercent
        double distanceKm
    }

    BLOOD_REQUESTS {
        string id PK
        string hospitalId FK
        string createdBy FK
        string bloodType
        int unitsRequired
        string urgency
        string contactName
        string contactPhone
        string notes
        string status
        datetime createdAt
        datetime expiresAt
    }

    DONATIONS {
        string id PK
        string requestId FK
        string donorId FK
        string status
        string verificationCode
        string hospitalName
        datetime createdAt
    }

    NOTIFICATIONS {
        string id PK
        string userId FK
        string relatedRequestId FK
        string type
        string title
        string body
        bool isRead
        datetime createdAt
    }

    USERS ||--o{ BLOOD_REQUESTS : "creates (createdBy)"
    HOSPITALS ||--o{ BLOOD_REQUESTS : "hosts (hospitalId)"
    USERS ||--o{ DONATIONS : "responds (donorId)"
    BLOOD_REQUESTS ||--o{ DONATIONS : "receives (requestId)"
    USERS ||--o{ NOTIFICATIONS : "owns (userId)"
    BLOOD_REQUESTS ||--o{ NOTIFICATIONS : "triggers (relatedRequestId)"
```

---

## 2. Collections / Hive Boxes & Schema Fields

The same logical schema is used by both **Supabase (PostgreSQL REST)** in cloud mode and **Hive** (`JSON String` records) in offline fallback mode.

| Collection / Box | Key | Core Stored Fields |
|---|---|---|
| `users` | `id` | `id`, `name`, `phone`, `passwordHash`, `passwordSalt`, `role`, `bloodType`, `city`, `area`, `age`, `weightKg`, `lastDonationDate`, `isAvailable`, `isVerified`, `staffApprovalStatus`, `staffTitle`, `staffLicense`, `staffHospital`, `staffIdImagePath`, `staffNotes`, `distanceKm`, `chronicDiseases`, `createdAt` |
| `hospitals` | `id` | `id`, `name`, `address`, `latitude`, `longitude`, `phone`, `workingHours`, `has24hBank`, `stock` (map of blood type → units), `stockStatus`, `stockPercent`, `distanceKm`, `isVerified`, `urgentBloodTypes`, `requiredUnits` |
| `blood_requests` | `id` | `id`, `hospitalId`, `hospitalName`, `bloodType`, `unitsRequired`, `urgency`, `contactName`, `contactPhone`, `notes`, `createdBy`, `status` (`pending`/`active`/`rejected`/`closed`), `createdAt`, `expiresAt`, `locationAddress`, `department`, `doctorName`, `patientRoom`, `distanceKm` *(Note: `unitsCollected` is computed dynamically from verified `donations`)* |
| `donations` | `id` | `id`, `requestId`, `donorId`, `status` (`pending`/`completed`/`cancelled`), `verificationCode`, `hospitalName`, `department`, `donationType`, `createdAt` |
| `notifications` | `id` | `id`, `userId`, `type`, `title`, `body`, `isRead`, `relatedRequestId`, `hospitalName`, `distanceText`, `createdAt` |
| `settings` | `key` | `theme_mode` (`light`/`dark`), `onboarding_seen` (`true`/`false`), `current_user_id`, `seeded_v1` |

---

## 3. Repository Operations per Screen

| Screen | Providers Used | Repository / Service Operations |
|---|---|---|
| **Splash & Welcome (`_11`)** | `AuthProvider`, `NotificationsProvider` | `restoreSession()`, `isOnboardingSeen()`, `setOnboardingSeen()`, `getNotificationsForUser()` |
| **Register & Login (`_7`)** | `AuthProvider`, `NotificationsProvider` | `login()`, `register()` (unique phone check, salted SHA-256 hashing, optional Syndicate ID upload for doctors, session save), OTP password reset flow |
| **Home (`_2`)** | `RequestsProvider`, `AuthProvider`, `DonationsProvider`, `DonorsSearchProvider`, `NotificationsProvider` | `getActiveRequests()`, `getAllDonations()`, `getAllUsers()`, `updateUser()` (emergency availability toggle) |
| **Donor Search (`_3`)** | `DonorsSearchProvider`, `NotificationsProvider`, `AuthProvider` | `getAvailableDonors()` with Arabic text normalization, `createNotification()` (direct two-way donation request) |
| **Blood Compatibility (`_4`)** | — (`BloodCompatibilityService`) | Static compatibility matrix passing selected blood type directly to `CreateRequestScreen` |
| **Emergency Map (`_1`)** | `HospitalsProvider`, `RequestsProvider`, `NotificationsProvider` | `getAllHospitals()`, `getActiveRequests()`, live Google Maps tiles (`flutter_map`), 24h filter, `tel:` call & Google Maps directions |
| **Create Urgent Request (`_6`)** | `HospitalsProvider`, `RequestsProvider`, `AuthProvider` | `getAllHospitals()`, `createRequest()` (`pending` for regular users; instant `active` for verified doctors/admins) |
| **Requests List & Details (`_8`)** | `RequestsProvider`, `DonationsProvider`, `AuthProvider` | `getActiveRequests()`, `getRequestById()`, `hasActiveDonationForRequest()`, `createDonation()` (`pending` QR reservation) |
| **Donation QR Pass (`qr`)** | `DonationsProvider`, `RequestsProvider` | `getDonationById()`, `getRequestById()`, `updateDonation(status: 'cancelled')`, PDF/share export via `ExportService` |
| **Verify Donation QR (`/verify-donation`)** | `DonationsProvider`, `RequestsProvider`, `NotificationsProvider` | Live camera scan (`mobile_scanner`), transition `pending` → `completed`, update `lastDonationDate` & remaining bags, auto-close fulfilled requests, notify requester |
| **Notifications (`_9`)** | `NotificationsProvider`, `AuthProvider`, `RequestsProvider` | `getNotificationsForUser()`, `markAsRead()`, `markAllAsRead()`, `deleteNotification()` |
| **Account & Medical File (`_5`)** | `AuthProvider`, `DonationsProvider`, `ThemeProvider`, `NotificationsProvider` | `getDonationsByDonor()`, validated `updateUser()`, persisted `setThemeMode()`, `logout()` |
| **Admin Dashboard (`/admin`, `_10`)** | `AdminProvider`, `RequestsProvider`, `AuthProvider` | `getAllRequests()`, `getAllUsers()`, `getAllHospitals()`, approve/reject requests, zoomable Syndicate ID review, promote/revoke/create admins, broadcast emergency alerts, PDF/CSV export |

---

## 4. Features per Role

| Role | Feature / Requirement | Status |
|---|---|---|
| **Guest** | Read-only browsing of Home, active requests, Donor Search (abbreviated names), Map, and Compatibility Guide | Implemented |
| **Guest** | Redirect to Sign In on any protected action or restricted route | Implemented |
| **Donor** | Registration with full validation, salted SHA-256 hashing, persisted session, and OTP password reset | Implemented |
| **Donor** | Browse and filter active requests by blood type and location | Implemented |
| **Donor** | Respond once to a request, receive a `pending` QR pass, export/share pass, or cancel before scanning | Implemented |
| **Donor** | Manage availability, edit validated medical profile, view donation history, and persist Light/Dark mode | Implemented |
| **Donor** | View, filter, mark read, and delete personal notifications | Implemented |
| **Requester** | Search available donors with Arabic normalization and send direct donation alerts (privacy preserved) | Implemented |
| **Requester** | Create urgent blood requests linked to verified hospital coordinates | Implemented |
| **Verified Doctor** | Upload Syndicate ID during registration; once approved, publish urgent requests immediately and verify donations via camera QR scan | Implemented |
| **Admin** | Isolated `/admin` workspace with dedicated bottom navigation bar and router guard | Implemented |
| **Admin** | Approve/reject requests (notifying matching donors), verify Syndicate IDs with zoom view, manage admin roles, monitor hospital stock, broadcast alerts, and export PDF/CSV | Implemented |

---

## 5. Key Test Scenarios

| # | Scenario | Steps | Expected Result | Status |
|---|---|---|---|---|
| 1 | Onboarding & session routing | Launch fresh → Skip → restart app | `Welcome` shown once; subsequent launches route correctly based on session state | Verified |
| 2 | Registration & uniqueness | Register with valid phone, then attempt duplicate registration | User created with salted SHA-256 hash; duplicate phone rejected with Arabic error | Verified |
| 3 | Session persistence & logout | Sign in (`01012345678`) → restart → log out | Session persists across restarts; logout clears `current_user_id` | Verified |
| 4 | Request creation & approval | Create request as donor → sign in as admin → approve | Appears in Admin pending queue; upon approval becomes active and notifies matching donors | Verified |
| 5 | Two-stage QR verification | Respond to request → view `pending` QR pass → scan at `/verify-donation` | Bags remain unchanged while `pending`; scanning transitions to `completed`, updates bags & `lastDonationDate`, and auto-closes request when full | Verified |
| 6 | Doctor Syndicate ID workflow | Register doctor with ID photo → open `/admin` → inspect zoomable photo → approve | Pending doctor listed in Admin; after approval, doctor gains instant-publish capability | Verified |
| 7 | Profile, Dark Mode & notifications | Edit profile → toggle Dark Mode → delete notification → restart | All updates and theme selection persist across app restarts | Verified |
| 8 | Admin route isolation | Attempt navigating to `/admin` as Guest or Donor | Guest redirected to login; Donor redirected to Home | Verified |

---

## 6. Engineering Challenges & Solutions

1. **Cross-device sync across distributed APKs:** Requests created on one phone did not appear on another with local-only Hive storage. Solved by adding **Supabase PostgreSQL REST** repositories behind the existing abstract repository interfaces, keeping Hive as an offline fallback (`AppDependencies`).
2. **Preventing unverified QR passes from decrementing blood bags:** Generating a QR pass previously counted as a completed donation immediately. Solved with a **two-stage QR workflow** (`pending` pass → hospital live camera scan via `mobile_scanner` → `completed`).
3. **Inaccurate Aswan hospital coordinates & pin drift:** Replaced the offline vector map drawing with live **Google Maps tiles (`flutter_map`)**, verified GPS coordinates for all 6 Aswan hospitals, and corrected marker pin anchor alignment.
4. **R8 Release shrinking stripping MLKit scanner classes:** Debug builds scanned QR codes fine, while Release APKs threw a `NullPointerException`. Solved with custom ProGuard keep rules (`android/app/proguard-rules.pro`) plus safe camera fallback and gallery image QR decoding.
5. **Password security & donor privacy:** Passwords are stored exclusively as salted SHA-256 hashes (`PasswordHasher`), and donor search displays abbreviated names only without exposing personal phone numbers.
6. **Clean theme & Dark Mode consistency:** Eliminated hardcoded colors and fixed dark `textTheme` contrast across screens, persisting theme choice in `settings`.

---

## 7. Known Limitations & Future Work

- **Limitations:**
  - Password recovery OTP runs as an in-app verification flow (not connected to a paid external SMS gateway).
  - Login rate limiting and server-side audit logging are not implemented in this academic release.
  - No background OS push notifications (FCM) when the app is completely terminated.
  - Distribution is currently Android-only (`LifeStream-Aswan-v1.0.0.apk`); iOS `.ipa` builds require macOS and Xcode signing.
- **Future Work:**
  - Connect a production SMS gateway for OTP delivery and Firebase Cloud Messaging (FCM) for background push alerts.
  - Add server-side authentication, login rate limiting, and audit logs.
  - Publish an iOS build via TestFlight.
