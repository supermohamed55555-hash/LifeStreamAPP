// lib/features/search/search_screen.dart
//
// شاشة "البحث عن متبرعين" — route: /search
//
// المعمارية: UI (Screen) <-> DonorsProvider <-> Repository <-> Hive
// الشاشة مبتكلمش الـ Hive أو الـ Repository مباشرة، بس عن طريق الـ Providers.
// مفيش ألوان ولا أحجام خط مكتوبة هنا: كله من الثيم (colorScheme / textTheme).

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/donors_provider.dart';
import '../../providers/load_status.enum.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

const String _kCreateRequestRoute = '/create-request';
const String _kNotificationsRoute = '/notifications';

/// قيمة "بدون فلتر" اللي DonorsProvider.searchDonors بيتجاهلها.
const String _kAll = 'الكل';
const String _kDefaultCity = 'أسوان';

/// الفصائل الثمانية (بيانات مرجعية ثابتة، مش بيانات متبرعين).
const List<String> _kBloodTypes = [
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

/// يخلّي النص LTR جوه جملة RTL عشان "O-" ما تتعكسش وتبان "-O".
String _ltr(String text) => '\u202A$text\u202C';

String _foundTitle(int n) {
  if (n == 1) return 'تم العثور على متبرع متاح!';
  if (n == 2) return 'تم العثور على متبرعين متاحين!';
  if (n <= 10) return 'تم العثور على $n متبرعين متاحين!';
  return 'تم العثور على $n متبرعًا متاحًا!';
}

String _foundBody(int n) {
  if (n == 1) return 'لقد وجدنا متبرعًا واحدًا مطابقًا';
  if (n == 2) return 'لقد وجدنا متبرعين مطابقين';
  if (n <= 10) return 'لقد وجدنا $n متبرعين مطابقين';
  return 'لقد وجدنا $n متبرعًا مطابقًا';
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  static const String routeName = '/search';

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // الاختيارات في الفلتر (لسه ما اتطبقتش لحد الضغط على "ابحث الآن").
  String _draftCity = _kDefaultCity;
  String _draftArea = _kAll;
  String _draftBloodType = 'O-';

  // الفلتر المطبّق فعلياً على النتائج.
  String _appliedCity = _kDefaultCity;
  String _appliedArea = _kAll;
  String _appliedBloodType = 'O-';

  // المتبرعين اللي اتبعتلهم طلب في الجلسة دي (يمنع الطلب المكرر).
  final Set<String> _requestedDonorIds = <String>{};

  List<String> _citiesOf(List<UserModel> donors) {
    final cities = <String>{
      _kDefaultCity,
      ...donors.map((d) => d.city).where((c) => c.isNotEmpty),
    };
    return cities.toList();
  }

  List<String> _areasOf(List<UserModel> donors, String city) {
    final areas = <String>{
      ...donors
          .where((d) => d.city == city)
          .map((d) => d.area)
          .where((a) => a.isNotEmpty),
    };
    return [_kAll, ...areas];
  }

  void _onSearch(String city, String area) {
    setState(() {
      _draftCity = city;
      _draftArea = area;
      _appliedCity = city;
      _appliedArea = area;
      _appliedBloodType = _draftBloodType;
    });
  }

  void _showSnack(ScaffoldMessengerState messenger, String message) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _onRequestDonation(UserModel donor) async {
    final messenger = ScaffoldMessenger.of(context);
    final donorsProvider = context.read<DonorsProvider>();
    final me = context.read<AuthProvider>().currentUser;

    // المستخدم ممكن يكون زائر.
    if (me == null) {
      _showSnack(messenger, 'سجّل دخولك أولاً لتتمكن من طلب التبرع.');
      return;
    }
    if (me.id == donor.id) {
      _showSnack(messenger, 'لا يمكنك إرسال طلب تبرع لنفسك.');
      return;
    }
    if (_requestedDonorIds.contains(donor.id)) {
      _showSnack(messenger, 'تم إرسال طلب لهذا المتبرع بالفعل.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد طلب التبرع'),
        content: Text(
          'هل تريد إرسال طلب تبرع بفصيلة ${_ltr(donor.bloodType)} '
              'إلى ${donorsProvider.getPrivacyName(donor.name)}؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد الطلب'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = await donorsProvider.requestDonation(
      donorId: donor.id,
      requesterName: me.name,
    );
    if (!mounted) return;

    if (ok) {
      setState(() => _requestedDonorIds.add(donor.id));
      _showSnack(messenger, 'تم إرسال طلب التبرع بنجاح.');
    } else {
      _showSnack(
        messenger,
        donorsProvider.errorMessage ?? 'تعذّر إرسال الطلب، حاول مرة أخرى.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DonorsProvider>();

    final cities = _citiesOf(provider.donors);
    final city = cities.contains(_draftCity) ? _draftCity : cities.first;
    final areas = _areasOf(provider.donors, city);
    final area = areas.contains(_draftArea) ? _draftArea : _kAll;

    final isData = provider.status == LoadStatus.data;
    final visible = isData
        ? provider.searchDonors(
      bloodType: _appliedBloodType,
      city: _appliedCity,
      area: _appliedArea,
    )
        : <UserModel>[];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                _SearchHeader(
                  onBellTap: () => context.push(_kNotificationsRoute),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: provider.reload,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: visible.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _buildTopSection(
                            provider: provider,
                            visible: visible,
                            cities: cities,
                            city: city,
                            areas: areas,
                            area: area,
                          );
                        }
                        final donor = visible[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _DonorCard(
                            donor: donor,
                            displayName: provider.getPrivacyName(donor.name),
                            alreadyRequested:
                            _requestedDonorIds.contains(donor.id),
                            onRequest: () => _onRequestDonation(donor),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopSection({
    required DonorsProvider provider,
    required List<UserModel> visible,
    required List<String> cities,
    required String city,
    required List<String> areas,
    required String area,
  }) {
    final status = provider.status;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        _buildIntro(),
        const SizedBox(height: 24),
        _buildFilterCard(
          cities: cities,
          city: city,
          areas: areas,
          area: area,
          canSearch: status != LoadStatus.loading,
        ),
        const SizedBox(height: 16),
        if (status == LoadStatus.loading)
          const SizedBox(
            height: 240,
            child: LoadingView(message: 'جاري تحميل المتبرعين...'),
          )
        else if (status == LoadStatus.error)
          SizedBox(
            height: 260,
            child: ErrorView(
              message: provider.errorMessage ?? 'حدث خطأ ما',
              onRetry: () => provider.reload(),
            ),
          )
        else ...[
            if (visible.isNotEmpty) ...[
              _buildResultBanner(visible.length),
              const SizedBox(height: 12),
            ],
            _buildPrivacyCard(),
            const SizedBox(height: 24),
            _buildListHeader(),
            const SizedBox(height: 12),
            if (visible.isEmpty)
              const SizedBox(
                height: 240,
                child: EmptyView(
                  message: 'لا يوجد متبرعون مطابقون حالياً',
                  icon: Icons.search_off_rounded,
                ),
              ),
          ],
      ],
    );
  }

  Widget _buildIntro() {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.volunteer_activism, color: cs.primary, size: 20),
            const SizedBox(width: 6),
            Text(
              'شبكة المتطوعين',
              style: tt.labelLarge?.copyWith(color: cs.primary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('ابحث عن منقذ حياة', style: tt.headlineLarge),
        const SizedBox(height: 6),
        Text(
          'ابحث عن المتبرعين المتطوعين في منطقتك بأسوان بسهولة وسرعة.',
          style: tt.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildFilterCard({
    required List<String> cities,
    required String city,
    required List<String> areas,
    required String area,
    required bool canSearch,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LabeledDropdown(
              label: 'المحافظة / المدينة',
              icon: Icons.location_city_rounded,
              value: city,
              items: cities,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _draftCity = value;
                  _draftArea = _kAll;
                });
              },
            ),
            const SizedBox(height: 16),
            _LabeledDropdown(
              label: 'المنطقة / الحي السكني',
              icon: Icons.near_me_outlined,
              value: area,
              items: areas,
              onChanged: (value) {
                if (value == null) return;
                setState(() => _draftArea = value);
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text('فصيلة الدم المطلوبة', style: tt.labelLarge),
                ),
                Text(
                  '${_ltr(_draftBloodType)} محددة حالياً',
                  style: tt.labelMedium?.copyWith(color: cs.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.8,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: _kBloodTypes
                  .map(
                    (type) => _BloodTypeChip(
                  label: type,
                  selected: type == _draftBloodType,
                  onTap: () => setState(() => _draftBloodType = type),
                ),
              )
                  .toList(),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: canSearch ? () => _onSearch(city, area) : null,
              icon: const Icon(Icons.search_rounded),
              label: const Text('ابحث الآن'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultBanner(int count) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final place = _appliedArea == _kAll
        ? 'محافظة $_appliedCity'
        : '$_appliedArea، $_appliedCity';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_rounded, color: cs.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _foundTitle(count),
                  style: tt.titleMedium?.copyWith(color: cs.onPrimaryContainer),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_foundBody(count)} لفصيلة ${_ltr(_appliedBloodType)} '
                      'في $place.',
                  style: tt.bodyMedium?.copyWith(color: cs.onPrimaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyCard() {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, color: cs.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'لأسباب تتعلق بالخصوصية، يتم الاحتفاظ بتفاصيل المتبرع آمنة. '
                        'يرجى نشر طلب لإخطارهم فوراً.',
                    style: tt.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: cs.outline),
          InkWell(
            onTap: () => context.push(_kCreateRequestRoute),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.campaign_outlined, color: cs.primary, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'نشر طلب استغاثة',
                    style: tt.labelLarge?.copyWith(color: cs.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListHeader() {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text('المتبرعون الجاهزون بالقرب منك', style: tt.titleLarge),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('تم التحقق طبياً', style: tt.labelMedium),
        ),
      ],
    );
  }
}

// ───────────────────────────────────────────────────────────────────────────
// Widgets خاصة بالشاشة (كلها من الثيم)
// ───────────────────────────────────────────────────────────────────────────

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({required this.onBellTap});

  final VoidCallback onBellTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(bottom: BorderSide(color: cs.outline)),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_outlined, color: cs.primary, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نبض الحياة - أسوان',
                  style: tt.titleLarge?.copyWith(color: cs.primary),
                ),
                Text('شبكة التبرع المركزية', style: tt.labelSmall),
              ],
            ),
          ),
          IconButton(
            onPressed: onBellTap,
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
    );
  }
}

class _LabeledDropdown extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: tt.labelLarge),
        const SizedBox(height: 8),
        InputDecorator(
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: cs.primary),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              isDense: true,
              style: tt.titleMedium,
              dropdownColor: cs.surface,
              borderRadius: BorderRadius.circular(12),
              items: items
                  .map(
                    (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item),
                ),
              )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// شريحة اختيار فصيلة الدم (قابلة للتحديد).
class _BloodTypeChip extends StatelessWidget {
  const _BloodTypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final foreground = selected ? cs.onPrimary : cs.onSurface;

    return Material(
      color: selected ? cs.primary : cs.surface,
      clipBehavior: Clip.antiAlias,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? cs.primary : cs.outline),
      ),
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 16, color: foreground),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                textDirection: TextDirection.ltr,
                style: tt.titleMedium?.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonorCard extends StatelessWidget {
  const _DonorCard({
    required this.donor,
    required this.displayName,
    required this.alreadyRequested,
    required this.onRequest,
  });

  final UserModel donor;

  /// الاسم المختصر (خصوصية): بيجي من DonorsProvider.getPrivacyName.
  final String displayName;
  final bool alreadyRequested;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final trimmed = donor.name.trim();
    final initial = trimmed.isEmpty ? '؟' : trimmed.substring(0, 1);
    final lastDonation = donor.lastDonationDate.isEmpty
        ? 'لم يتبرع من قبل'
        : 'آخر تبرع: ${donor.lastDonationDate}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: cs.surfaceContainerHighest,
                      child: Text(initial, style: tt.titleMedium),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'المتبرع: $displayName',
                                style: tt.titleMedium,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'فصيلة ${_ltr(donor.bloodType)}',
                                  style: tt.labelMedium?.copyWith(
                                    color: cs.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 15,
                                color: cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${donor.area}، ${donor.city}',
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: cs.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text('متاح الآن', style: tt.labelMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                Divider(height: 24, color: cs.outline),
                Row(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(lastDonation, style: tt.labelMedium)),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: alreadyRequested ? null : onRequest,
                      icon: Icon(
                        alreadyRequested
                            ? Icons.check_rounded
                            : Icons.send_rounded,
                        size: 16,
                      ),
                      label: Text(alreadyRequested ? 'تم الإرسال' : 'طلب تبرع'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 4, color: cs.primary),
          ),
        ],
      ),
    );
  }
}
