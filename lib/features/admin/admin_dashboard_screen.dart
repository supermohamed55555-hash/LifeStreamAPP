import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/blood_request_model.dart';
import '../../models/hospital_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/donors_provider.dart';
import '../../providers/hospitals_provider.dart';
import '../../providers/load_status.enum.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/requests_provider.dart';
import '../../providers/staff_provider.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const int _shortageThreshold = 3;
  static const int _moderateStockThreshold = 8;

  final Set<String> _processingRequestIds = <String>{};
  final Set<String> _processingStaffIds = <String>{};
  bool _isBroadcasting = false;
  bool _isRefreshing = false;
  bool _didRedirect = false;
  bool _initialLoadTriggered = false;
  DateTime? _lastUpdatedAt;

  void _scheduleRedirect(String route) {
    if (_didRedirect) return;
    _didRedirect = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go(route);
    });
  }

  void _triggerInitialRefreshIfNeeded() {
    if (_initialLoadTriggered) return;
    _initialLoadTriggered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAll(showFeedback: false);
    });
  }

  Future<void> _refreshAll({bool showFeedback = true}) async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);

    final requestsProvider = context.read<RequestsProvider>();
    final staffProvider = context.read<StaffProvider>();
    final hospitalsProvider = context.read<HospitalsProvider>();
    final donorsProvider = context.read<DonorsProvider>();
    final notificationsProvider = context.read<NotificationsProvider>();

    await Future.wait([
      requestsProvider.reload(),
      staffProvider.reload(),
      hospitalsProvider.reload(),
      donorsProvider.reload(),
      notificationsProvider.reload(),
    ]);

    if (!mounted) return;
    setState(() {
      _isRefreshing = false;
      _lastUpdatedAt = DateTime.now();
    });

    if (showFeedback) {
      _showSnackBar('تم تحديث بيانات لوحة الإدارة بنجاح');
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _handleEmergencyAction(
    BloodRequestModel request, {
    required bool approve,
  }) async {
    if (_processingRequestIds.contains(request.id)) return;

    setState(() => _processingRequestIds.add(request.id));

    final requestsProvider = context.read<RequestsProvider>();
    final notificationsProvider = context.read<NotificationsProvider>();
    final previousNotifCount = notificationsProvider.notifications.length;

    try {
      if (approve) {
        await requestsProvider.approveRequest(request.id);
      } else {
        await requestsProvider.rejectRequest(request.id);
      }

      await Future.wait([
        requestsProvider.reload(),
        notificationsProvider.reload(),
      ]);

      if (!mounted) return;

      final updated = requestsProvider.requestById(request.id);
      final expectedStatus = approve ? 'active' : 'rejected';

      if (updated?.status == expectedStatus) {
        setState(() => _lastUpdatedAt = DateTime.now());
        if (approve) {
          final createdNotifs =
              notificationsProvider.notifications.length - previousNotifCount;
          final notifNote = createdNotifs > 0
              ? ' وإرسال $createdNotifs إشعار لمتبرعي فصيلة ${request.bloodType}'
              : '';
          _showSnackBar('تم اعتماد طلب الاستغاثة وتفعيله بنجاح$notifNote');
        } else {
          _showSnackBar('تم رفض طلب الاستغاثة وتحديث حالته بنجاح');
        }
      } else {
        _showSnackBar(
          requestsProvider.errorMessage ??
              (approve
                  ? 'تعذر اعتماد طلب الاستغاثة. يرجى المحاولة مرة أخرى.'
                  : 'تعذر رفض طلب الاستغاثة. يرجى المحاولة مرة أخرى.'),
          isError: true,
        );
      }
    } catch (e) {
      _showSnackBar(
        approve
            ? 'حدث خطأ أثناء اعتماد الطلب: $e'
            : 'حدث خطأ أثناء رفض الطلب: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _processingRequestIds.remove(request.id));
      }
    }
  }

  Future<void> _handleStaffAction(
    UserModel user, {
    required bool approve,
  }) async {
    if (_processingStaffIds.contains(user.id)) return;

    setState(() => _processingStaffIds.add(user.id));

    final staffProvider = context.read<StaffProvider>();
    final donorsProvider = context.read<DonorsProvider>();

    try {
      if (approve) {
        await staffProvider.approveStaff(user.id);
      } else {
        await staffProvider.rejectStaff(user.id);
      }

      await Future.wait([
        staffProvider.reload(),
        donorsProvider.reload(),
      ]);

      if (!mounted) return;

      final stillPending =
          staffProvider.pendingStaff.any((member) => member.id == user.id);

      if (!stillPending && staffProvider.status != LoadStatus.error) {
        setState(() => _lastUpdatedAt = DateTime.now());
        _showSnackBar(
          approve
              ? 'تم توثيق وتفعيل حساب ${user.name} بنجاح'
              : 'تم رفض طلب اعتماد ${user.name}',
        );
      } else {
        _showSnackBar(
          staffProvider.errorMessage ??
              (approve
                  ? 'تعذر اعتماد حساب الكادر الطبي.'
                  : 'تعذر رفض طلب الاعتماد.'),
          isError: true,
        );
      }
    } catch (e) {
      _showSnackBar(
        'حدث خطأ أثناء تحديث حالة الحساب: $e',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _processingStaffIds.remove(user.id));
      }
    }
  }

  Future<void> _confirmEmergencyBroadcast() async {
    if (_isBroadcasting) return;

    final titleController = TextEditingController(
      text: 'نداء طوارئ عام من إدارة المنظومة',
    );
    final bodyController = TextEditingController(
      text:
          'يوجد احتياج عاجل للتبرع بالدم في بنوك دم محافظة أسوان. يرجى التوجه لأقرب مستشفى معتمد.',
    );
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(child: Text('تأكيد بث تنبيه الطوارئ')),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'سيتم إنشاء إشعار عام وحفظه في سجل الإشعارات لجميع المستخدمين المسجلين في النظام.',
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'عنوان التنبيه',
                    ),
                    maxLength: 80,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال عنوان التنبيه';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: bodyController,
                    decoration: const InputDecoration(
                      labelText: 'نص رسالة الطوارئ',
                    ),
                    maxLines: 3,
                    maxLength: 240,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال نص رسالة الطوارئ';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              icon: const Icon(Icons.campaign_outlined, size: 18),
              label: const Text('تأكيد البث'),
            ),
          ],
        );
      },
    );

    final title = titleController.text.trim();
    final body = bodyController.text.trim();
    titleController.dispose();
    bodyController.dispose();

    if (confirmed != true || !mounted || _isBroadcasting) return;

    setState(() => _isBroadcasting = true);

    final notificationsProvider = context.read<NotificationsProvider>();
    final beforeCount = notificationsProvider.notifications.length;

    try {
      await notificationsProvider.createBroadcast(title, body);
      await notificationsProvider.reload();

      if (!mounted) return;

      final sentCount =
          notificationsProvider.notifications.length - beforeCount;

      if (sentCount > 0) {
        setState(() => _lastUpdatedAt = DateTime.now());
        _showSnackBar(
          'تم بث تنبيه الطوارئ بنجاح وحفظ $sentCount إشعار جديد',
        );
      } else {
        _showSnackBar(
          notificationsProvider.errorMessage ??
              'لم يتم إرسال أي إشعارات. تأكد من وجود حسابات مسجلة.',
          isError: true,
        );
      }
    } catch (e) {
      _showSnackBar('فشل بث تنبيه الطوارئ: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isBroadcasting = false);
      }
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text(
          'هل أنت متأكد من تسجيل الخروج من لوحة تحكم الإدارة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('تأكيد الخروج'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final authProvider = context.read<AuthProvider>();
    await authProvider.logout();
    if (!mounted) return;
    context.go('/login-register?tab=login');
  }

  String _formatUpdatedTime() {
    if (_lastUpdatedAt == null) return 'مباشر';
    final hour = _lastUpdatedAt!.hour.toString().padLeft(2, '0');
    final minute = _lastUpdatedAt!.minute.toString().padLeft(2, '0');
    return 'آخر تحديث: $hour:$minute';
  }

  _ShortageSummary _calculateShortages(List<HospitalModel> hospitals) {
    final criticalTypes = <String>{};
    var totalEntries = 0;

    for (final hospital in hospitals) {
      for (final entry in hospital.stock.entries) {
        if (entry.value <= _shortageThreshold) {
          criticalTypes.add(entry.key);
          totalEntries++;
        }
      }
    }

    final sortedTypes = criticalTypes.toList()..sort();
    return _ShortageSummary(
      bloodTypes: sortedTypes,
      totalEntries: totalEntries,
    );
  }

  Color _hospitalStatusColor(HospitalModel hospital, bool hasCritical) {
    if (hasCritical || hospital.stockPercent < 40) {
      return AppColors.primary;
    }
    if (hospital.stockPercent < 65) {
      return AppColors.onWarningContainer;
    }
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.status == LoadStatus.loading) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(
            child: LoadingView(message: 'جاري التحقق من صلاحيات الإدارة...'),
          ),
        ),
      );
    }

    if (authProvider.status == LoadStatus.error) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SafeArea(
            child: ErrorView(
              message: authProvider.errorMessage ?? 'تعذر التحقق من الجلسة الحالية',
              onRetry: authProvider.reload,
            ),
          ),
        ),
      );
    }

    if (!authProvider.isLoggedIn) {
      _scheduleRedirect('/login-register?tab=login');
      return _unauthorizedScaffold(
        icon: Icons.lock_outline_rounded,
        message: 'يجب تسجيل الدخول بحساب مسؤول للوصول إلى لوحة الإدارة.',
        actionLabel: 'الانتقال لتسجيل الدخول',
        onAction: () => context.go('/login-register?tab=login'),
      );
    }

    if (!authProvider.isAdmin) {
      _scheduleRedirect('/home');
      return _unauthorizedScaffold(
        icon: Icons.admin_panel_settings_outlined,
        message: 'غير مصرح لك بالوصول إلى لوحة تحكم الإدارة.',
        actionLabel: 'العودة للرئيسية',
        onAction: () => context.go('/home'),
      );
    }

    _didRedirect = false;
    _triggerInitialRefreshIfNeeded();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = _AdminPalette.fromTheme(isDark);

    final requestsProvider = context.watch<RequestsProvider>();
    final staffProvider = context.watch<StaffProvider>();
    final hospitalsProvider = context.watch<HospitalsProvider>();
    final donorsProvider = context.watch<DonorsProvider>();

    final pendingRequests = requestsProvider.pendingRequests;
    final activeRequests = requestsProvider.activeRequests();
    final pendingStaff = staffProvider.pendingStaff;
    final hospitals = hospitalsProvider.hospitals;
    final shortageSummary = _calculateShortages(hospitals);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Column(
            children: [
              _header(palette, authProvider.currentUser!),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => _refreshAll(showFeedback: false),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1050),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _pageTitle(palette),
                            const SizedBox(height: 16),
                            _statsSection(
                              palette: palette,
                              requestsProvider: requestsProvider,
                              donorsProvider: donorsProvider,
                              hospitalsProvider: hospitalsProvider,
                              activeRequestsCount: activeRequests.length,
                              pendingRequestsCount: pendingRequests.length,
                              availableDonorsCount: donorsProvider.donors.length,
                              shortageSummary: shortageSummary,
                              hospitalsCount: hospitals.length,
                            ),
                            const SizedBox(height: 26),
                            _sectionTitle(
                              palette,
                              'طلبات الاستغاثة بانتظار الاعتماد',
                              trailing: requestsProvider.status == LoadStatus.loading
                                  ? 'جاري التحميل...'
                                  : '${pendingRequests.length} طلب بانتظار المراجعة',
                              alert: pendingRequests.isNotEmpty,
                            ),
                            const SizedBox(height: 12),
                            _emergencySection(
                              palette: palette,
                              requestsProvider: requestsProvider,
                              pendingRequests: pendingRequests,
                            ),
                            const SizedBox(height: 26),
                            _sectionTitle(
                              palette,
                              'طلبات اعتماد الكوادر والمراكز',
                              trailing: staffProvider.status == LoadStatus.loading
                                  ? 'جاري التحميل...'
                                  : '${pendingStaff.length} بانتظار المراجعة',
                            ),
                            const SizedBox(height: 12),
                            _verificationSection(
                              palette: palette,
                              staffProvider: staffProvider,
                              pendingStaff: pendingStaff,
                            ),
                            const SizedBox(height: 26),
                            _sectionTitle(
                              palette,
                              'حالة مخزون بنوك دم المحافظة',
                              trailing: hospitalsProvider.status == LoadStatus.loading
                                  ? 'جاري التحميل...'
                                  : '${hospitals.length} مستشفيات',
                            ),
                            const SizedBox(height: 12),
                            _inventorySection(
                              palette: palette,
                              hospitalsProvider: hospitalsProvider,
                              hospitals: hospitals,
                            ),
                            const SizedBox(height: 26),
                            _sectionTitle(palette, 'إجراءات الإدارة السريعة'),
                            const SizedBox(height: 12),
                            _quickActions(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _unauthorizedScaffold({
    required IconData icon,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: EmptyView(
            icon: icon,
            message: message,
            actionLabel: actionLabel,
            onAction: onAction,
          ),
        ),
      ),
    );
  }

  Widget _header(_AdminPalette palette, UserModel adminUser) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'رجوع',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
            icon: Icon(Icons.arrow_back_rounded, color: palette.textPrimary),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.primaryTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appNameArabic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  'لوحة الإدارة • ${adminUser.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'تحديث البيانات',
            onPressed: _isRefreshing ? null : () => _refreshAll(),
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.refresh_rounded, color: palette.textPrimary),
          ),
          IconButton(
            tooltip: 'الإشعارات',
            onPressed: () => context.push('/notifications'),
            icon: Icon(
              Icons.notifications_none_rounded,
              color: palette.textPrimary,
            ),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
          ),
        ],
      ),
    );
  }

  Widget _pageTitle(_AdminPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'لوحة التحكم والمتابعة الميدانية',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'مؤشرات بنوك الدم بأسوان',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: palette.chipBackground,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                _formatUpdatedTime(),
                style: TextStyle(fontSize: 11, color: palette.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _statsSection({
    required _AdminPalette palette,
    required RequestsProvider requestsProvider,
    required DonorsProvider donorsProvider,
    required HospitalsProvider hospitalsProvider,
    required int activeRequestsCount,
    required int pendingRequestsCount,
    required int availableDonorsCount,
    required _ShortageSummary shortageSummary,
    required int hospitalsCount,
  }) {
    final donorsValue = switch (donorsProvider.status) {
      LoadStatus.loading => '...',
      LoadStatus.error => '—',
      _ => '$availableDonorsCount',
    };

    final activeReqValue = switch (requestsProvider.status) {
      LoadStatus.loading => '...',
      LoadStatus.error => '—',
      _ => '$activeRequestsCount',
    };

    final shortageValue = switch (hospitalsProvider.status) {
      LoadStatus.loading => '...',
      LoadStatus.error => '—',
      _ => shortageSummary.bloodTypes.isEmpty
          ? '0'
          : shortageSummary.bloodTypes.join('  '),
    };

    final shortageSubtitle = switch (hospitalsProvider.status) {
      LoadStatus.loading => 'جاري حساب المخزون...',
      LoadStatus.error => 'تعذر تحميل المخزون',
      _ => shortageSummary.totalEntries == 0
          ? 'لا يوجد نقص حرج حالياً'
          : '${shortageSummary.totalEntries} تنبيه نقص (≤ $_shortageThreshold أكياس)',
    };

    final hospitalsValue = switch (hospitalsProvider.status) {
      LoadStatus.loading => '...',
      LoadStatus.error => '—',
      _ => '$hospitalsCount',
    };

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
                palette: palette,
                title: 'المتبرعون المسجلون',
                value: donorsValue,
                subtitle: donorsProvider.status == LoadStatus.error
                    ? 'تعذر تحميل المتبرعين'
                    : 'متاحون للتبرع حالياً',
                icon: Icons.groups_outlined,
                color: AppColors.success,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                palette: palette,
                title: 'استغاثات نشطة',
                value: activeReqValue,
                subtitle: requestsProvider.status == LoadStatus.error
                    ? 'تعذر تحميل الطلبات'
                    : '$pendingRequestsCount بانتظار الاعتماد',
                icon: Icons.emergency_outlined,
                color: AppColors.primary,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                palette: palette,
                title: 'عجز فصائل الدم',
                value: shortageValue,
                subtitle: shortageSubtitle,
                icon: Icons.bloodtype_outlined,
                color: shortageSummary.totalEntries > 0
                    ? AppColors.primary
                    : AppColors.success,
                compactValue: shortageSummary.bloodTypes.length > 2,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _statCard(
                palette: palette,
                title: 'المستشفيات والمراكز',
                value: hospitalsValue,
                subtitle: hospitalsProvider.status == LoadStatus.error
                    ? 'تعذر تحميل المستشفيات'
                    : 'مسجلة في قاعدة البيانات',
                icon: Icons.local_hospital_outlined,
                color: AppColors.success,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _statCard({
    required _AdminPalette palette,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    bool compactValue = false,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 142),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: compactValue ? 19 : 25,
                fontWeight: FontWeight.w800,
                color: color == AppColors.primary
                    ? AppColors.primary
                    : palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
    _AdminPalette palette,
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
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              trailing,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: alert ? AppColors.primary : palette.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _emergencySection({
    required _AdminPalette palette,
    required RequestsProvider requestsProvider,
    required List<BloodRequestModel> pendingRequests,
  }) {
    if (requestsProvider.status == LoadStatus.loading) {
      return _stateCard(
        palette,
        const LoadingView(message: 'جاري تحميل طلبات الاستغاثة...'),
      );
    }

    if (requestsProvider.status == LoadStatus.error) {
      return _stateCard(
        palette,
        ErrorView(
          message: requestsProvider.errorMessage ?? 'فشل تحميل طلبات الاستغاثة',
          onRetry: requestsProvider.reload,
        ),
      );
    }

    if (pendingRequests.isEmpty) {
      return _stateCard(
        palette,
        const EmptyView(
          icon: Icons.check_circle_outline_rounded,
          message: 'لا توجد طلبات استغاثة بانتظار الاعتماد حالياً',
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pendingRequests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _emergencyCard(palette, pendingRequests[index]);
      },
    );
  }

  Widget _emergencyCard(_AdminPalette palette, BloodRequestModel request) {
    final isProcessing = _processingRequestIds.contains(request.id);

    return Container(
      decoration: _cardDecoration(palette),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 5,
              decoration: const BoxDecoration(
                color: AppColors.primary,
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
                        Text(
                          request.hospitalName,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        _tag(
                          request.urgencyLevel,
                          palette.primaryTint,
                          AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${request.patientRoom} • ${request.locationAddress} • ${request.distanceKm.toStringAsFixed(1)} كم',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(25),
                            ),
                            child: Text(
                              request.bloodType,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مطلوب: ${request.unitsNeeded} أكياس (المجمع: ${request.unitsCollected})',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'الحالة: ${request.patientName} • ${request.doctorName}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: palette.textSecondary,
                                  ),
                                ),
                                if (request.notes.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    'ملاحظات: ${request.notes}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                                if (request.contactPhone.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    'للتواصل: ${request.contactPhone}',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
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
                          color: AppColors.primary,
                          isLoading: isProcessing,
                          onPressed: isProcessing
                              ? null
                              : () => _handleEmergencyAction(
                                    request,
                                    approve: true,
                                  ),
                        ),
                        _actionButton(
                          label: 'رفض الطلب',
                          icon: Icons.close_rounded,
                          color: AppColors.primary,
                          outlined: true,
                          onPressed: isProcessing
                              ? null
                              : () => _handleEmergencyAction(
                                    request,
                                    approve: false,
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

  Widget _verificationSection({
    required _AdminPalette palette,
    required StaffProvider staffProvider,
    required List<UserModel> pendingStaff,
  }) {
    if (staffProvider.status == LoadStatus.loading) {
      return _stateCard(
        palette,
        const LoadingView(message: 'جاري تحميل طلبات اعتماد الكوادر...'),
      );
    }

    if (staffProvider.status == LoadStatus.error) {
      return _stateCard(
        palette,
        ErrorView(
          message: staffProvider.errorMessage ?? 'فشل تحميل طلبات اعتماد الكوادر',
          onRetry: staffProvider.reload,
        ),
      );
    }

    if (pendingStaff.isEmpty) {
      return _stateCard(
        palette,
        const EmptyView(
          icon: Icons.verified_user_outlined,
          message: 'لا توجد طلبات اعتماد كوادر أو مراكز بانتظار المراجعة',
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pendingStaff.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _verificationCard(palette, pendingStaff[index]);
      },
    );
  }

  Widget _verificationCard(_AdminPalette palette, UserModel user) {
    final isProcessing = _processingStaffIds.contains(user.id);
    final roleTitle = (user.staffTitle != null && user.staffTitle!.trim().isNotEmpty)
        ? user.staffTitle!.trim()
        : 'كادر طبي / ممثل مركز';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: palette.chipBackground,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.badge_outlined,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      roleTitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _tag(
                user.bloodType,
                palette.primaryTint,
                AppColors.primary,
                ltr: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                '${user.city} • ${user.area}',
                style: TextStyle(fontSize: 12, color: palette.textSecondary),
              ),
              Text(
                'الهاتف: ${user.phone}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12, color: palette.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _tag(
            user.isVerified ? 'موثق' : 'غير موثق • بانتظار المراجعة',
            user.isVerified
                ? AppColors.successContainer
                : AppColors.warningContainer,
            user.isVerified
                ? AppColors.onSuccessContainer
                : AppColors.onWarningContainer,
          ),
          Divider(height: 24, color: palette.border),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _actionButton(
                label: 'توثيق وتفعيل الصلاحيات',
                icon: Icons.verified_outlined,
                color: AppColors.success,
                isLoading: isProcessing,
                onPressed: isProcessing
                    ? null
                    : () => _handleStaffAction(user, approve: true),
              ),
              _actionButton(
                label: 'رفض',
                icon: Icons.close_rounded,
                color: AppColors.primary,
                outlined: true,
                onPressed: isProcessing
                    ? null
                    : () => _handleStaffAction(user, approve: false),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inventorySection({
    required _AdminPalette palette,
    required HospitalsProvider hospitalsProvider,
    required List<HospitalModel> hospitals,
  }) {
    if (hospitalsProvider.status == LoadStatus.loading) {
      return _stateCard(
        palette,
        const LoadingView(message: 'جاري تحميل مخزون بنوك الدم...'),
      );
    }

    if (hospitalsProvider.status == LoadStatus.error) {
      return _stateCard(
        palette,
        ErrorView(
          message: hospitalsProvider.errorMessage ?? 'فشل تحميل بيانات المستشفيات',
          onRetry: hospitalsProvider.reload,
        ),
      );
    }

    if (hospitals.isEmpty) {
      return _stateCard(
        palette,
        const EmptyView(
          icon: Icons.local_hospital_outlined,
          message: 'لا توجد بيانات مستشفيات أو مخزون دم مسجلة حالياً',
        ),
      );
    }

    return Container(
      decoration: _cardDecoration(palette),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: hospitals.length,
        separatorBuilder: (_, __) => Divider(height: 1, color: palette.border),
        itemBuilder: (context, index) {
          final hospital = hospitals[index];
          final lowTypes = hospital.stock.entries
              .where((entry) => entry.value <= _shortageThreshold)
              .map((entry) => entry.key)
              .toList()
            ..sort();

          return _HospitalInventoryCard(
            hospital: hospital,
            statusColor: _hospitalStatusColor(hospital, lowTypes.isNotEmpty),
            shortageThreshold: _shortageThreshold,
            moderateThreshold: _moderateStockThreshold,
            palette: palette,
          );
        },
      ),
    );
  }

  Widget _quickActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isBroadcasting ? null : _confirmEmergencyBroadcast,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              shape: const StadiumBorder(),
            ),
            icon: _isBroadcasting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.campaign_outlined),
            label: Text(
              _isBroadcasting
                  ? 'جاري بث تنبيه الطوارئ...'
                  : 'بث تنبيه طوارئ عام لكافة المتبرعين',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isRefreshing ? null : () => _refreshAll(),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
              shape: const StadiumBorder(),
            ),
            icon: const Icon(Icons.sync_rounded),
            label: const Text(
              'تحديث المؤشرات والطلبات والمخزون',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stateCard(_AdminPalette palette, Widget child) {
    return Container(
      width: double.infinity,
      decoration: _cardDecoration(palette),
      child: child,
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    bool outlined = false,
    bool isLoading = false,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: outlined ? Colors.transparent : color,
        foregroundColor: outlined ? color : Colors.white,
        side: BorderSide(
          color: onPressed == null
              ? color.withValues(alpha: 0.35)
              : (outlined ? color.withValues(alpha: 0.65) : color),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        shape: const StadiumBorder(),
      ),
      icon: isLoading
          ? SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: outlined ? color : Colors.white,
              ),
            )
          : Icon(icon, size: 17),
      label: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _tag(
    String label,
    Color background,
    Color foreground, {
    bool ltr = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        textDirection: ltr ? TextDirection.ltr : null,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(_AdminPalette palette) {
    return BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: palette.border),
    );
  }
}

class _HospitalInventoryCard extends StatelessWidget {
  final HospitalModel hospital;
  final Color statusColor;
  final int shortageThreshold;
  final int moderateThreshold;
  final _AdminPalette palette;

  const _HospitalInventoryCard({
    required this.hospital,
    required this.statusColor,
    required this.shortageThreshold,
    required this.moderateThreshold,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final stockEntries = hospital.stock.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final criticalEntries =
        stockEntries.where((e) => e.value <= shortageThreshold).toList();

    return Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hospital.name,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${hospital.stockStatusLabel} (${hospital.stockPercent}%)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${hospital.address} • ${hospital.workingHours}',
            style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
          ),
          const SizedBox(height: 12),
          if (stockEntries.isEmpty)
            Text(
              'لا توجد بيانات مخزون مفصلة مسجلة لهذا المستشفى.',
              style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: stockEntries.map((entry) {
                final units = entry.value;
                final isCritical = units <= shortageThreshold;
                final isModerate =
                    !isCritical && units <= moderateThreshold;

                final tileBg = isCritical
                    ? palette.primaryTint
                    : (isModerate
                        ? AppColors.warningContainer.withValues(alpha: 0.55)
                        : palette.background);
                final tileBorder = isCritical
                    ? AppColors.primary.withValues(alpha: 0.45)
                    : (isModerate
                        ? AppColors.warning.withValues(alpha: 0.6)
                        : palette.border);
                final valueColor = isCritical
                    ? AppColors.primary
                    : (isModerate
                        ? AppColors.onWarningContainer
                        : AppColors.success);
                final unitsLabel = units == 0 ? 'نفد (0)' : '$units كيس';

                return Container(
                  constraints: const BoxConstraints(minWidth: 78),
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: tileBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: tileBorder),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.key,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isCritical
                                  ? AppColors.primary
                                  : palette.textPrimary,
                            ),
                          ),
                          if (isCritical) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 13,
                              color: AppColors.primary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        unitsLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: valueColor,
                        ),
                      ),
                      if (isCritical)
                        Text(
                          units == 0 ? 'عجز تام' : 'نقص حرج',
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          if (criticalEntries.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: palette.primaryTint,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تنبيه نقص حرج في الفصائل: ${criticalEntries.map((e) => e.key).join('، ')} (الرصيد ≤ $shortageThreshold أكياس).',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShortageSummary {
  final List<String> bloodTypes;
  final int totalEntries;

  const _ShortageSummary({
    required this.bloodTypes,
    required this.totalEntries,
  });
}

class _AdminPalette {
  final Color background;
  final Color surface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color chipBackground;
  final Color primaryTint;

  const _AdminPalette({
    required this.background,
    required this.surface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.chipBackground,
    required this.primaryTint,
  });

  factory _AdminPalette.fromTheme(bool isDark) {
    if (isDark) {
      return const _AdminPalette(
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        border: AppColors.darkBorder,
        textPrimary: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        chipBackground: AppColors.darkSurfaceContainer,
        primaryTint: AppColors.darkPrimaryContainer,
      );
    }
    return const _AdminPalette(
      background: AppColors.background,
      surface: AppColors.surface,
      border: AppColors.border,
      textPrimary: AppColors.textPrimary,
      textSecondary: AppColors.textSecondary,
      chipBackground: AppColors.surfaceVariant,
      primaryTint: AppColors.primaryContainer,
    );
  }
}
