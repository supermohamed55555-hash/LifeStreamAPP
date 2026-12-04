import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/notification_model.dart';
import '../../services/mock_data_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedFilter = 'الكل';

  final List<NotificationModel> _mockFullNotifications = [
    NotificationModel(
      id: 'notif_1',
      title: '🚨 نداء دم عاجل يطابق فصيلتك (O-)',
      body: 'حالة حرجة بحاجة إلى كيسين دم O- في طوارئ الجراحة بمستشفى أسوان الجامعي (2.4 كم). أنت متبرع مؤهل ويبعد المستشفى عنك 2.4 كم فقط.',
      timestamp: 'منذ 10 دقائق',
      type: 'urgent_request',
      isRead: false,
      relatedRequestId: 'req_1',
      hospitalName: 'مستشفى أسوان الجامعي',
      distanceText: '2.4 كم',
    ),
    NotificationModel(
      id: 'notif_2',
      title: '❤️ شكراً لك! تبرعك ساهم في إنقاذ حياة',
      body: 'تبرعك الأخير ساهم في إنقاذ حياة مريض في قسم الأطفال بمستشفى الصداقة التخصصي بأسوان. جهودك تصنع فارقاً حقيقياً.',
      timestamp: 'أمس',
      type: 'thank_you',
      isRead: true,
      hospitalName: 'مستشفى الصداقة التخصصي',
    ),
    NotificationModel(
      id: 'notif_3',
      title: '📅 تذكير بموعد الفحص الدوري للتبرع',
      body: 'لقد مضى 90 يوماً على تبرعك الأخير. يمكنك الآن إجراء الفحص الشامل وإعادة التبرع لمساعدة المرضى بأسوان.',
      timestamp: 'قبل يومين',
      type: 'reminder',
      isRead: true,
    ),
    NotificationModel(
      id: 'notif_4',
      title: '📢 حملة تبرع ميدانية بجامعة أسوان',
      body: 'ينظم بنك الدم الإقليمي حملة تبرع بالدم بالمقر المركزي بمدينة صحاري أسوان. شارك معنا وادعم المخزون الاستراتيجي.',
      timestamp: 'قبل 3 أيام',
      type: 'campaign',
      isRead: true,
      hospitalName: 'جامعة أسوان - صحاري',
    ),
    NotificationModel(
      id: 'notif_5',
      title: '🚨 نداء عاجل لصفائح دموية A+',
      body: 'مطلوب متبرعون لصفائح دموية قسم العناية المركزة بمستشفى التأمين الصحي بأسوان.',
      timestamp: 'قبل 5 أيام',
      type: 'urgent_request',
      isRead: true,
      relatedRequestId: 'req_2',
      hospitalName: 'مستشفى التأمين الصحي أسوان',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mockService = Provider.of<MockDataService>(context);
    final currentUser = mockService.currentUser;

    // Filter list dynamically based on selection
    final filteredList = _mockFullNotifications.where((n) {
      if (_selectedFilter == 'الكل') return true;
      if (_selectedFilter == 'استغاثات عاجلة') return n.type == 'urgent_request';
      if (_selectedFilter == 'تحديثات طبية') return n.type == 'reminder' || n.type == 'thank_you';
      if (_selectedFilter == 'شهادات') return n.type == 'thank_you';
      if (_selectedFilter == 'حملات ميدانية') return n.type == 'campaign';
      return true;
    }).toList();

    final urgentCount = _mockFullNotifications.where((n) => n.type == 'urgent_request').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات والتنبيهات'),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                for (var i = 0; i < _mockFullNotifications.length; i++) {
                  _mockFullNotifications[i] = _mockFullNotifications[i].copyWith(isRead: true);
                }
              });
              mockService.markAllNotificationsAsRead();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم تحديد جميع الإشعارات كمقروءة'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: Text(
              'تحديد الكل كمقروء',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Sub-header Bar: Blood type badge + Info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_rounded, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'تنبيهات الفصيلة والاستغاثات',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'فصيلتك ${currentUser.bloodType}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Filter Chips Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                _buildFilterChip('الكل (${_mockFullNotifications.length})', 'الكل', isDark),
                _buildFilterChip('استغاثات عاجلة ($urgentCount)', 'استغاثات عاجلة', isDark),
                _buildFilterChip('تحديثات طبية', 'تحديثات طبية', isDark),
                _buildFilterChip('شهادات', 'شهادات', isDark),
                _buildFilterChip('حملات ميدانية', 'حملات ميدانية', isDark),
              ],
            ),
          ),

          // Notifications List
          Expanded(
            child: filteredList.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.notifications_off_outlined, size: 48, color: AppColors.textDisabled),
                        const SizedBox(height: 12),
                        Text(
                          'لا توجد إشعارات حالياً في هذه الفئة',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: filteredList.length,
                    itemBuilder: (context, index) {
                      final item = filteredList[index];
                      return _buildNotificationCard(theme, isDark, item);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String filterKey, bool isDark) {
    final isSelected = _selectedFilter == filterKey;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: FilterChip(
        selected: isSelected,
        label: Text(label),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 12,
          fontFamily: 'Cairo',
        ),
        selectedColor: AppColors.primary,
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
        side: BorderSide(
          color: isSelected ? AppColors.primary : (isDark ? AppColors.darkBorder : AppColors.border),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        onSelected: (val) {
          setState(() {
            _selectedFilter = filterKey;
          });
        },
      ),
    );
  }

  Widget _buildNotificationCard(ThemeData theme, bool isDark, NotificationModel notif) {
    Color cardBorderColor;
    Color iconBgColor;
    Color iconColor;
    IconData cardIcon;
    String actionLabel;
    VoidCallback onAction;

    switch (notif.type) {
      case 'urgent_request':
        cardBorderColor = AppColors.primary;
        iconBgColor = AppColors.primaryContainer;
        iconColor = AppColors.primary;
        cardIcon = Icons.emergency_rounded;
        actionLabel = 'عرض الحالة والتبرع';
        onAction = () {
          context.push('/request-details/${notif.relatedRequestId ?? "req_1"}');
        };
        break;
      case 'thank_you':
        cardBorderColor = AppColors.success;
        iconBgColor = AppColors.successContainer;
        iconColor = AppColors.success;
        cardIcon = Icons.favorite_rounded;
        actionLabel = 'عرض شهادة الشكر';
        onAction = () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('شهادة شكر وتقدير من المركز الإقليمي لنقل الدم بأسوان ❤️'),
              backgroundColor: AppColors.success,
            ),
          );
        };
        break;
      case 'reminder':
        cardBorderColor = Colors.brown;
        iconBgColor = Colors.brown.shade100;
        iconColor = Colors.brown.shade800;
        cardIcon = Icons.event_note_rounded;
        actionLabel = 'حجز موعد فحص';
        onAction = () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حجز موعد الفحص الطبي المبدئي ببنك الدم'),
            ),
          );
        };
        break;
      case 'campaign':
      default:
        cardBorderColor = AppColors.warning;
        iconBgColor = AppColors.warningContainer;
        iconColor = AppColors.onWarningContainer;
        cardIcon = Icons.campaign_rounded;
        actionLabel = 'عرض المسار والخريطة';
        onAction = () {
          context.go('/map');
        };
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: notif.isRead ? (isDark ? AppColors.darkBorder : AppColors.border) : cardBorderColor,
          width: notif.isRead ? 1.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          setState(() {
            // mark as read
          });
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Icon + Title + Timestamp + Unread dot
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(cardIcon, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                notif.title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (!notif.isRead)
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          notif.timestamp,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Notification Body Text
              Text(
                notif.body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 12),

              // Action Button
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onAction,
                  icon: Icon(
                    notif.type == 'urgent_request' ? Icons.favorite_rounded : Icons.arrow_back_rounded,
                    size: 16,
                    color: cardBorderColor,
                  ),
                  label: Text(
                    actionLabel,
                    style: TextStyle(
                      color: cardBorderColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      fontFamily: 'Cairo',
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
}
