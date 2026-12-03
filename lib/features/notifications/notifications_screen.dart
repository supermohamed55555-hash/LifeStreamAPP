 import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:math';
import 'dart:typed_data';

const Color primaryRed = Color(0xFFC62828);
const Color lightBackground = Color(0xFFF7F8FA);

// ==========================================
// إعدادات التطبيق المشتركة
// ==========================================

class AppSettings {
  static bool notificationsEnabled = true;
  static bool urgentAlertsEnabled = true;
  static bool soundEnabled = true;
}

// ==========================================
// نظام الأصوات
// ==========================================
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

// ==========================================
// بيانات الإشعارات
// ==========================================

class NotificationItem {
  final int id;
  final String title;
  final String message;
  final String type;
  final String time;
  final IconData icon;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.time,
    required this.icon,
    this.isRead = false,
  });
}

class _NotificationData {
  static final List<NotificationItem> notifications = [
    NotificationItem(
      id: 1,
      title: 'نداء دم عاجل لمريض في أسوان',
      message: 'مريض يحتاج إلى متبرع بفصيلة دم O+ بشكل عاجل.',
      type: 'urgent',
      time: 'منذ 10 دقائق',
      icon: Icons.bloodtype,
    ),
    NotificationItem(
      id: 2,
      title: 'استغاثة عاجلة للتبرع بالدم',
      message: 'هناك حالة طبية تحتاج إلى التبرع بالدم في أسوان.',
      type: 'urgent',
      time: 'منذ 25 دقيقة',
      icon: Icons.warning_amber_rounded,
    ),
    NotificationItem(
      id: 3,
      title: 'شكراً لك!',
      message: 'تم تسجيل تبرعك بنجاح. نقدر مساهمتك في إنقاذ حياة.',
      type: 'certificate',
      time: 'منذ ساعة',
      icon: Icons.workspace_premium,
    ),
    NotificationItem(
      id: 4,
      title: 'أصبحت مؤهلاً للتبرع',
      message: 'يمكنك الآن حجز موعد الفحص الدوري.',
      type: 'medical',
      time: 'منذ ساعتين',
      icon: Icons.medical_services,
    ),
    NotificationItem(
      id: 5,
      title: 'حملة التبرع بالدم الأهلي في مدينة أسوان',
      message: 'شارك في حملة التبرع بالدم وساهم في إنقاذ حياة.',
      type: 'medical',
      time: 'منذ 3 ساعات',
      icon: Icons.volunteer_activism,
    ),
  ];

  // تُستخدم عند إضافة إشعار جديد من داخل التطبيق.
  static void addNotification(NotificationItem item) {
    notifications.insert(0, item);
    AppSounds.playNotification(urgent: item.type == 'urgent');
  }
}

// ==========================================
// شاشة الإشعارات
// ==========================================

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String selectedFilter = 'الكل';

  List<NotificationItem> get notifications =>
      _NotificationData.notifications;

  int get unreadCount =>
      notifications.where((item) => !item.isRead).length;

  List<NotificationItem> get filteredNotifications {
    if (selectedFilter == 'استغاثات عاجلة') {
      return notifications.where((n) => n.type == 'urgent').toList();
    }
    if (selectedFilter == 'تحديثات طبية') {
      return notifications.where((n) => n.type == 'medical').toList();
    }
    if (selectedFilter == 'شهادات') {
      return notifications.where((n) => n.type == 'certificate').toList();
    }
    return notifications;
  }

  int countFor(String filter) {
    if (filter == 'الكل') return notifications.length;
    if (filter == 'استغاثات عاجلة') {
      return notifications.where((n) => n.type == 'urgent').length;
    }
    if (filter == 'تحديثات طبية') {
      return notifications.where((n) => n.type == 'medical').length;
    }
    if (filter == 'شهادات') {
      return notifications.where((n) => n.type == 'certificate').length;
    }
    return 0;
  }

  void markAllAsRead() {
    AppSounds.playClick();

    setState(() {
      for (final item in notifications) {
        item.isRead = true;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تحديد جميع الإشعارات كمقروءة'),
      ),
    );
  }

  void markAsRead(NotificationItem item) {
    if (!item.isRead) {
      setState(() {
        item.isRead = true;
      });
    }
  }

  void showInfo(String title, String description) {
    AppSounds.playClick();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(description),
          actions: [
            TextButton(
              onPressed: () {
                AppSounds.playClick();
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'حسناً',
                style: TextStyle(color: primaryRed),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> openSettings() async {
    AppSounds.playClick();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );

    if (mounted) setState(() {});
  }

  void openNotification(NotificationItem item) {
    AppSounds.playClick();
    markAsRead(item);

    if (item.type == 'urgent') {
      showUrgentDetails(item);
    } else if (item.type == 'certificate') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const CertificateScreen(),
        ),
      );
    } else if (item.id == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const AppointmentScreen(),
        ),
      );
    } else if (item.id == 5) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const CampaignScreen(),
        ),
      );
    }
  }

  void showUrgentDetails(NotificationItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'تفاصيل طلب التبرع',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                detailRow('فصيلة الدم', 'O positive (O+)'),
                detailRow('المستشفى', 'مستشفى أسوان الجامعي'),
                detailRow('الحالة', 'حالة طبية عاجلة'),
                detailRow('وقت الإشعار', item.time),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      AppSounds.playClick();
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'تم تسجيل اهتمامك بطلب التبرع بنجاح',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    icon: const Icon(Icons.favorite),
                    label: const Text('الاستجابة لطلب التبرع'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color cardColor(String type) {
    if (type == 'urgent') return Colors.red.shade50;
    if (type == 'certificate') return Colors.amber.shade50;
    if (type == 'medical') return Colors.blue.shade50;
    return Colors.white;
  }

  Color iconColor(String type) {
    if (type == 'urgent') return Colors.red.shade700;
    if (type == 'certificate') return Colors.orange.shade700;
    if (type == 'medical') return Colors.blue.shade700;
    return primaryRed;
  }

  String actionLabel(NotificationItem item) {
    if (item.type == 'urgent') return 'عرض الحالة والاستجابة';
    if (item.type == 'certificate') return 'عرض شهادة الشكر';
    if (item.id == 4) return 'حجز موعد فحص دوري';
    return 'عرض تفاصيل الحملة';
  }

  @override
  Widget build(BuildContext context) {
    final filters = [
      'الكل',
      'استغاثات عاجلة',
      'تحديثات طبية',
      'شهادات',
    ];

    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'نبض الحياة - أسوان',
          style: TextStyle(
            color: primaryRed,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        actions: [
          IconButton(
            onPressed: openSettings,
            icon: const Icon(
              Icons.settings_outlined,
              color: primaryRed,
            ),
          ),
          IconButton(
            onPressed: markAllAsRead,
            icon: const Icon(
              Icons.notifications_none,
              color: primaryRed,
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: primaryRed,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'فصيلتك O-',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'أسوان',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _bannerTag(
                      'متبرع عام',
                      Icons.favorite,
                      () => showInfo(
                        'متبرع عام',
                        'فصيلة O- يمكنها التبرع بخلايا الدم الحمراء '
                        'لأصحاب فصائل الدم المختلفة في حالات مناسبة. '
                        'يجب دائماً التأكد من التوافق الطبي قبل التبرع.',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _bannerTag(
                      'أولوية فائقة',
                      Icons.priority_high,
                      () => showInfo(
                        'أولوية فائقة',
                        'تعني أن فصيلة دمك مطلوبة بشكل مهم في بعض '
                        'حالات التبرع الطارئة.',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'الإشعارات',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'لديك $unreadCount إشعارات غير مقروءة',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 43,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = filters[index];
                final selected = selectedFilter == filter;

                return ChoiceChip(
                  label: Text(
                    '$filter ${countFor(filter)}',
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                      fontSize: 12,
                    ),
                  ),
                  selected: selected,
                  selectedColor: primaryRed,
                  backgroundColor: Colors.white,
                  onSelected: (_) {
                    AppSounds.playClick();
                    setState(() {
                      selectedFilter = filter;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filteredNotifications.isEmpty
                ? const Center(child: Text('لا توجد إشعارات'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 5, 16, 20),
                    itemCount: filteredNotifications.length,
                    itemBuilder: (context, index) {
                      final item = filteredNotifications[index];

                      return Card(
                        color: cardColor(item.type),
                        elevation: 0,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                          side: BorderSide(
                            color: Colors.grey.shade200,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.white,
                                    child: Icon(
                                      item.icon,
                                      color: iconColor(item.type),
                                    ),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          item.message,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!item.isRead)
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    item.time,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        openNotification(item),
                                    child: Text(
                                      actionLabel(item),
                                      style: TextStyle(
                                        color: iconColor(item.type),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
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
  }

  Widget _bannerTag(
    String text,
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: () {
        AppSounds.playClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 11,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.17),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 5),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// صفحة الإعدادات
// ==========================================

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightBackground,
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: Colors.white,
        foregroundColor: primaryRed,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'إعدادات الإشعارات',
            style: TextStyle(
              color: primaryRed,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('تفعيل الإشعارات'),
                  subtitle: const Text('استقبال إشعارات التطبيق'),
                  value: AppSettings.notificationsEnabled,
                  activeColor: primaryRed,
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
                  subtitle: const Text('استقبال طلبات التبرع العاجلة'),
                  value: AppSettings.urgentAlertsEnabled,
                  activeColor: primaryRed,
                  onChanged: (value) {
                    AppSounds.playClick();
                    setState(() {
                      AppSettings.urgentAlertsEnabled = value;
                    });
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('صوت الإشعارات'),
                  subtitle: const Text(
                    'تشغيل أو إيقاف صوت تنبيه الإشعارات',
                  ),
                  value: AppSettings.soundEnabled,
                  activeColor: primaryRed,
                  onChanged: (value) {
                    // لا نشغّل صوت نقرة هنا حتى يمكن إيقاف الصوت تماماً.
                    setState(() {
                      AppSettings.soundEnabled = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'معلومات الحساب',
            style: TextStyle(
              color: primaryRed,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: const [
                ListTile(
                  leading: Icon(Icons.bloodtype, color: primaryRed),
                  title: Text('فصيلة الدم'),
                  subtitle: Text('O negative (O-)'),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.location_on, color: primaryRed),
                  title: Text('المدينة'),
                  subtitle: Text('أسوان'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'نبض الحياة - أسوان',
              style: TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// صفحة شهادة الشكر
// ==========================================

class CertificateScreen extends StatelessWidget {
  const CertificateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('شهادة الشكر'),
        backgroundColor: Colors.white,
        foregroundColor: primaryRed,
      ),
      backgroundColor: lightBackground,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.workspace_premium,
                  size: 75,
                  color: Colors.amber.shade700,
                ),
                const SizedBox(height: 20),
                const Text(
                  'شهادة شكر وتقدير',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: primaryRed,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'شكراً لك على عطائك الإنساني',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17),
                ),
                const SizedBox(height: 12),
                const Text(
                  'تم تسجيل تبرعك بنجاح. مساهمتك قد تساعد في إنقاذ حياة إنسان.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 25),
                const Text(
                  'نبض الحياة - أسوان',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryRed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// صفحة حجز موعد الفحص
// ==========================================

class AppointmentScreen extends StatefulWidget {
  const AppointmentScreen({super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  DateTime? selectedDate;
  String selectedTime = '10:00 صباحاً';

  Future<void> chooseDate() async {
    AppSounds.playClick();

    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      helpText: 'اختاري موعد الفحص',
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حجز موعد الفحص الدوري'),
        backgroundColor: Colors.white,
        foregroundColor: primaryRed,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.medical_services,
              size: 55,
              color: primaryRed,
            ),
            const SizedBox(height: 15),
            const Text(
              'أصبحت مؤهلاً للتبرع!',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: primaryRed,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'يمكنك حجز موعد للفحص الدوري قبل التبرع القادم.',
            ),
            const SizedBox(height: 30),
            const Text(
              'اختيار التاريخ',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: chooseDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  selectedDate == null
                      ? 'اختاري التاريخ'
                      : '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                ),
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'اختيار الوقت',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedTime,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              items: [
                '10:00 صباحاً',
                '11:00 صباحاً',
                '12:00 ظهراً',
                '1:00 مساءً',
                '2:00 مساءً',
              ].map((time) {
                return DropdownMenuItem(
                  value: time,
                  child: Text(time),
                );
              }).toList(),
              onChanged: (value) {
                AppSounds.playClick();
                if (value != null) {
                  setState(() {
                    selectedTime = value;
                  });
                }
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  AppSounds.playClick();

                  if (selectedDate == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('من فضلك اختاري تاريخ الموعد أولاً'),
                      ),
                    );
                    return;
                  }

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم تأكيد الموعد التجريبي بتاريخ '
                        '${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year} '
                        'الساعة $selectedTime',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
                ),
                child: const Text('تأكيد حجز الموعد'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// صفحة حملة التبرع بالدم
// ==========================================

class CampaignScreen extends StatefulWidget {
  const CampaignScreen({super.key});

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

class _CampaignScreenState extends State<CampaignScreen> {
  static bool hasParticipated = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حملة التبرع بالدم'),
        backgroundColor: Colors.white,
        foregroundColor: primaryRed,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 170,
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.volunteer_activism,
                size: 85,
                color: primaryRed,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'حملة التبرع بالدم الأهلي في مدينة أسوان',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: primaryRed,
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'شارك في حملة التبرع بالدم وساهم في توفير الدم للمرضى '
              'والحالات التي تحتاج إلى المساعدة.',
              style: TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 25),
            const ListTile(
              leading: Icon(Icons.location_on, color: primaryRed),
              title: Text('مدينة أسوان'),
              subtitle: Text('مكان الحملة التجريبي'),
            ),
            const ListTile(
              leading: Icon(Icons.calendar_month, color: primaryRed),
              title: Text('موعد الحملة'),
              subtitle: Text('سيتم الإعلان عن الموعد قريباً'),
            ),
            const SizedBox(height: 20),
            if (hasParticipated)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.green),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 45,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'تم تسجيل مشاركتك في الحملة بنجاح!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'شكراً لك على رغبتك في المشاركة. '
                      'تابعي التطبيق لمعرفة أي تحديثات عن الحملة.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    AppSounds.playClick();

                    setState(() {
                      hasParticipated = true;
                    });

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'تم تسجيل مشاركتك في الحملة بنجاح',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  icon: const Icon(Icons.volunteer_activism),
                  label: const Text('أرغب في المشاركة'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}