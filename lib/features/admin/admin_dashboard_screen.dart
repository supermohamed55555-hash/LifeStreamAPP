
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const Color _primary = Color(0xFFAF101A);
const Color _background = Color(0xFFFCF9F8);
const Color _surface = Colors.white;
const Color _text = Color(0xFF1B1C1C);
const Color _muted = Color(0xFF757575);
const Color _border = Color(0xFFE8E2E1);
const Color _green = Color(0xFF11651D);
const Color _redLight = Color(0xFFFFDAD6);

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Column(
            children: [
              _header(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1050),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _pageTitle(),
                          const SizedBox(height: 16),
                          _statsSection(),
                          const SizedBox(height: 26),
                          _sectionTitle(
                            'طلبات الاستغاثة بانتظار الاعتماد',
                            trailing: '1 طلب فوري',
                            alert: true,
                          ),
                          const SizedBox(height: 12),
                          _emergencyCard(context),
                          const SizedBox(height: 26),
                          _sectionTitle(
                            'طلبات اعتماد الكوادر والمراكز',
                            trailing: '2 بانتظار المراجعة',
                          ),
                          const SizedBox(height: 12),
                          _verificationCard(context),
                          const SizedBox(height: 26),
                          _sectionTitle(
                            'حالة مخزون بنوك دم المحافظة',
                            trailing: 'عرض تفصيلي',
                          ),
                          const SizedBox(height: 12),
                          _inventoryCard(),
                          const SizedBox(height: 26),
                          _sectionTitle('إجراءات الإدارة السريعة'),
                          const SizedBox(height: 12),
                          _quickActions(context),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _bottomNavigation(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _redLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.favorite,
              color: _primary,
              size: 26,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نبض الحياة - أسوان',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'لوحة تحكم الإدارة',
                  style: TextStyle(fontSize: 12, color: _muted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              context.push('/notifications');
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: _text,
            ),
          ),
          const CircleAvatar(
            radius: 19,
            backgroundColor: _redLight,
            child: Icon(Icons.person, color: _primary),
          ),
        ],
      ),
    );
  }

  Widget _pageTitle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'لوحة التحكم والمتابعة الميدانية',
          style: TextStyle(
            color: _primary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Expanded(
              child: Text(
                'مؤشرات بنوك الدم بأسوان',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: _text,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFF0EDED),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'تحديث: منذ 3 دقائق',
                style: TextStyle(fontSize: 10, color: _muted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statsSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 700;
        final cardWidth = wide
            ? (constraints.maxWidth - 36) / 4
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'المتبرعون المسجلون',
                value: '3,420',
                subtitle: '+12% نمو هذا الشهر',
                icon: Icons.groups_outlined,
                color: _green,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'استغاثات نشطة',
                value: '04',
                subtitle: 'حالات حرجة',
                icon: Icons.emergency_outlined,
                color: _primary,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'عجز فصائل حرج',
                value: 'O-   B-',
                subtitle: 'تنبيه بنقص حاد بالرصيد',
                icon: Icons.bloodtype_outlined,
                color: _primary,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                title: 'المنظومة الطبية',
                value: '12',
                subtitle: 'مستشفى ومركز معتمد',
                icon: Icons.local_hospital_outlined,
                color: _green,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 145),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: _muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            value,
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: color == _primary ? _primary : _text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
    String title, {
    String? trailing,
    bool alert = false,
  }) {
    return Row(
      children: [
        if (alert) ...[
          Container(
            width: 9,
            height: 9,
            decoration: const BoxDecoration(
              color: _primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _text,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: alert ? _primary : _muted,
            ),
          ),
      ],
    );
  }

  Widget _emergencyCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 5,
              decoration: const BoxDecoration(
                color: _primary,
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(13),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'مستشفى كوم أمبو المركزي',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _text,
                          ),
                        ),
                        _tag('حالة حرجة', _redLight, _primary),
                      ],
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'قسم الطوارئ والجراحة • 42 كم من أسوان',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: _primary,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: const Text(
                              'A+',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مطلوب: 4 أكياس كرات دم حمراء',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _text,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'السبب: حادث تصادم - نزيف حاد',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 13),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _actionButton(
                          label: 'اعتماد وبث النداء',
                          icon: Icons.campaign_outlined,
                          color: _primary,
                          onPressed: () => _message(
                            context,
                            'هذه معاينة للواجهة. الاعتماد الفعلي يحتاج ربط النظام بالخادم.',
                          ),
                        ),
                        _actionButton(
                          label: 'مراجعة التقرير الطبي',
                          icon: Icons.description_outlined,
                          color: _muted,
                          outlined: true,
                          onPressed: () => _message(
                            context,
                            'لا يوجد تقرير طبي مربوط بالطلب حالياً.',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _verificationCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EDED),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: _primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'د. هاني سليم عبد الرحيم',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _text,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'نقابة الأطباء #84102',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'نائب جراحة العظام • مستشفى دراو المركزي',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
          const SizedBox(height: 8),
          const Text(
            'مرفق كارنيه النقابة وترخيص مزاولة المهنة',
            style: TextStyle(
              fontSize: 11,
              color: _green,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Divider(height: 24, color: _border),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _actionButton(
                label: 'توثيق وتفعيل الصلاحيات',
                icon: Icons.verified_outlined,
                color: _green,
                onPressed: () => _message(
                  context,
                  'واجهة تجريبية: التوثيق الفعلي يحتاج ربط صلاحيات الإدارة.',
                ),
              ),
              _actionButton(
                label: 'رفض',
                icon: Icons.close,
                color: _primary,
                outlined: true,
                onPressed: () => _message(
                  context,
                  'واجهة تجريبية: لم يتم رفض الطلب فعلياً.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inventoryCard() {
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _hospitalInventory(
            name: 'مستشفى أسوان الجامعي',
            location: 'بنك الدم الرئيسي • مدينة أسوان الجديدة',
            status: 'مستقر (78%)',
            statusColor: _green,
            blood: const [
              ['A+', '38 كيس'],
              ['O+', '52 كيس'],
              ['B+', '14 كيس'],
              ['O-', '2 كيس'],
            ],
            warningIndex: 3,
          ),
          const Divider(height: 1, color: _border),
          _hospitalInventory(
            name: 'مستشفى الصداقة التخصصي',
            location: 'حي جنوب • أسوان',
            status: 'متوسط (51%)',
            statusColor: const Color(0xFFB56A12),
            blood: const [
              ['AB+', '11 كيس'],
              ['A-', '6 أكياس'],
              ['B-', '1 كيس'],
              ['O+', '22 كيس'],
            ],
            warningIndex: 2,
          ),
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'بنك دم مستشفى الحميات',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _text,
                        ),
                      ),
                    ),
                    _tag('حرج (29%)', _redLight, _primary),
                  ],
                ),
                const SizedBox(height: 5),
                const Text(
                  'طريق السادات • أسوان',
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0EF),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber, color: _primary, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'بحاجة لسيارة نقل دم تعويضية من البنك الإقليمي المركزي خلال ساعتين',
                          style: TextStyle(
                            fontSize: 11,
                            color: _primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hospitalInventory({
    required String name,
    required String location,
    required String status,
    required Color statusColor,
    required List<List<String>> blood,
    required int warningIndex,
  }) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _text,
                  ),
                ),
              ),
              _tag(status, statusColor.withOpacity(0.12), statusColor),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            location,
            style: const TextStyle(fontSize: 11, color: _muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(blood.length, (index) {
              final warning = index == warningIndex;
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(
                    left: index == 0 ? 0 : 5,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 3,
                  ),
                  decoration: BoxDecoration(
                    color: warning
                        ? const Color(0xFFFFF0EF)
                        : _background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: warning ? _redLight : _border,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        blood[index][0],
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: warning ? _primary : _text,
                        ),
                      ),
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          blood[index][1],
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: warning ? _primary : _green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _quickActions(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => _message(
              context,
              'واجهة تجريبية: بث التنبيه يحتاج ربط خدمة الإشعارات.',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.campaign_outlined),
            label: const Text(
              'بث تنبيه طوارئ عام لكافة متبرعي أسوان',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _message(
              context,
              'تصدير PDF وExcel غير مربوط حالياً.',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: _primary,
              side: const BorderSide(color: _primary),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.download_outlined),
            label: const Text(
              'تصدير تقرير التبرعات والمخزون الشهري (PDF / Excel)',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    bool outlined = false,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: outlined ? Colors.white : color,
        foregroundColor: outlined ? color : Colors.white,
        side: BorderSide(
          color: outlined ? color.withOpacity(0.5) : color,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        shape: const StadiumBorder(),
      ),
      icon: Icon(icon, size: 17),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _tag(String label, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }

  Widget _bottomNavigation(BuildContext context) {
    final items = [
      [Icons.home_outlined, 'الرئيسية', '/home'],
      [Icons.search, 'البحث', '/search'],
      [Icons.map_outlined, 'الخريطة', '/map'],
      [Icons.assignment_outlined, 'الطلبات', '/requests'],
      [Icons.person_outline, 'حسابي', '/profile'],
    ];

    return Container(
      height: 66,
      decoration: const BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: items.map((item) {
          final active = item[1] == 'الطلبات';
          return InkWell(
            onTap: () => context.go(item[2] as String),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item[0] as IconData,
                    size: 22,
                    color: active ? _primary : _muted,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item[1] as String,
                    style: TextStyle(
                      fontSize: 10,
                      color: active ? _primary : _muted,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _border),
    );
  }
}
