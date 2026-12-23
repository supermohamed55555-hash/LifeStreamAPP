# Report Section 1.2: Backend & Data Design (Admin Dashboard)

## 1. Data Source Selection and Rationale

LifeStream uses **Hive (`hive_flutter`)** as its local persistence engine, initialized in `lib/data/local/hive_init.dart` (`HiveInit.init()`), with cryptographic password hashing via `crypto` (SHA-256 + per-user salt).

### Why Hive Was Selected
- **Offline-first reliability:** Emergency blood coordination in Aswan requires fast, reliable access to requests, donor availability, and hospital inventory even without an active internet connection.
- **Zero external backend dependency for local/academic deployment:** Hive runs natively on Android, iOS, Web, and Desktop without requiring external cloud credentials or network setup.
- **Structured JSON-backed Box storage:** Each domain entity is stored in a dedicated `Box<String>` (serialized via `jsonEncode` / `jsonDecode` with strongly typed `Model.toMap()` and `Model.fromMap()` methods), keeping schemas explicit and easy to migrate to a remote backend (e.g., Firestore or REST API) behind the Repository layer without changing UI or Provider code.
- **Pre-seeded realistic dataset:** `SeedData.seedIfNeeded()` populates initial Aswan hospitals, donor/admin/staff accounts, blood requests, donations, and notifications on first launch (tracked by `seeded_v1` in `settings` box).

---

## 2. Database Structure and Collections (Hive Boxes)

`HiveInit` opens six Hive boxes at application startup:

| Box Name | Hive Type | Purpose |
|---|---|---|
| `users` | `Box<String>` | Stores registered donors, administrators, and medical staff/center accounts as JSON strings keyed by `user.id`. |
| `hospitals` | `Box<String>` | Stores verified hospitals and blood banks in Aswan, including location, working hours, and per-blood-type unit inventory (`stock`). |
| `blood_requests` | `Box<String>` | Stores emergency blood requests across lifecycle states (`pending`, `active`, `rejected`, `closed`). |
| `donations` | `Box<String>` | Stores donor responses/pledges and verification codes (`ASW-DONOR-XXXX`) linked to requests and donors. |
| `notifications` | `Box<String>` | Stores targeted alerts (`criticalRequest`, `thanks`, `medicalUpdate`, `fieldCampaign`, `general`) and admin broadcasts. |
| `settings` | `Box<dynamic>` | Stores app-level state such as `seeded_v1` (seed guard), `onboarding_seen`, and `current_user_id` (active session). |

---

## 3. Main Entities and Relationships

```text
UserModel (users)
  ├── 1:N ──▶ BloodRequestModel (blood_requests.createdBy)
  ├── 1:N ──▶ DonationModel (donations.donorId)
  └── 1:N ──▶ NotificationModel (notifications.userId)

HospitalModel (hospitals)
  └── 1:N ──▶ BloodRequestModel (blood_requests.hospitalId)

BloodRequestModel (blood_requests)
  ├── 1:N ──▶ DonationModel (donations.requestId)
  └── 1:N ──▶ NotificationModel (notifications.relatedRequestId)
```

### Relationship Summary
- **Users ↔ Blood Requests:** A user (`createdBy`) submits a blood request, which starts as `pending` (unless created by an admin, where `status` is `active`).
- **Hospitals ↔ Blood Requests:** Each blood request references a hospital via `hospitalId` and `hospitalName`.
- **Blood Requests ↔ Notifications:** When an admin approves a `pending` request, `RequestsProvider.approveRequest()` queries `users` and creates a `criticalRequest` notification in `notifications` for every `donor` whose `bloodType` matches `req.bloodType`. When rejected, a `general` notification is created for `req.createdBy`.
- **Users ↔ Notifications (Broadcasts):** When an admin triggers a general emergency broadcast, `NotificationsProvider.createBroadcast()` iterates over all records in `users` and writes a `general` notification for each user.

---

## 4. Important Fields in Each Collection

### `users` (`UserModel`)
- `id` (`String`): Primary key (e.g., `user_donor_1`, `user_admin_1`, `user_staff_1`).
- `name`, `phone`, `email`: Identity and contact fields.
- `passwordHash`, `passwordSalt`: SHA-256 salted password credentials.
- `role` (`String`): Authorization role (`donor`, `requester`, `admin`).
- `bloodType`, `city`, `area`: Donor matching and geographic filtering fields.
- `isAvailable` (`bool`): Whether the donor is currently available for emergencies.
- `isVerified` (`bool`): Account verification flag (updated to `true` upon staff approval).
- `staffApprovalStatus` (`String`): Verification workflow state (`none`, `pending`, `approved`, `rejected`).
- `staffTitle` (`String?`): Optional medical/center role title (e.g., `استشاري بنك الدم`).

### `blood_requests` (`BloodRequestModel`)
- `id` (`String`): Primary key (e.g., `req_1`, `req_3`).
- `hospitalId`, `hospitalName`, `locationAddress`, `distanceKm`: Hospital and location metadata.
- `patientName`, `doctorName`, `patientRoom`, `contactPhone`, `notes`: Clinical and contact details.
- `bloodType` (`String`): Requested blood group (used to match donors on approval).
- `unitsNeeded`, `unitsCollected` (`int`): Demand and fulfillment progress.
- `urgencyLevel` (`String`): Priority level.
- `status` (`String`): Request lifecycle status (`pending`, `active`, `rejected`, `closed`).
- `isFulfilled` (`bool`): Fulfillment flag.
- `createdBy` (`String`): `userId` of the creator.
- `createdAt`, `deadline` (`String`): Timestamps.

### `hospitals` (`HospitalModel`)
- `id`, `name`, `address`, `phone`, `workingHours`: Hospital profile.
- `latitude`, `longitude`, `distanceKm`: Geospatial coordinates.
- `stock` (`Map<String, int>`): Available blood bag counts per blood type (e.g., `{'O-': 2, 'B+': 14, 'O+': 52, 'A+': 38}`).
- `stockStatusLabel` (`String`): Summary status label (`مستقر`, `متوسط`, `حرج`).
- `stockPercent` (`int`): Overall stock percentage.
- `urgentBloodTypes` (`List<String>`), `requiredUnits` (`int`): Urgent needs.

### `notifications` (`NotificationModel`)
- `id` (`String`): Primary key.
- `userId` (`String`): Target user ID (or empty string for global fallback).
- `title`, `body`, `timestamp`: Display content.
- `type` (`String`): `criticalRequest`, `thanks`, `medicalUpdate`, `fieldCampaign`, or `general`.
- `isRead` (`bool`): Read status.
- `relatedRequestId`, `hospitalName`, `distanceText`: Optional contextual metadata.

### `donations` (`DonationModel`)
- `id`, `requestId`, `donorId`, `status` (`pending`, `confirmed`, `cancelled`, `completed`), `verificationCode`, `createdAt`.

### `settings`
- `seeded_v1` (`bool`): Prevents re-seeding after initial setup.
- `onboarding_seen` (`bool`): Tracks onboarding completion.
- `current_user_id` (`String?`): Persists the currently authenticated user session.

---

## 5. Operations Performed by the Admin Dashboard

Implemented in `lib/features/admin/admin_dashboard_screen.dart`:

1. **Admin Authorization & Session Guard:**
   - Watches `AuthProvider` (`status`, `isLoggedIn`, `isAdmin`, `currentUser`).
   - Redirects unauthenticated users to `/login-register?tab=login` and authenticated non-admin users (`role != 'admin'`) to `/home`.
   - Supports admin logout via `AuthProvider.logout()`.

2. **Real-Time Dashboard Statistics:**
   - **Active Emergency Requests:** Computed from `RequestsProvider.activeRequests().length` (with pending count from `RequestsProvider.pendingRequests.length`).
   - **Available Registered Donors:** Computed from `DonorsProvider.donors.length` (users with `role == 'donor'` and `isAvailable == true`).
   - **Blood Shortages:** Computed from `HospitalsProvider.hospitals` by scanning every hospital's `stock` map for entries with `units <= 3`.
   - **Hospitals & Centers Count:** Computed from `HospitalsProvider.hospitals.length`.

3. **Emergency Requests Management:**
   - Lists `RequestsProvider.pendingRequests` (`status == 'pending'`).
   - **Approve (`اعتماد وبث النداء`):** Calls `RequestsProvider.approveRequest(id)`, updating `status` from `pending` to `active` in `blood_requests` and creating `criticalRequest` notifications in `notifications` for donors with matching `bloodType`.
   - **Reject (`رفض الطلب`):** Calls `RequestsProvider.rejectRequest(id)`, updating `status` to `rejected` and notifying `createdBy`.
   - Reloads `RequestsProvider` and `NotificationsProvider` after each operation and shows success/error feedback.

4. **Staff & Center Verification:**
   - Lists `StaffProvider.pendingStaff` (`staffApprovalStatus == 'pending'`).
   - **Approve (`توثيق وتفعيل الصلاحيات`):** Calls `StaffProvider.approveStaff(userId)` which updates `staffApprovalStatus = 'approved'` and `isVerified = true` in `users`.
   - **Reject (`رفض`):** Calls `StaffProvider.rejectStaff(userId)` which updates `staffApprovalStatus = 'rejected'` in `users`.
   - Reloads `StaffProvider` and `DonorsProvider` after each operation and displays feedback.

5. **Hospital Blood Inventory Monitoring:**
   - Displays `HospitalsProvider.hospitals` using `ListView.separated` and `HospitalInventoryCard`.
   - Renders each blood type and unit count from `hospital.stock` with clear shortage indicators when `units <= 3` (`نفد (0)` / `عجز تام` or `نقص حرج`) and moderate indicators when `units <= 8`.

6. **General Emergency Broadcast:**
   - Opens a confirmation `AlertDialog` with editable title and body fields.
   - Prevents duplicate submissions with an `_isBroadcasting` lock.
   - Calls `NotificationsProvider.createBroadcast(title, body)` to persist a `general` notification for every user in `users` inside the `notifications` box.

---

## 6. Layer Communication Flow (`UI → Provider → Repository → Data Source`)

The Admin Dashboard strictly follows the 4-layer architecture and never accesses Hive or Repositories directly:

```text
AdminDashboardScreen (UI)
   │  context.watch<...>() / context.read<...>()
   ▼
Providers (ChangeNotifier)
   ├── AuthProvider          ──▶ UserRepository
   ├── RequestsProvider      ──▶ RequestRepository, UserRepository, NotificationRepository
   ├── StaffProvider         ──▶ UserRepository
   ├── HospitalsProvider     ──▶ HospitalRepository
   ├── DonorsProvider        ──▶ UserRepository, NotificationRepository
   └── NotificationsProvider ──▶ NotificationRepository, UserRepository
   │
   ▼
Repositories (JSON serialization + domain CRUD)
   │  Hive.box<String>(HiveInit.<boxName>)
   ▼
Hive Local Storage (Data Source)
```

- **UI Layer (`AdminDashboardScreen`):** Subscribes to `LoadStatus` (`loading`, `data`, `empty`, `error`) from each Provider, renders `LoadingView`, `EmptyView`, or `ErrorView` with retry callbacks (`reload()`), and triggers Provider actions on user interaction.
- **Provider Layer:** Manages in-memory lists, `LoadStatus`, and `errorMessage`, coordinates multi-repository workflows (such as approving a request and notifying matching donors), and calls `notifyListeners()`.
- **Repository Layer:** Encapsulates Hive box reads/writes and JSON serialization/deserialization (`toMap` / `fromMap`).
- **Data Source Layer (`HiveInit` & `SeedData`):** Initializes local Hive boxes and seeds initial data.
