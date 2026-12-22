import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/load_status.enum.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/requests_provider.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';

// App Settings Configuration
class AppSettings {
  static bool notificationsEnabled = true;
  static bool urgentAlertsEnabled = true;
  static bool soundEnabled = true;
}

// Synthesized Audio System
class AppSounds {
  static final AudioPlayer _clickPlayer = AudioPlayer();
  static final AudioPlayer _notificationPlayer = AudioPlayer();

  static Uint8List _makeSound({
    required double frequency,
    required int durationMs,
    required double volume,
  }) {
    const sampleRate = 44100;
    final samples = (sampleRate * durationMs / 1000).round();
    final data = ByteData(44 + samples * 2);

    void writeText(int offset, String value) {
      for (int i = 0; i < value.length; i++) {
        data.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    writeText(0, 'RIFF');
    data.setUint32(4, 36 + samples * 2, Endian.little);
    writeText(8, 'WAVE');
    writeText(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, sampleRate, Endian.little);
    data.setUint32(28, sampleRate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    writeText(36, 'data');
    data.setUint32(40, samples * 2, Endian.little);

    for (int i = 0; i < samples; i++) {
      final fade = 1.0 - (i / samples);
      final wave = sin(2 * pi * frequency * i / sampleRate);
      final value = (wave * fade * volume * 32767).round();
      data.setInt16(44 + i * 2, value, Endian.little);
    }

    return data.buffer.asUint8List();
  }

  static Future<void> playClick() async {
    try {
      await _clickPlayer.stop();
      await _clickPlayer.play(
        BytesSource(
          _makeSound(
            frequency: 900,
            durationMs: 65,
            volume: 0.25,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Click sound error: $e');
    }
  }

  static Future<void> playNotification({bool urgent = false}) async {
    if (!AppSettings.notificationsEnabled) return;
    if (!AppSettings.soundEnabled) return;
    if (urgent && !AppSettings.urgentAlertsEnabled) return;

    try {
      await _notificationPlayer.stop();
      await _notificationPlayer.play(
        BytesSource(
          _makeSound(
            frequency: urgent ? 1100 : 650,
            durationMs: urgent ? 450 : 300,
            volume: 0.45,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Notification sound error: $e');
    }
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  // اسم الفلتر -> نوع الإشعار (null يعني الكل)
  static const Map<String, String?> _filters = {
    'الكل': null,
    'استغاثات عاجلة': 'criticalRequest',
    'تحديثات طبية': 'medicalUpdate',
    'شهادات': 'thanks',
    'حملات ميدانية': 'fieldCampaign',
  };

  String selectedFilter = 'الكل';

  @override
  void initState() {
    super.initState();
    // إعادة التحميل عشان الإشعارات اللي اتكتبت من شاشات تانية تظهر
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationsProvider>().reload();
    });
  }

  // الإشعارات الجديدة رقم وقتها موجود في الـ id، فتظهر الأحدث فوق
  List<NotificationModel> _newestFirst(List<NotificationModel> list) {
    final stamp = RegExp(r'\d{13}');
    int timeOf(NotificationModel n) =>
        int.parse(stamp.firstMatch(n.id)?.group(0) ?? '0');
    final added = list.where((n) => timeOf(n) > 0).toList()
      ..sort((a, b) => timeOf(b).compareTo(timeOf(a)));
    return [...added, ...list.where((n) => timeOf(n) == 0)];
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _markAllAsRead(String userId) async {
    AppSounds.playClick();
    final provider = context.read<NotificationsProvider>();
    await provider.markAllRead(userId);
    if (!mounted) return;
    _showMessage(provider.errorMessage ?? 'تم تحديد جميع الإشعارات كمقروءة');
  }

  Future<void> _markAsRead(NotificationModel item) async {
    if (item.isRead) return;
    final provider = context.read<NotificationsProvider>();
    await provider.markRead(item.id, true);
    if (!mounted) return;
    if (provider.errorMessage != null) _showMessage(provider.errorMessage!);
  }

  Future<void> _confirmDelete(NotificationModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف الإشعار'),
        content: const Text('هل تريد حذف هذا الإشعار نهائياً؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<NotificationsProvider>();
    await provider.delete(item.id);
    if (!mounted) return;
    _showMessage(provider.errorMessage ?? 'تم حذف الإشعار');
  }

  Future<void> _openNotification(NotificationModel item) async {
    AppSounds.playClick();
    await _markAsRead(item);
    if (!mounted) return;

    switch (item.type) {
      case 'criticalRequest':
        final requestId = item.relatedRequestId;
        if (requestId == null) {
          _showMessage('لا يوجد طلب مرتبط بهذا الإشعار');
        } else {
          context.push('/request-details/$requestId');
        }
      case 'thanks':
        _showMessage('شهادة شكر وتقدير من المركز الإقليمي لنقل الدم بأسوان ❤️');
      case 'medicalUpdate':
        _showMessage('حجز المواعيد غير متاح داخل التطبيق حالياً');
      case 'fieldCampaign':
        context.go('/map');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<NotificationsProvider>();
    final user = auth.currentUser;

    final items = user == null
        ? <NotificationModel>[]
        : _newestFirst(provider.notificationsForCurrentUser(user.id));
    final hasUnread = items.any((n) => !n.isRead);

    Widget body;
    if (auth.status == LoadStatus.loading) {
      body = const LoadingView(message: 'جاري تحميل الإشعارات...');
    } else if (user == null) {
      body = EmptyView(
        message: 'سجّل الدخول لعرض إشعاراتك',
        icon: Icons.notifications_off_outlined,
        actionLabel: 'تسجيل الدخول',
        onAction: () => context.push('/login-register?tab=login'),
      );
    } else if (provider.status == LoadStatus.loading) {
      body = const LoadingView(message: 'جاري تحميل الإشعارات...');
    } else if (provider.status == LoadStatus.error) {
      body = ErrorView(
        message: 'تعذر تحميل الإشعارات، حاول مرة أخرى',
        onRetry: provider.reload,
      );
    } else {
      body = _buildContent(items, user.bloodType, user.city);
    }

    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('الإشعارات والتنبيهات'),
        ),
        actions: [
          IconButton(
            tooltip: 'الإعدادات',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
          if (user != null)
            TextButton(
              onPressed: hasUnread ? () => _markAllAsRead(user.id) : null,
              child: const Text('تحديد الكل كمقروء'),
            ),
        ],
      ),
      body: body,
    );
  }

  Widget _buildContent(
    List<NotificationModel> items,
    String bloodType,
    String city,
  ) {
    final theme = Theme.of(context);
    final type = _filters[selectedFilter];
    final visible =
        type == null ? items : items.where((n) => n.type == type).toList();
    final unread = items.where((n) => !n.isRead).length;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBanner(bloodType, city),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text('الإشعارات', style: theme.textTheme.titleMedium),
            Text('لديك $unread غير مقروءة', style: theme.textTheme.labelMedium),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in _filters.entries)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: _buildFilterChip(
                    entry.key,
                    entry.value == null
                        ? items.length
                        : items.where((n) => n.type == entry.value).length,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: visible.isEmpty ? 2 : visible.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return header;
        if (visible.isEmpty) {
          return const EmptyView(
            message: 'لا توجد إشعارات حالياً',
            icon: Icons.notifications_none_rounded,
          );
        }
        final item = visible[index - 1];
        return NotificationCard(
          key: ValueKey(item.id),
          item: item,
          onTap: () => _markAsRead(item),
          onAction: () => _openNotification(item),
          onDelete: () => _confirmDelete(item),
        );
      },
    );
  }

  Widget _buildFilterChip(String filter, int count) {
    final theme = Theme.of(context);
    final selected = selectedFilter == filter;
    return FilterChip(
      label: Text('$filter ($count)'),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurface,
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: theme.colorScheme.primary,
      backgroundColor: theme.colorScheme.surface,
      onSelected: (_) {
        AppSounds.playClick();
        setState(() => selectedFilter = filter);
      },
    );
  }

  Widget _buildBanner(String bloodType, String city) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimary;
    final requests = context.watch<RequestsProvider>();
    // الطلبات النشطة ما عدا العمليات المجدولة
    final urgentCount = requests
        .activeRequests()
        .where((r) => !r.urgencyLevel.contains('مجدول'))
        .length;

    final String urgentText;
    if (requests.status == LoadStatus.loading) {
      urgentText = 'جاري حساب الطلبات العاجلة...';
    } else if (requests.status == LoadStatus.error) {
      urgentText = 'تعذر تحميل الطلبات العاجلة';
    } else {
      urgentText = 'الطلبات العاجلة الآن: $urgentCount';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bloodType == 'O-'
                ? 'فصيلتك $bloodType (متبرع عام)'
                : 'فصيلتك $bloodType',
            style: theme.textTheme.titleLarge?.copyWith(color: color),
          ),
          const SizedBox(height: 6),
          Text(
            '$city • $urgentText',
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class NotificationCard extends StatelessWidget {
  final NotificationModel item;
  final VoidCallback onTap;
  final VoidCallback onAction;
  final VoidCallback onDelete;

  const NotificationCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onAction,
    required this.onDelete,
  });

  IconData get _icon => switch (item.type) {
        'criticalRequest' => Icons.bloodtype,
        'thanks' => Icons.workspace_premium,
        'medicalUpdate' => Icons.medical_services,
        'fieldCampaign' => Icons.volunteer_activism,
        _ => Icons.notifications,
      };

  Color get _accent => switch (item.type) {
        'thanks' => AppColors.success,
        'medicalUpdate' || 'fieldCampaign' => AppColors.warning,
        _ => AppColors.primary,
      };

  String? get _actionLabel => switch (item.type) {
        'criticalRequest' =>
          item.relatedRequestId == null ? null : 'عرض الحالة والتبرع',
        'thanks' => 'عرض شهادة الشكر',
        'medicalUpdate' => 'حجز موعد فحص دوري',
        'fieldCampaign' => 'عرض تفاصيل الحملة',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final actionLabel = _actionLabel;
    final details = [
      item.timestamp,
      if (item.distanceText != null) item.distanceText!,
    ].join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      color: item.type == 'criticalRequest'
          ? scheme.primaryContainer
          : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: item.isRead ? scheme.outline : scheme.primary,
          width: item.isRead ? 1.0 : 1.5,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: scheme.surface,
                    child: Icon(_icon, color: _accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(item.body, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  if (!item.isRead)
                    Icon(Icons.circle, size: 10, color: scheme.primary),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (_) => onDelete(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('حذف الإشعار'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(details, style: theme.textTheme.labelMedium),
                  if (actionLabel != null)
                    TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(foregroundColor: _accent),
                      child: Text(actionLabel),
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

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعدادات الإشعارات والتنبيهات'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('تفعيل الإشعارات'),
                  subtitle: const Text('استقبال إشعارات التطبيق في الخلفية'),
                  value: AppSettings.notificationsEnabled,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    AppSounds.playClick();
                    setState(() {
                      AppSettings.notificationsEnabled = value;
                    });
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('الاستغاثات العاجلة'),
                  subtitle:
                      const Text('تنبيهات فورية لطلبات الدم الحرجة بأسوان'),
                  value: AppSettings.urgentAlertsEnabled,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    AppSounds.playClick();
                    setState(() {
                      AppSettings.urgentAlertsEnabled = value;
                    });
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('صوت الإشعارات والتنبيه'),
                  subtitle: const Text('تشغيل أو إيقاف صدى التنبيه'),
                  value: AppSettings.soundEnabled,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) {
                    setState(() {
                      AppSettings.soundEnabled = value;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
