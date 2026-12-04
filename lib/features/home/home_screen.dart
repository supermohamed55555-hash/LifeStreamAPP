import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../services/mock_data_service.dart';
import '../../widgets/hospital_request_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/blood_type_chip.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/outlined_app_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedBloodFilter = 'الكل';

  final List<_QuickActionData> _quickActions = [
    _QuickActionData(
      icon: Icons.search_rounded,
      label: 'بحث عن فصيلة',
      route: '/search',
    ),
    _QuickActionData(
      icon: Icons.map_rounded,
      label: 'خريطة المشافي',
      route: '/map',
    ),
    _QuickActionData(
      icon: Icons.sync_alt_rounded,
      label: 'توافق الفصائل',
      route: '/compatibility',
    ),
    _QuickActionData(
      icon: Icons.emergency_rounded,
      label: 'طلب استغاثة',
      route: '/create-request',
      isUrgent: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final mockService = Provider.of<MockDataService>(context);
    final currentUser = mockService.currentUser;
    final bloodRequests = mockService.bloodRequests;
    final unreadNotifs = mockService.unreadNotificationsCount;

    final filteredRequests = _selectedBloodFilter == 'الكل'
        ? bloodRequests
        : bloodRequests
            .where(
              (req) => req.bloodType.contains(
                _selectedBloodFilter.replaceAll(' (حرج)', ''),
              ),
            )
            .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceContainer
                    : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.location_on_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'أسوان، مصر',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Text(
              AppConstants.appNameArabic,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
          ],
        ),
        actions: [
          IconButton(
            icon: Stack(
              children: [
                const Icon(
                  Icons.notifications_outlined,
                  size: 26,
                ),
                if (unreadNotifs > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => context.push('/notifications'),
          ),
          const SizedBox(width: 8),
        ],
      ),

      // Main screen uses ListView for scrolling.
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Greeting and Status
          LayoutBuilder(
            builder: (context, constraints) {
              final greeting = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'أهلاً بك، ${currentUser.name.split(" ").first} 👋',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'مستعد لإنقاذ حياة اليوم في أسوان؟',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              );

              final statusBadge = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'متصل الآن',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              );

              if (constraints.maxWidth < 390) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    greeting,
                    const SizedBox(height: 8),
                    statusBadge,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: greeting),
                  const SizedBox(width: 8),
                  statusBadge,
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          // Hero Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [
                  AppColors.primary,
                  AppColors.primaryDark,
                ],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withAlpha(60),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(50),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.emergency_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'نداء مجتمعي عاجل',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'أنقذ حياة، تبرع بالدم اليوم',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'كل قطرة تفرق، انضم إلى شبكة المتبرعين في أسوان لدعم بنوك الدم ومستشفيات المحافظة.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withAlpha(230),
                    height: 1.4,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final donateButton = PrimaryButton(
                      text: 'تبرع الآن',
                      icon: Icons.volunteer_activism_rounded,
                      height: 48,
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      onPressed: () {
                        context.push('/create-request');
                      },
                    );

                    final requestButton = OutlinedAppButton(
                      text: 'اطلب دم عاجل',
                      icon: Icons.add_alert_rounded,
                      height: 48,
                      color: Colors.white,
                      onPressed: () {
                        context.push('/create-request');
                      },
                    );

                    if (constraints.maxWidth < 310) {
                      return Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: donateButton,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: requestButton,
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: donateButton),
                        const SizedBox(width: 10),
                        Expanded(child: requestButton),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Statistics Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'إحصائيات المنظومة الحية',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.sync_rounded,
                    size: 14,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'محدث فورياً',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Statistics Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 600 ? 3 : 2;
              const spacing = 8.0;
              final cardWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: StatCard(
                      title: 'منطقة مغطاة',
                      value: '50+',
                      icon: Icons.location_city_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: StatCard(
                      title: 'عملية ناجحة',
                      value: '1,200+',
                      icon: Icons.check_circle_rounded,
                      color: AppColors.success,
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: StatCard(
                      title: 'متبرع مسجل',
                      value: '2,500+',
                      icon: Icons.group_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 20),

          // Quick Services
          Text(
            'خدمات سريعة',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          // GridView.builder for quick actions.
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 650 ? 4 : 2;

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _quickActions.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  mainAxisExtent: 90,
                ),
                itemBuilder: (context, index) {
                  final action = _quickActions[index];

                  return _buildQuickAction(
                    theme,
                    isDark,
                    icon: action.icon,
                    label: action.label,
                    isUrgent: action.isUrgent,
                    onTap: () => context.push(action.route),
                  );
                },
              );
            },
          ),

          const SizedBox(height: 20),

          // Blood Type Filter Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الفصائل الأكثر طلباً',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () => context.go('/search'),
                child: Text(
                  'عرض الكل',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                'الكل',
                'O- (حرج)',
                'A+',
                'B-',
                'AB+',
                'O+',
              ].map((type) {
                final isSelected = _selectedBloodFilter == type;

                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: BloodTypeChip(
                    bloodType: type,
                    isSelected: isSelected,
                    fontSize: 12,
                    onTap: () {
                      setState(() {
                        _selectedBloodFilter = type;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          // Urgent Requests Header
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'طلبات استغاثة عاجلة في أسوان',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${filteredRequests.length} بلاغ الآن',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Requests List
          if (filteredRequests.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 40,
                    color: AppColors.success,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'لا توجد بلاغات عاجلة لهذه الفصيلة حالياً',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else
            // ListView.builder for hospital requests.
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filteredRequests.length,
              itemBuilder: (context, index) {
                final req = filteredRequests[index];

                return HospitalRequestCard(
                  request: req,
                  onDonatePressed: () {
                    context.push('/request-details/${req.id}');
                  },
                  onTap: () {
                    context.push('/request-details/${req.id}');
                  },
                );
              },
            ),

          const SizedBox(height: 16),

          // Eligibility Guidelines Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    color: AppColors.success,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'هل أنت مؤهل للتبرع؟',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'راجع الشروط الصحية البسيطة وتأكد من سلامتك قبل الانطلاق.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    context.push('/compatibility');
                  },
                  child: Text(
                    'اقرأ الدليل',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // Quick Action Card
  Widget _buildQuickAction(
    ThemeData theme,
    bool isDark, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isUrgent = false,
  }) {
    final bgColor = isUrgent
        ? AppColors.primaryContainer
        : (isDark ? AppColors.darkSurface : AppColors.surface);

    final iconBgColor = isUrgent
        ? AppColors.primary
        : (isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceVariant);

    final iconColor = isUrgent
        ? Colors.white
        : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: 8,
          horizontal: 4,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isUrgent
                ? AppColors.primary
                : (isDark ? AppColors.darkBorder : AppColors.border),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 19,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: isUrgent
                    ? AppColors.primary
                    : (isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.textPrimary),
                fontWeight: isUrgent ? FontWeight.w700 : FontWeight.w600,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// Quick action data model.
class _QuickActionData {
  final IconData icon;
  final String label;
  final String route;
  final bool isUrgent;

  const _QuickActionData({
    required this.icon,
    required this.label,
    required this.route,
    this.isUrgent = false,
  });
}
