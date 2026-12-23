# 👨‍💻 شرح كود محمد (شاشة الخريطة وشاشة الحساب الشخصي)

إليك الشرح التفصيلي لأسطر الكود في الجزأين اللذين قمت بتطويرهما، لكي تستطيع شرحهما للدكتور بكل ثقة تفصيلاً وسؤالاً بسؤال.

---

## 1. شاشة خريطة الطوارئ (`MapScreen`)
**الملف:** [map_screen.dart](file:///C:/Users/EL-YaMaMa/Desktop/lifestream/lib/features/map/map_screen.dart)

### أ) فكرة العمل (Concept):
* التطبيق مصمم ليعمل في **حالات الطوارئ بأسوان**، لذلك قمنا بتصميم خريطة متجهة تعتمد على رسم هندسي (`CustomPainter`) لنهر النيل وطريق السادات وموقع المستشفيات دون الحاجة الماسة لتحميل صور خريطة من الإنترنت (تجنباً لمشاكل انقطاع الإنترنت أو بطئه في الطوارئ).

### ب) تفصيل الكود (Code Breakdown):
1. **الـ State Management & Search:**
   - تستخدم `StatefulWidget` لإدارة حالة المستشفى المحدد (`_selectedHospital`) وحالة البحث وفلاتر الفصائل (`_selectedFilter`).
   - مستخدم `Provider.of<MockDataService>(context)` لجلب قائمة المستشفيات (`hospitals`) من السيرفر الوهمي.

2. **الخريطة المتجهة (`AswanMapPainter`):**
   - كلاس فرعي يرث من `CustomPainter`:
     ```dart
     class AswanMapPainter extends CustomPainter {
       @override
       void paint(Canvas canvas, Size size) {
         // رسم مسار نهر النيل بـ QuadraticBezierTo
         // رسم طريق السادات الرئيسي
       }
     }
     ```
   - بيعطِ شكلاً جمالياً جغرافياً لمدينة أسوان ونهر النيل في الخلفية.

3. **العلامات التفاعلية (Interactive Hospital Pins):**
   - الـ Markers متوزعة على الـ Stack عبر `Align`، وعند الضغط على أي علامة مستشفى يتم تحديث `_selectedHospital` وعرض تفاصيله في الـ Bottom Sheet السفلي.

4. **الـ Bottom Sheet السفلي للطوارئ:**
   - يعرض اسم المستشفى، العنوان، المسافة (`distanceKm`)، أزرار **"تواصل مع المستشفى"** (اتصال هاتفي) و **"الاتجاهات عبر الخريطة"** (فتح الاتجاهات).
   - مستخدم حماية كاملة للأزرار (`Flexible` و `FittedBox`) لضمان عدم حدوث أي Overflow على الشاشات الضيقة.

---

## 2. شاشة حسابي والملف الطبي (`ProfileScreen`)
**الملف:** [profile_screen.dart](file:///C:/Users/EL-YaMaMa/Desktop/lifestream/lib/features/profile/profile_screen.dart)

### أ) فكرة العمل (Concept):
* إدارة ملف المتبرع، متابعة إجمالي التبرعات، تفعيل/إلغاء وضع الاستعداد للطوارئ، وعرض سجل التبرعات السابقة وشهادات الشكر الموثقة، مع دعم الوضع الليلي (Dark Mode) وتسجيل الخروج.

### ب) تفصيل الكود (Code Breakdown):
1. **كارت الملف الشخصي (Profile Header Card):**
   - يعرض صورة المتبرع، اسمه (`currentUser.name`)، وفصيلته (`O-`) مع شارة "متبرع موثق" (`verified_rounded`).

2. **سويتش جاهزية الطوارئ (Emergency Availability Switch):**
   - مستخدم `Switch` متصل بـ `mockService.toggleUserAvailability(val)`:
     ```dart
     Switch(
       value: currentUser.isAvailable,
       onChanged: (val) {
         mockService.toggleUserAvailability(val);
       },
     )
     ```
   - يتيح للمتبرع تفعيل استقبال تنبيهات الحالات الحرجة في أسوان فوراً.

3. **كروت الإحصائيات (Key Stats Grid):**
   - شبكة من 3 كروت تعرض: إجمالي التبرعات (6 مرات)، أرواح أُنقذت (18 شخصاً)، وحالة الأهلية الطبية (مؤهل للتبرع).

4. **سجل التبرعات والشهادات الموثقة:**
   - قائمة تعرض عمليات التبرع السابقة في مستشفى أسوان الجامعي ومستشفى الصداقة مع زر "شهادة شكر".

5. **إعدادات الحساب والوضع الليلي:**
   - سويتش الوضع الليلي (`Dark Mode`) متصل بـ `ThemeProvider.toggleTheme(val)` لتغيير الثيم فوراً.
   - زر **تسجيل الخروج (Logout)** الذي يُظهر حوار تأكيد (`AlertDialog`) ثم يوجه المستخدم إلى شاشة الترحيب (`/welcome`).
