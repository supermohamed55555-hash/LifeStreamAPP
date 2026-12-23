# 📚 دليل البيانات الأساسية للفريق (Team Data Foundation Guide)

أهلاً بكم يا شباب! لقد قمت بإنشاء **الطبقة الأساسية للبيانات (Data Foundation Layer)** التي تعتمد على تخزين محلي حقيقي وآمن باستخدام **Hive**، مع بنية برمجية معمارية قوية تربط واجهات الستريت (UI) بالبيانات الفعلية.

---

## 1. المعمارية المتبعة (4-Line Architecture)
> **UI (Screen) ➔ Provider (ChangeNotifier) ➔ Repository ➔ Hive Local Storage**
* **القاعدة الذهبية:** الشاشات (Screens) لا تتعامل أبداً مع الـ Hive أو الـ Repositories مباشرة، بل تتعامل فقط مع الـ **Providers** عبر `context.watch` أو `context.read`.

---

## 2. كيفية استخدام الـ Provider في شاشتك (مثال عملي)
```dart
class MyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // 1. مراقبة الـ Provider
    final reqsProvider = context.watch<RequestsProvider>();

    // 2. التعامل مع حالات التحميل (LoadStatus)
    if (reqsProvider.status == LoadStatus.loading) {
      return const LoadingView(message: 'جاري تحميل البيانات...');
    }
    if (reqsProvider.status == LoadStatus.error) {
      return ErrorView(message: reqsProvider.errorMessage ?? 'حدث خطأ ما', onRetry: () => reqsProvider.reload());
    }
    if (reqsProvider.status == LoadStatus.empty) {
      return const EmptyView(message: 'لا توجد طلبات دم حالياً', icon: Icons.inbox_rounded);
    }

    // 3. عرض البيانات الحقيقية
    final requests = reqsProvider.requests;
    return ListView.builder(
      itemCount: requests.length,
      itemBuilder: (ctx, i) => ListTile(title: Text(requests[i].hospitalName)),
    );
  }
}
```

---

## 3. غشاش (Cheat Sheet) لكل أعضاء الفريق (شاشاتكم والـ Providers المطلوبة):

* **يسرا (Welcome & Splash):**
  - استدعاء: `context.read<AuthProvider>().onboardingSeen` أو `setOnboardingSeen(true)`.
* **شروق (Auth / تسجيل الدخول والإنشاء):**
  - `context.read<AuthProvider>().login(phone, password)`
  - `context.read<AuthProvider>().register(...)`
  - `context.read<AuthProvider>().currentUser`
* **ناتلي (Home / الرئيسية):**
  - `context.watch<RequestsProvider>().activeRequests()`
  - `context.watch<RequestsProvider>().homeStats`
  - `context.watch<HospitalsProvider>().hospitals`
* **منه (Search / البحث عن متبرعين):**
  - `context.watch<DonorsProvider>().searchDonors(bloodType: ..., city: ...)`
  - `context.read<DonorsProvider>().requestDonation(donorId: ..., requesterName: ...)`
* **فوزي (Compatibility / دليل التوافق):**
  - قراءة مباشرة من `CompatibilityData.bloodCompatibility` و `CompatibilityData.canDonate(donor, recipient)`.
* **كيرلس (Create Request / إنشاء طلب):**
  - `context.read<RequestsProvider>().createRequest(...)`
* **حمدي (Request Details & QR / تفاصيل الطلب و الـ QR):**
  - `context.watch<RequestsProvider>().requestById(requestId)`
  - `context.read<DonationsProvider>().respondToRequest(requestId: ..., donorId: ...)`
  - `context.read<DonationsProvider>().myStats(userId)`
* **ناهد (Notifications / الإشعارات):**
  - `context.watch<NotificationsProvider>().notificationsForCurrentUser(userId)`
  - `context.read<NotificationsProvider>().markRead(id, true)`
  - `context.read<NotificationsProvider>().markAllRead(userId)`
* **مارك / الفريق (Admin Dashboard / لوحة الأدمن):**
  - `context.watch<RequestsProvider>().pendingRequests`
  - `context.read<RequestsProvider>().approveRequest(id)`
  - `context.read<RequestsProvider>().rejectRequest(id)`
  - `context.watch<StaffProvider>().pendingStaff`
  - `context.read<StaffProvider>().approveStaff(id)`

---

## 4. حسابات تجريبية للاختبار (Demo Accounts):
* **متبرع تجريبي:** الهاتف `01012345678` | كلمة المرور `12345678` (فصيلة O-)
* **الأدمن:** الهاتف `01000000000` | كلمة المرور `admin1234`
* **كادر طبي معلق:** الهاتف `01111111111` | كلمة المرور `staff1234`

---

## 5. قواعد هامة جداً للفريق:
1. **لا تقم بتعديل الملفات المشتركة** (`core/`, `widgets/`, `models/`, `repositories/`, `providers/`). لو احتجت دالة جديدة اطلبها من محمد (قائد الفريق).
2. **كيفية سحب التحديثات في برانشك:**
   `git fetch origin`
   `git merge origin/main` (أو `git merge origin/feature/data-foundation`)

---
بالتوفيق يا شباب، جاهزون للإنطلاق نحو التسليم النهائي يوم الجمعة! 🚀
