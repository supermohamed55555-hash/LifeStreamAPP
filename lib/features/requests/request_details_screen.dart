import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/blood_request_model.dart';
import '../../models/donation_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/donations_provider.dart';
import '../../providers/load_status.enum.dart';
import '../../providers/requests_provider.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class RequestDetailsScreen extends StatefulWidget {
  final String requestId;

  const RequestDetailsScreen({super.key, required this.requestId});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  Timer? _countdownTimer;
  DateTime _now = DateTime.now();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDeadlineLabel(String deadlineRaw) {
    final deadline = DateTime.tryParse(deadlineRaw);
    if (deadline == null) {
      return 'حالة مستمرة';
    }
    final remaining = deadline.toLocal().difference(_now);
    if (remaining.isNegative || remaining.inSeconds <= 0) {
      return 'انتهت المهلة';
    }
    final totalSeconds = remaining.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final minStr = minutes.toString().padLeft(2, '0');
    final secStr = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      final hrStr = hours.toString().padLeft(2, '0');
      return 'متبقي $hrStr:$minStr:$secStr';
    }
    return 'متبقي $minStr:$secStr د';
  }

  String _bloodTypeDescription(String bloodType) {
    if (bloodType.endsWith('-')) {
      return 'سالب عامل ريسوس (Rh-)';
    }
    if (bloodType.endsWith('+')) {
      return 'موجب عامل ريسوس (Rh+)';
    }
    return 'فصيلة دم مطلوبة';
  }

  String _registryCode(String id) {
    return '#ASW-${id.toUpperCase()}';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  DonationModel? _findExistingDonation(
    List<DonationModel> donations,
    String requestId,
    String? donorId,
  ) {
    if (donorId == null || donorId.isEmpty) return null;
    for (final donation in donations) {
      if (donation.requestId == requestId &&
          donation.donorId == donorId &&
          donation.status != 'cancelled') {
        return donation;
      }
    }
    return null;
  }

  Future<void> _handleRespond(
    BloodRequestModel request,
    DonationModel? existingDonation,
  ) async {
    if (_isSubmitting) return;

    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser == null) {
      _showMessage('يرجى تسجيل الدخول أولاً للاستجابة لنداء الاستغاثة');
      context.push('/login-register?tab=login');
      return;
    }

    if (existingDonation != null) {
      context.push('/qr/${existingDonation.id}');
      return;
    }

    setState(() => _isSubmitting = true);
    final donationsProvider = context.read<DonationsProvider>();
    final requestsProvider = context.read<RequestsProvider>();

    final success = await donationsProvider.respondToRequest(
      requestId: request.id,
      donorId: currentUser.id,
    );

    if (!mounted) return;

    if (!success) {
      setState(() => _isSubmitting = false);
      _showMessage(
        donationsProvider.errorMessage ??
            'تعذر تسجيل الاستجابة، يرجى المحاولة مرة أخرى',
      );
      return;
    }

    await requestsProvider.reload();
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    final createdDonation = _findExistingDonation(
      donationsProvider.donations,
      request.id,
      currentUser.id,
    );

    if (createdDonation != null) {
      context.push('/qr/${createdDonation.id}');
    } else {
      context.push('/qr/${request.id}');
    }
  }

  Future<void> _reloadAll() async {
    await Future.wait([
      context.read<RequestsProvider>().reload(),
      context.read<DonationsProvider>().reload(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final requestsProvider = context.watch<RequestsProvider>();
    final donationsProvider = context.watch<DonationsProvider>();
    final authProvider = context.watch<AuthProvider>();

    final request = requestsProvider.requestById(widget.requestId);
    final isUnavailable = request == null ||
        request.status == 'closed' ||
        request.status == 'rejected';

    final confirmedCount = request == null
        ? 0
        : donationsProvider.donations
            .where((d) => d.requestId == request.id && d.status != 'cancelled')
            .length;

    final existingDonation = request == null
        ? null
        : _findExistingDonation(
            donationsProvider.donations,
            request.id,
            authProvider.currentUser?.id,
          );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: theme.colorScheme.primary,
          ),
          tooltip: 'رجوع',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: const Text('تفاصيل حالة الاستغاثة'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.share_outlined,
              color: theme.colorScheme.primary,
            ),
            tooltip: 'مشاركة الاستغاثة',
            onPressed: request == null
                ? null
                : () async {
                    final shareText =
                        'نداء استغاثة عاجل لفصيلة ${request.bloodType} في ${request.hospitalName} - رقم الطلب: ${_registryCode(request.id)}';
                    await Clipboard.setData(ClipboardData(text: shareText));
                    if (!mounted) return;
                    _showMessage(
                      'تم نسخ رابط نداء الاستغاثة في ${request.hospitalName} للمشاركة',
                    );
                  },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _buildBody(
        context,
        theme,
        isDark,
        requestsProvider,
        donationsProvider,
        request,
        isUnavailable,
        confirmedCount,
        existingDonation,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RequestsProvider requestsProvider,
    DonationsProvider donationsProvider,
    BloodRequestModel? request,
    bool isUnavailable,
    int confirmedCount,
    DonationModel? existingDonation,
  ) {
    if (requestsProvider.status == LoadStatus.loading ||
        donationsProvider.status == LoadStatus.loading) {
      return const LoadingView(message: 'جاري تحميل تفاصيل حالة الاستغاثة...');
    }

    if (requestsProvider.status == LoadStatus.error) {
      return ErrorView(
        message: requestsProvider.errorMessage ??
            'حدث خطأ أثناء تحميل بيانات الطلب',
        onRetry: _reloadAll,
      );
    }

    if (donationsProvider.status == LoadStatus.error) {
      return ErrorView(
        message: donationsProvider.errorMessage ??
            'حدث خطأ أثناء تحميل سجل الاستجابات',
        onRetry: _reloadAll,
      );
    }

    if (requestsProvider.status == LoadStatus.empty) {
      return EmptyView(
        message: 'لا توجد طلبات استغاثة متاحة حالياً',
        icon: Icons.inbox_outlined,
        actionLabel: 'العودة للرئيسية',
        onAction: () => context.go('/home'),
      );
    }

    if (isUnavailable) {
      final isClosed = request != null && request.status == 'closed';
      final isRejected = request != null && request.status == 'rejected';
      final message = isClosed
          ? 'تم إغلاق حالة الاستغاثة هذه لم تعد متاحة للتبرع'
          : isRejected
              ? 'حالة الاستغاثة هذه غير متاحة حالياً'
              : 'حالة الاستغاثة غير موجودة أو غير متاحة';

      return EmptyView(
        message: message,
        icon: Icons.search_off_rounded,
        actionLabel: 'العودة للرئيسية',
        onAction: () => context.go('/home'),
      );
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _reloadAll,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildUrgentBanner(theme, isDark, request),
                  const SizedBox(height: 14),
                  _buildEmergencyHeroCard(
                    theme,
                    isDark,
                    request,
                    confirmedCount,
                  ),
                  const SizedBox(height: 14),
                  _buildMapLocationCard(theme, isDark, request),
                  const SizedBox(height: 14),
                  _buildMedicalTeamCard(theme, isDark, request),
                  const SizedBox(height: 14),
                  _buildGuidelinesCard(theme, isDark),
                ],
              ),
            ),
          ),
        ),
        _buildStickyBottomBar(
          context,
          theme,
          isDark,
          request,
          existingDonation,
        ),
      ],
    );
  }

  Widget _buildUrgentBanner(
    ThemeData theme,
    bool isDark,
    BloodRequestModel request,
  ) {
    final bannerBg = isDark
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.primaryContainer.withAlpha(185);
    final deadlineLabel = _formatDeadlineLabel(request.deadline);

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: bannerBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.primary.withAlpha(65),
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                color: theme.colorScheme.primary,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withAlpha(55),
                          shape: BoxShape.circle,
                        ),
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Text(
                                  'نداء استغاثة ${request.urgencyLevel}',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (request.patientRoom.isNotEmpty)
                                  Text(
                                    '• ${request.patientRoom}',
                                    style: theme.textTheme.labelMedium,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              request.notes.isNotEmpty
                                  ? request.notes
                                  : 'حالة حرجة تتطلب تدخلاً جراحياً عاجلاً الآن',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark
                                    ? theme.colorScheme.onSurface
                                    : theme.textTheme.bodyMedium?.color,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: theme.colorScheme.primary.withAlpha(80),
                          ),
                        ),
                        child: Text(
                          deadlineLabel,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmergencyHeroCard(
    ThemeData theme,
    bool isDark,
    BloodRequestModel request,
    int confirmedCount,
  ) {
    final safeNeeded = request.unitsNeeded > 0 ? request.unitsNeeded : 1;
    final safeCollected = confirmedCount.clamp(0, safeNeeded);
    final percentage = ((safeCollected / safeNeeded) * 100).round();
    final remaining = (safeNeeded - safeCollected).clamp(0, safeNeeded);
    final estimatedMinutes = (request.distanceKm * 3.3).round().clamp(4, 90);

    final successBg = isDark
        ? AppColors.success.withAlpha(40)
        : AppColors.successContainer;
    final successFg =
        isDark ? AppColors.successContainer : AppColors.onSuccessContainer;

    final statusLabel = request.status == 'active'
        ? 'طلب موثق رسمياً'
        : request.status == 'pending'
            ? 'بانتظار الاعتماد'
            : request.status;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              color: theme.colorScheme.primary,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الفصيلة المطلوبة',
                                style: theme.textTheme.labelSmall,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 2),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  request.bloodType,
                                  style: theme.textTheme.displayLarge?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                    height: 1.05,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color:
                                        theme.colorScheme.primary.withAlpha(60),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.warning_amber_rounded,
                                      size: 15,
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        request.bloodType.endsWith('-')
                                            ? 'فصيلة نادرة مطلوبة فوراً'
                                            : 'فصيلة مطلوبة بشكل عاجل',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _bloodTypeDescription(request.bloodType),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: theme.textTheme.labelMedium?.color,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    request.createdAt,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(
                      height: 28,
                      color: theme.colorScheme.outline.withAlpha(140),
                    ),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bloodtype_rounded,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${request.unitsNeeded} أكياس دم كامل',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'تم جمع: $safeCollected من $safeNeeded ($percentage%)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 10,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: List.generate(safeNeeded, (index) {
                          final isFilled = index < safeCollected;
                          return Expanded(
                            child: Container(
                              margin: EdgeInsets.only(
                                left: index == safeNeeded - 1 ? 0 : 4,
                              ),
                              decoration: BoxDecoration(
                                color: isFilled
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.outline.withAlpha(90),
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      remaining > 0
                          ? 'حاجة ملحة لـ $remaining متبرعين إضافيين لإتمام العملية الجراحية'
                          : 'تم تأمين العدد المطلوب من المتبرعين لهذه الحالة',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Divider(
                      height: 28,
                      color: theme.colorScheme.outline.withAlpha(140),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.local_hospital_rounded,
                            color: theme.colorScheme.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                request.hospitalName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                request.locationAddress,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildInfoPill(
                          theme,
                          icon: Icons.near_me_outlined,
                          iconColor: theme.colorScheme.primary,
                          label: 'يبعد عنك ${request.distanceKm} كم',
                          bgColor: theme.colorScheme.surfaceContainerHighest,
                          textColor: theme.colorScheme.onSurface,
                        ),
                        _buildInfoPill(
                          theme,
                          icon: Icons.directions_car_outlined,
                          iconColor: AppColors.success,
                          label: 'حوالي $estimatedMinutes دقائق بالسيارة',
                          bgColor: theme.colorScheme.surfaceContainerHighest,
                          textColor: theme.colorScheme.onSurface,
                        ),
                        _buildInfoPill(
                          theme,
                          icon: Icons.verified_outlined,
                          iconColor: AppColors.success,
                          label: statusLabel,
                          bgColor: successBg,
                          textColor: successFg,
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

  Widget _buildInfoPill(
    ThemeData theme, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.colorScheme.outline.withAlpha(110),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapLocationCard(
    ThemeData theme,
    bool isDark,
    BloodRequestModel request,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'موقع بنك الدم بالمستشفى',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  request.locationAddress,
                  style: theme.textTheme.labelSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 136,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/hospital_map.png',
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.location_on_rounded,
                            size: 40,
                            color: theme.colorScheme.primary,
                          ),
                        );
                      },
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            theme.colorScheme.onSurface
                                .withAlpha(isDark ? 160 : 90),
                            theme.colorScheme.surface.withAlpha(0),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      left: 10,
                      child: Align(
                        alignment: AlignmentDirectional.bottomStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface.withAlpha(240),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: theme.colorScheme.outline.withAlpha(120),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  request.hospitalName,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

  Widget _buildMedicalTeamCard(
    ThemeData theme,
    bool isDark,
    BloodRequestModel request,
  ) {
    final confirmedBg = isDark
        ? AppColors.success.withAlpha(40)
        : AppColors.successContainer;
    final confirmedFg = isDark ? AppColors.successContainer : AppColors.success;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'الطاقم الطبي والملف',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: confirmedBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    request.status == 'active' ? 'حالة مؤكدة' : 'قيد المراجعة',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: confirmedFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Divider(
              height: 22,
              color: theme.colorScheme.outline.withAlpha(140),
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _buildMedicalSubCard(
                      theme,
                      label: 'الطبيب المسؤول',
                      value: request.doctorName,
                      subtitle: request.contactPhone,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMedicalSubCard(
                      theme,
                      label: 'الموقع داخل المستشفى',
                      value: request.patientRoom,
                      subtitle: request.patientName,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: theme.textTheme.labelSmall?.color,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'رقم السجل الموحد: ${_registryCode(request.id)}',
                          style: theme.textTheme.labelSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.security_rounded,
                      size: 15,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'بنك الدم الإقليمي بأسوان',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicalSubCard(
    ThemeData theme, {
    required String label,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outline.withAlpha(110),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }

  Widget _buildGuidelinesCard(ThemeData theme, bool isDark) {
    final guidelines = [
      'يرجى إحضار بطاقة الرقم القومي الأصلية للتوثيق الفوري لدى مكتب الاستقبال.',
      'التأكد من تناول وجبة خفيفة وشرب كمية كافية من المياه قبل سحب الدم.',
      'أن يكون العمر بين 18 و 60 عاماً والوزن أكثر من 50 كجم دون أمراض مزمنة مانعة.',
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.health_and_safety_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'إرشادات سريعة قبل التوجه للمستشفى',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...guidelines.map(
              (text) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: isDark
                            ? AppColors.successContainer
                            : AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        text,
                        style: theme.textTheme.bodyMedium,
                      ),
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

  Widget _buildStickyBottomBar(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    BloodRequestModel request,
    DonationModel? existingDonation,
  ) {
    final alreadyResponded = existingDonation != null;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outline.withAlpha(140),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withAlpha(isDark ? 45 : 18),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => _handleRespond(request, existingDonation),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.onPrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              alreadyResponded
                                  ? Icons.qr_code_2_rounded
                                  : Icons.bloodtype_rounded,
                              size: 20,
                              color: theme.colorScheme.onPrimary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                alreadyResponded
                                    ? 'عرض تصريح التبرع (QR)'
                                    : 'أنا جاهز للتبرع الآن (قبول النداء)',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () {
                          _showMessage(
                            'جاري الاتصال بـ ${request.doctorName} (${request.contactPhone})',
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.call_rounded,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'اتصال بمسؤول الحالة',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () {
                          context.go('/map');
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.onSurface,
                          side: BorderSide(
                            color: theme.colorScheme.outline,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.navigation_outlined,
                              size: 18,
                              color: isDark
                                  ? AppColors.successContainer
                                  : AppColors.success,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'فتح الموقع والملاحة',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
