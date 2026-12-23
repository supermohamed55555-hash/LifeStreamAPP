import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/blood_request_model.dart';
import '../../models/hospital_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/hospitals_provider.dart';
import '../../providers/load_status.enum.dart';
import '../../providers/requests_provider.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

enum _UrgencyOption {
  critical(
    label: 'حرج جداً (طوارئ وعناية مركزة)',
    subtitle: 'الاحتياج خلال أقل من 3 ساعات',
    modelValue: 'حرجة جداً (طوارئ وعناية مركزة)',
  ),
  urgent24h(
    label: 'عاجل خلال 24 ساعة',
    subtitle: 'حالات العمليات الطارئة ونقل الدم الدوري',
    modelValue: 'عاجل خلال 24 ساعة',
  ),
  scheduled(
    label: 'عملية مجدولة',
    subtitle: 'توفير رصيد مسبق قبل موعد الجراحة',
    modelValue: 'عملية مجدولة',
  );

  final String label;
  final String subtitle;
  final String modelValue;

  const _UrgencyOption({
    required this.label,
    required this.subtitle,
    required this.modelValue,
  });
}

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  HospitalModel? _selectedHospital;
  String _selectedBloodType = 'O-';
  int _unitsCount = 3;
  _UrgencyOption _selectedUrgency = _UrgencyOption.critical;
  bool _isMedicallyConfirmed = true;
  bool _showHospitalError = false;
  bool _showConfirmationError = false;
  bool _isSubmitting = false;

  static const int _minUnits = 1;
  static const int _maxUnits = 6;

  static const Map<String, String> _bloodTypeNotes = {
    'A+': 'فصيلة A+ شائعة ومطلوبة لعمليات الجراحة والطوارئ',
    'A-': 'فصيلة A- نادرة نسبياً ومهمة لحالات الطوارئ والأورام',
    'B+': 'فصيلة B+ مطلوبة في حالات الجراحة ونقل الدم الدوري',
    'B-': 'فصيلة B- نادرة وتتطلب سرعة التنسيق مع المتبرعين',
    'AB+': 'فصيلة AB+ تستقبل من جميع الفصائل ومطلوبة للبلازما',
    'AB-': 'فصيلة AB- من أندر الفصائل في بنوك الدم',
    'O+': 'فصيلة O+ الأكثر طلباً وتُستخدم لجميع الفصائل الموجبة',
    'O-': 'فصيلة O- نادرة جداً ومانح عام لجميع الحالات الحرجة',
  };

  @override
  void dispose() {
    _contactNameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _unitsLabel(int count) {
    if (count == 1) return 'كيس';
    if (count == 2) return 'كيسان';
    return 'أكياس';
  }

  void _updateUnits(int delta) {
    final next = _unitsCount + delta;
    if (next < _minUnits || next > _maxUnits) return;
    HapticFeedback.selectionClick();
    setState(() => _unitsCount = next);
  }

  Future<void> _openHospitalPicker(List<HospitalModel> hospitals) async {
    final searchController = TextEditingController();
    final picked = await showModalBottomSheet<HospitalModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colorScheme = theme.colorScheme;
        String query = '';

        return StatefulBuilder(
          builder: (context, setModalState) {
            final trimmedQuery = query.trim();
            final filteredHospitals = hospitals
                .where(
                  (h) =>
                      h.name.contains(trimmedQuery) ||
                      h.address.contains(trimmedQuery),
                )
                .toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.68,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.local_hospital_rounded,
                            color: colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'اختر المستشفى أو بنك الدم',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'مستشفيات ومراكز محافظة أسوان المعتمدة',
                                style: theme.textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) => setModalState(() => query = value),
                      decoration: const InputDecoration(
                        hintText: 'ابحث باسم المستشفى أو المدينة...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: filteredHospitals.isEmpty
                        ? Center(
                            child: Text(
                              'لا توجد مستشفيات مطابقة للبحث',
                              style: theme.textTheme.bodyMedium,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            itemCount: filteredHospitals.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final hospital = filteredHospitals[index];
                              final isSelected =
                                  hospital.id == _selectedHospital?.id;
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => Navigator.pop(context, hospital),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colorScheme.primaryContainer
                                            .withAlpha(140)
                                        : colorScheme.surfaceContainerHighest
                                            .withAlpha(110),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? colorScheme.primary
                                          : colorScheme.outline,
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.apartment_rounded,
                                        color: isSelected
                                            ? colorScheme.primary
                                            : theme.textTheme.bodyMedium?.color,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              hospital.name,
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: isSelected
                                                    ? colorScheme.primary
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${hospital.address} • ${hospital.workingHours}',
                                              style: theme.textTheme.labelSmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: colorScheme.primary,
                                          size: 22,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    searchController.dispose();

    if (picked != null && mounted) {
      setState(() {
        _selectedHospital = picked;
        _showHospitalError = false;
      });
    }
  }

  void _showHelpDialog() {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'إرشادات نداء الاستغاثة',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _helpPoint(
                theme,
                'تأكد من اختيار المستشفى الصحيح لتوجيه المتبرعين لبنك الدم التابع.',
              ),
              const SizedBox(height: 8),
              _helpPoint(
                theme,
                'احرص على كتابة رقم هاتف متاح للرد الفوري على المتطوعين.',
              ),
              const SizedBox(height: 8),
              _helpPoint(
                theme,
                'الحد الأقصى في النداء الواحد 6 أكياس لتسريع تغطية الحالة.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('فهمت'),
            ),
          ],
        );
      },
    );
  }

  Widget _helpPoint(ThemeData theme, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Icon(Icons.circle, size: 6, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
          ),
        ),
      ],
    );
  }

  void _showSnackMessage(
    String message, {
    bool isError = false,
    SnackBarAction? action,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? colorScheme.error : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Text(
            message,
            style: theme.textTheme.labelLarge?.copyWith(
              color: isError ? colorScheme.onError : colorScheme.surface,
            ),
          ),
          action: action,
        ),
      );
  }

  Future<void> _handleSubmit(
    AuthProvider authProvider,
    RequestsProvider requestsProvider,
  ) async {
    if (_isSubmitting) return;

    final currentUser = authProvider.currentUser;
    if (currentUser == null) {
      _showSnackMessage(
        'يرجى تسجيل الدخول أولاً لنشر طلب استغاثة',
        action: SnackBarAction(
          label: 'تسجيل الدخول',
          onPressed: () => context.push('/login-register?tab=login'),
        ),
      );
      return;
    }

    final isFormValid = _formKey.currentState?.validate() ?? false;
    final hasHospital = _selectedHospital != null;
    final hasConfirmed = _isMedicallyConfirmed;

    setState(() {
      _showHospitalError = !hasHospital;
      _showConfirmationError = !hasConfirmed;
    });

    if (!hasHospital || !isFormValid || !hasConfirmed) {
      _showSnackMessage(
        !hasHospital
            ? 'يرجى اختيار المستشفى أو المركز الطبي أولاً'
            : !hasConfirmed
                ? 'يرجى تأكيد الإقرار الطبي للمتابعة'
                : 'يرجى استكمال بيانات التواصل المطلوبة بشكل صحيح',
        isError: true,
      );
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _isSubmitting = true);

    bool success = false;
    try {
      success = await requestsProvider.createRequest(
        hospitalId: _selectedHospital!.id,
        hospitalName: _selectedHospital!.name,
        patientName: _contactNameController.text.trim(),
        bloodType: _selectedBloodType,
        unitsNeeded: _unitsCount,
        urgencyLevel: _selectedUrgency.modelValue,
        locationAddress: _selectedHospital!.address,
        contactPhone: _phoneController.text.trim(),
        notes: _notesController.text.trim(),
        createdBy: currentUser.id,
        isAdmin: authProvider.isAdmin,
      );
    } catch (_) {
      success = false;
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!success) {
      _showSnackMessage(
        requestsProvider.errorMessage ?? 'تعذر حفظ طلب الاستغاثة، حاول مرة أخرى',
        isError: true,
      );
      return;
    }

    _showSnackMessage(
      authProvider.isAdmin
          ? 'تم نشر طلب الاستغاثة الفوري بنجاح'
          : 'تم إرسال طلب الاستغاثة بنجاح وهو الآن بانتظار اعتماد الأدمن',
    );
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hospitalsProvider = context.watch<HospitalsProvider>();
    final authProvider = context.watch<AuthProvider>();
    final requestsProvider = context.watch<RequestsProvider>();

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outline,
                width: 0.8,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'رجوع',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'طلب استغاثة دم عاجل',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                'محافظة أسوان والمدن المجاورة',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'إرشادات الطلب',
                    icon: Icon(
                      Icons.help_outline_rounded,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                    onPressed: _showHelpDialog,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _buildBody(
        theme,
        hospitalsProvider,
        authProvider,
        requestsProvider,
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    HospitalsProvider hospitalsProvider,
    AuthProvider authProvider,
    RequestsProvider requestsProvider,
  ) {
    if (hospitalsProvider.status == LoadStatus.loading) {
      return const LoadingView(message: 'جاري تحميل مستشفيات محافظة أسوان...');
    }

    if (hospitalsProvider.status == LoadStatus.error) {
      return ErrorView(
        message: hospitalsProvider.errorMessage ?? 'فشل تحميل قائمة المستشفيات',
        onRetry: hospitalsProvider.reload,
      );
    }

    if (hospitalsProvider.status == LoadStatus.empty) {
      return EmptyView(
        message: 'لا توجد مستشفيات مسجلة حالياً في نطاق أسوان',
        icon: Icons.local_hospital_outlined,
        actionLabel: 'إعادة التحميل',
        onAction: hospitalsProvider.reload,
      );
    }

    final hospitals = hospitalsProvider.hospitals;
    final activeRequests = requestsProvider.activeRequests();

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (authProvider.isGuest) ...[
              _buildGuestNoticeBanner(theme),
              const SizedBox(height: 14),
            ],
            _buildVerifiedAlertBanner(theme),
            const SizedBox(height: 14),
            _buildHospitalCard(theme, hospitals),
            const SizedBox(height: 14),
            _buildBloodTypeCard(theme),
            const SizedBox(height: 14),
            _buildUnitsStepperCard(theme),
            const SizedBox(height: 14),
            _buildUrgencyCard(theme),
            const SizedBox(height: 14),
            _buildContactCard(theme),
            const SizedBox(height: 14),
            _buildNotesCard(theme),
            const SizedBox(height: 14),
            _buildConfirmationCard(theme),
            const SizedBox(height: 18),
            _buildSubmitSection(theme, authProvider, requestsProvider),
            if (activeRequests.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildConcurrentAlertCard(theme, activeRequests.first),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGuestNoticeBanner(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(
            Icons.person_outline_rounded,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أنت تتصفح في وضع الزائر',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'سجّل الدخول لنشر طلب الاستغاثة وربطه بحسابك ومتابعة اعتماده.',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => context.push('/login-register?tab=login'),
            child: const Text('دخول'),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifiedAlertBanner(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withAlpha(isDark ? 150 : 210),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.primary.withAlpha(isDark ? 90 : 45),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.emergency_rounded,
              color: colorScheme.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نداء استغاثة طبي معتمد',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'سيتم إرسال الطلب للمراجعة الطبية وبث إشعار فوري لجميع المتبرعين فور اعتماده.',
                  style: theme.textTheme.labelMedium?.copyWith(
                    height: 1.45,
                    color: colorScheme.onPrimaryContainer.withAlpha(220),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    ThemeData theme, {
    required Widget child,
    Color? borderColor,
  }) {
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor ?? colorScheme.outline,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colorScheme.onSurface.withAlpha(10),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(
    ThemeData theme, {
    required IconData icon,
    required String title,
    String? trailingText,
  }) {
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, color: colorScheme.primary, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (trailingText != null)
          Text(
            trailingText,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }

  Widget _buildHospitalCard(
    ThemeData theme,
    List<HospitalModel> hospitals,
  ) {
    final colorScheme = theme.colorScheme;
    final hasSelection = _selectedHospital != null;

    return _buildSectionCard(
      theme,
      borderColor: _showHospitalError ? colorScheme.error : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.local_hospital_outlined,
            title: 'المستشفى أو المركز الطبي',
            trailingText: 'إلزامي *',
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _isSubmitting ? null : () => _openHospitalPicker(hospitals),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withAlpha(110),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _showHospitalError
                      ? colorScheme.error
                      : (hasSelection
                          ? colorScheme.primary.withAlpha(140)
                          : colorScheme.outline),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.domain_rounded,
                    size: 20,
                    color: hasSelection
                        ? colorScheme.primary
                        : theme.textTheme.bodyMedium?.color,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedHospital?.name ??
                          'اختر المستشفى في نطاق أسوان...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight:
                            hasSelection ? FontWeight.w700 : FontWeight.w500,
                        color: hasSelection
                            ? colorScheme.onSurface
                            : theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ],
              ),
            ),
          ),
          if (_showHospitalError) ...[
            const SizedBox(height: 6),
            Text(
              'يرجى تحديد المستشفى أو المركز الطبي',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.near_me_outlined,
                size: 14,
                color: theme.textTheme.bodyMedium?.color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasSelection
                      ? 'تم ربط الطلب تلقائياً ببنك دم ${_selectedHospital!.name}'
                      : 'يتم تحديد بنك الدم التابع تلقائياً للتنسيق الفوري',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: hasSelection
                        ? colorScheme.primary
                        : theme.textTheme.labelMedium?.color,
                    fontWeight:
                        hasSelection ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBloodTypeCard(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    const firstRow = ['A+', 'A-', 'B+', 'B-'];
    const secondRow = ['AB+', 'AB-', 'O+', 'O-'];

    return _buildSectionCard(
      theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.water_drop_outlined,
            title: 'فصيلة الدم المطلوبة',
            trailingText: 'حدد فصيلة',
          ),
          const SizedBox(height: 14),
          _buildBloodTypeRow(theme, firstRow),
          const SizedBox(height: 10),
          _buildBloodTypeRow(theme, secondRow),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 15,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _bloodTypeNotes[_selectedBloodType] ?? '',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBloodTypeRow(ThemeData theme, List<String> types) {
    return Row(
      children: [
        for (int i = 0; i < types.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _buildBloodTypePill(theme, types[i]),
          ),
        ],
      ],
    );
  }

  Widget _buildBloodTypePill(ThemeData theme, String bloodType) {
    final colorScheme = theme.colorScheme;
    final isSelected = _selectedBloodType == bloodType;
    final bgColor = isSelected
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest.withAlpha(110);
    final borderColor =
        isSelected ? colorScheme.primary : colorScheme.outline;
    final textColor = isSelected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () {
              HapticFeedback.selectionClick();
              setState(() => _selectedBloodType = bloodType);
            },
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderColor,
            width: isSelected ? 1.6 : 1,
          ),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            bloodType,
            style: theme.textTheme.labelLarge?.copyWith(
              color: textColor,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnitsStepperCard(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final canDecrease = !_isSubmitting && _unitsCount > _minUnits;
    final canIncrease = !_isSubmitting && _unitsCount < _maxUnits;

    return _buildSectionCard(
      theme,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.bloodtype_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'عدد الأكياس المطلوبة',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'الحد الأقصى لكل نداء $_maxUnits أكياس',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withAlpha(110),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: colorScheme.outline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _stepperCircleButton(
                  theme,
                  icon: Icons.remove_rounded,
                  enabled: canDecrease,
                  isPrimary: false,
                  onTap: () => _updateUnits(-1),
                ),
                SizedBox(
                  width: 58,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_unitsCount',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        _unitsLabel(_unitsCount),
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                _stepperCircleButton(
                  theme,
                  icon: Icons.add_rounded,
                  enabled: canIncrease,
                  isPrimary: true,
                  onTap: () => _updateUnits(1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepperCircleButton(
    ThemeData theme, {
    required IconData icon,
    required bool enabled,
    required bool isPrimary,
    required VoidCallback onTap,
  }) {
    final colorScheme = theme.colorScheme;
    final bgColor = isPrimary
        ? (enabled ? colorScheme.primary : colorScheme.primary.withAlpha(90))
        : colorScheme.surface;
    final iconColor = isPrimary
        ? colorScheme.onPrimary
        : (enabled ? colorScheme.onSurface : colorScheme.outline);

    return Material(
      color: bgColor,
      shape: CircleBorder(
        side: isPrimary
            ? BorderSide.none
            : BorderSide(color: colorScheme.outline),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }

  Widget _buildUrgencyCard(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return _buildSectionCard(
      theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.speed_rounded,
            title: 'درجة الاستعجال والخطورة',
          ),
          const SizedBox(height: 12),
          _buildUrgencyTile(
            theme,
            option: _UrgencyOption.critical,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'فوري',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.warning_amber_rounded,
                  color: colorScheme.primary,
                  size: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _buildUrgencyTile(
            theme,
            option: _UrgencyOption.urgent24h,
            trailing: Icon(
              Icons.access_time_rounded,
              color: theme.textTheme.bodyMedium?.color,
              size: 20,
            ),
          ),
          const SizedBox(height: 10),
          _buildUrgencyTile(
            theme,
            option: _UrgencyOption.scheduled,
            trailing: Icon(
              Icons.event_available_outlined,
              color: colorScheme.primary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUrgencyTile(
    ThemeData theme, {
    required _UrgencyOption option,
    required Widget trailing,
  }) {
    final colorScheme = theme.colorScheme;
    final isSelected = _selectedUrgency == option;

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () {
              HapticFeedback.selectionClick();
              setState(() => _selectedUrgency = option);
            },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer.withAlpha(130)
              : colorScheme.surfaceContainerHighest.withAlpha(100),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? colorScheme.primary : colorScheme.outline,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            _radioIndicator(theme, isSelected),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isSelected ? colorScheme.onPrimaryContainer : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    option.subtitle,
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }

  Widget _radioIndicator(ThemeData theme, bool isSelected) {
    final colorScheme = theme.colorScheme;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected
              ? colorScheme.primary
              : (theme.textTheme.bodyMedium?.color ?? colorScheme.outline),
          width: isSelected ? 2 : 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: isSelected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }

  Widget _buildContactCard(ThemeData theme) {
    return _buildSectionCard(
      theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.badge_outlined,
            title: 'بيانات التواصل ومسؤول الحالة',
          ),
          const SizedBox(height: 14),
          Text(
            'اسم مسؤول الحالة أو المرافق *',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _contactNameController,
            enabled: !_isSubmitting,
            textInputAction: TextInputAction.next,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'يرجى إدخال اسم مسؤول الحالة أو المرافق';
              }
              return null;
            },
            decoration: const InputDecoration(
              hintText: 'مثال: د. محمود أسواني أو محمد إبراهيم',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'رقم الهاتف المباشر (واتساب ومكالمات) *',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextFormField(
              controller: _phoneController,
              enabled: !_isSubmitting,
              keyboardType: TextInputType.phone,
              textAlign: TextAlign.right,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              validator: (value) {
                final trimmed = value?.trim() ?? '';
                if (trimmed.isEmpty) {
                  return 'يرجى إدخال رقم الهاتف المباشر';
                }
                if (trimmed.length < 11 || !trimmed.startsWith('01')) {
                  return 'أدخل رقم هاتف مصري صحيح مكون من 11 رقماً';
                }
                return null;
              },
              decoration: const InputDecoration(
                hintText: '01012345678',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'يجب أن يكون الهاتف متاحاً لاستقبال مكالمات المتبرعين فوراً',
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard(ThemeData theme) {
    return _buildSectionCard(
      theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            theme,
            icon: Icons.notes_rounded,
            title: 'ملاحظات إضافية أو رقم غرفة العناية (اختياري)',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _notesController,
            enabled: !_isSubmitting,
            minLines: 3,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText:
                  'مثال: الحالة بالعناية المركزة الدور الثاني، مطلوب إحضار بطاقة الرقم القومي والتنسيق مع بنك الدم...',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationCard(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    return InkWell(
      onTap: _isSubmitting
          ? null
          : () {
              HapticFeedback.selectionClick();
              setState(() {
                _isMedicallyConfirmed = !_isMedicallyConfirmed;
                if (_isMedicallyConfirmed) _showConfirmationError = false;
              });
            },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _showConfirmationError
                ? colorScheme.error
                : colorScheme.outline,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: _isMedicallyConfirmed
                    ? colorScheme.primary
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _isMedicallyConfirmed
                      ? colorScheme.primary
                      : (_showConfirmationError
                          ? colorScheme.error
                          : colorScheme.outline),
                  width: 1.5,
                ),
              ),
              child: _isMedicallyConfirmed
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: colorScheme.onPrimary,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'أقر بأن الحالة مسجلة طبياً داخل المستشفى وتحتاج للدم بصورة عاجلة طبقاً لتقارير الأطباء المعالجين.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitSection(
    ThemeData theme,
    AuthProvider authProvider,
    RequestsProvider requestsProvider,
  ) {
    final colorScheme = theme.colorScheme;
    return Column(
      children: [
        Container(
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: _isSubmitting
                ? null
                : [
                    BoxShadow(
                      color: colorScheme.primary.withAlpha(65),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: ElevatedButton(
            onPressed: _isSubmitting
                ? null
                : () => _handleSubmit(authProvider, requestsProvider),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              disabledBackgroundColor: colorScheme.primary.withAlpha(140),
              disabledForegroundColor: colorScheme.onPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: _isSubmitting
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'جاري حفظ ونشر الطلب...',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.podcasts_rounded, size: 22),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'نشر طلب الاستغاثة الفوري',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.onPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: colorScheme.onPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'سيتم إرسال الطلب للمراجعة وإشعار مجتمع متطوعي نبض الحياة في أسوان',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium,
        ),
      ],
    );
  }

  Widget _buildConcurrentAlertCard(
    ThemeData theme,
    BloodRequestModel latestActive,
  ) {
    final colorScheme = theme.colorScheme;
    return InkWell(
      onTap: () => context.push('/request-details/${latestActive.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_active_outlined,
                color: colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نداء متزامن: ${latestActive.hospitalName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'مطلوب ${latestActive.unitsNeeded} ${_unitsLabel(latestActive.unitsNeeded)} فصيلة ${latestActive.bloodType} • ${latestActive.createdAt}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'نشط',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
