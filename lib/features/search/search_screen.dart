import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../services/mock_data_service.dart';
import '../../widgets/blood_type_chip.dart';
import '../../widgets/donor_card.dart';
import '../../widgets/primary_button.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _selectedCity = 'مدينة أسوان';
  String _selectedNeighborhood = 'كل مناطق أسوان';
  String _selectedBloodType = 'O-';

  final List<String> _neighborhoods = [
    'كل مناطق أسوان',
    'طريق السادات',
    'المحمودية',
    'كيما',
    'حي أطلس',
    'السيل الجديد',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mockService = Provider.of<MockDataService>(context);
    final donors = mockService.donors;

    // Filter donors dynamically based on selection
    final filteredDonors = donors.where((d) {
      final matchesBlood = d.bloodType == _selectedBloodType;
      final matchesCity = _selectedCity == 'مدينة أسوان' || d.city.contains(_selectedCity);
      return matchesBlood && matchesCity;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث عن متبرعين'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_alt_rounded),
            tooltip: 'دليل التوافق',
            onPressed: () {
              context.push('/compatibility');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen Header Description
            Row(
              children: [
                const Icon(Icons.volunteer_activism_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 6),
                Text(
                  'شبكة المتطوعين بأسوان',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'ابحث عن منقذ حياة',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'ابحث عن المتبرعين المتطوعين في منطقتك بأسوان بسهولة وسرعة.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 16),

            // Search & Filter Bento Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(8),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. City Dropdown
                  Text(
                    'المحافظة / المدينة',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCity,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        items: AppConstants.aswanCities.map((city) {
                          return DropdownMenuItem<String>(
                            value: city,
                            child: Text(city, style: theme.textTheme.bodyMedium),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedCity = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2. Neighborhood Dropdown
                  Text(
                    'المنطقة / الحي السكني',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedNeighborhood,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        items: _neighborhoods.map((n) {
                          return DropdownMenuItem<String>(
                            value: n,
                            child: Text(n, style: theme.textTheme.bodyMedium),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedNeighborhood = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3. Blood Type Selector Chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'فصيلة الدم المطلوبة',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$_selectedBloodType محدودة حالياً',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.bloodTypes.map((type) {
                      final isSelected = _selectedBloodType == type;
                      return BloodTypeChip(
                        bloodType: type,
                        isSelected: isSelected,
                        onTap: () {
                          setState(() {
                            _selectedBloodType = type;
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // Search Action Button
                  PrimaryButton(
                    text: 'ابحث الآن',
                    icon: Icons.search_rounded,
                    onPressed: () {
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Results State Section Header (Light Green Success Banner #E8F5E9)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurfaceContainer : AppColors.successContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.success.withAlpha(60),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تم العثور على متبرعين متاحين!',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.onSuccessContainer,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'وجدنا ${filteredDonors.length} متبرعين مطابقين لفصيلة $_selectedBloodType في $_selectedCity',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.onSuccessContainer,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Privacy Disclaimer Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.shield_outlined, color: AppColors.primary, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'لأسباب تتعلق بالخصوصية، يتم الاحتفاظ بتفاصيل المتبرعين آمنة. يمكنك التواصل مباشرة أو نشر طلب استغاثة لإخطارهم.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () {
                        context.push('/create-request');
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'نشر طلب استغاثة عاجل',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.campaign_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Donors List Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'المتبرعون الجاهزون بالقرب منك',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'تم التحقق طبياً',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Donor Cards List
            if (filteredDonors.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.person_search_rounded, size: 44, color: AppColors.textDisabled),
                    const SizedBox(height: 8),
                    Text(
                      'لا يوجد متبرعون مسجلون بفصيلة $_selectedBloodType في $_selectedCity حالياً',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        context.push('/create-request');
                      },
                      child: const Text('نشر طلب استغاثة للمنطقة'),
                    ),
                  ],
                ),
              )
            else
              ...filteredDonors.map((donor) {
                return DonorCard(
                  donor: donor,
                  onContactPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('جاري الاتصال بالمتبرع ${donor.name}: ${donor.phone}'),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                  },
                );
              }),
          ],
        ),
      ),
    );
  }
}
