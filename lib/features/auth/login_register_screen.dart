import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../services/mock_data_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/blood_type_chip.dart';
import '../../widgets/primary_button.dart';

class LoginRegisterScreen extends StatefulWidget {
  final String initialTab;

  const LoginRegisterScreen({
    super.key,
    this.initialTab = 'register',
  });

  @override
  State<LoginRegisterScreen> createState() => _LoginRegisterScreenState();
}

class _LoginRegisterScreenState extends State<LoginRegisterScreen> {
  late int _selectedTab; // 0 = Login, 1 = Register

  // Registration Form Controls
  final _registerFormKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _registerPhoneController = TextEditingController();
  final _ageController = TextEditingController(text: '26');
  final _weightController = TextEditingController(text: '72');
  final _lastDonationController = TextEditingController();

  String _selectedCity = 'مدينة أسوان (العاصمة)';
  String _selectedBloodType = 'A+';
  bool _neverDonated = false;
  bool _healthPledgeAccepted = false;

  // Login Form Controls
  final _loginFormKey = GlobalKey<FormState>();
  final _loginPhoneController = TextEditingController();
  final _loginPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedTab = (widget.initialTab == 'login') ? 0 : 1;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _registerPhoneController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _lastDonationController.dispose();
    _loginPhoneController.dispose();
    _loginPasswordController.dispose();
    super.dispose();
  }

  void _submitRegister() {
    if (!_registerFormKey.currentState!.validate()) {
      return;
    }
    if (!_healthPledgeAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى الموافقة على التعهد والإقرار الصحي للتسجيل'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final mockService = Provider.of<MockDataService>(context, listen: false);
    final updatedUser = mockService.currentUser.copyWith(
      name: _fullNameController.text.trim(),
      phone: _registerPhoneController.text.trim(),
      bloodType: _selectedBloodType,
      city: _selectedCity,
      weight: double.tryParse(_weightController.text) ?? 72.0,
      lastDonationDate: _neverDonated ? 'لم يتبرع من قبل' : (_lastDonationController.text.isNotEmpty ? _lastDonationController.text : 'قبل شهرين'),
      isDonor: true,
      isAvailable: true,
    );

    mockService.updateUserProfile(updatedUser);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تسجيل حسابك بنجاح أهلاً بك يا ${_fullNameController.text}!'),
        backgroundColor: AppColors.success,
      ),
    );

    context.go('/home');
  }

  void _submitLogin() {
    if (!_loginFormKey.currentState!.validate()) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تسجيل الدخول بنجاح!'),
        backgroundColor: AppColors.success,
      ),
    );

    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/welcome');
            }
          },
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bloodtype_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppConstants.appNameArabic,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone_in_talk_rounded, color: AppColors.primary),
            tooltip: 'طوارئ أسوان',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('خط طوارئ بنك الدم بأسوان: 137 / 0972304500'),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sub-header Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'منظومة بنوك الدم التفاعلية بأسوان',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _selectedTab == 1 ? 'انضم إلى شبكة منقذي الحياة في أسوان' : 'تسجيل الدخول لحسابك',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _selectedTab == 1
                  ? 'دقائق من وقتك تمنح أملاً وفرصة نجاة لمريض في مستشفيات أسوان الجامعي، التأمين الصحي، ومراكز المحافظة.'
                  : 'أدخل بيانات حسابك للمتابعة والتبرع في حالات الاستغاثة.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Tab Selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedTab = 0;
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedTab == 0
                              ? (isDark ? AppColors.darkSurface : AppColors.surface)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedTab == 0
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(10),
                                    blurRadius: 4,
                                  ),
                                ]
                              : [],
                        ),
                        child: Text(
                          'تسجيل الدخول',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: _selectedTab == 0
                                ? AppColors.primary
                                : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                            fontWeight: _selectedTab == 0 ? FontWeight.w700 : FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedTab = 1;
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedTab == 1
                              ? (isDark ? AppColors.darkSurface : AppColors.surface)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedTab == 1
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withAlpha(10),
                                    blurRadius: 4,
                                  ),
                                ]
                              : [],
                        ),
                        child: Text(
                          'حساب متبرع جديد',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: _selectedTab == 1
                                ? AppColors.primary
                                : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                            fontWeight: _selectedTab == 1 ? FontWeight.w700 : FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tab Content
            if (_selectedTab == 1) _buildRegisterForm(theme, isDark) else _buildLoginForm(theme, isDark),

            const SizedBox(height: 24),

            // Medical Staff Link
            Center(
              child: Column(
                children: [
                  Text(
                    'هل أنت ممثل مستشفى أو بنك دم حكومي؟',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () {
                      context.push('/admin');
                    },
                    icon: const Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 18),
                    label: Text(
                      'تسجيل الدخول الطبي المعتمد',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterForm(ThemeData theme, bool isDark) {
    return Form(
      key: _registerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Full Name
          AppTextField(
            label: 'الاسم الرباعي بالكامل *',
            hint: 'مثال: أحمد محمود علي الأسواني',
            controller: _fullNameController,
            prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'يرجى إدخال الاسم الرباعي بالكامل';
              }
              if (value.trim().split(' ').length < 2) {
                return 'يرجى إدخال الاسم الثنائي أو الرباعي على الأقل';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // 2. Phone Number
          AppTextField(
            label: 'رقم الهاتف المحمول *',
            hint: '01012345678',
            controller: _registerPhoneController,
            keyboardType: TextInputType.phone,
            prefixIcon: const Icon(Icons.phone_iphone_rounded, color: AppColors.textSecondary),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'يرجى إدخال رقم الهاتف المحمول';
              }
              final cleanPhone = value.trim();
              if (cleanPhone.length < 10 || cleanPhone.length > 11) {
                return 'يرجى إدخال رقم هاتف مصري صحيح (11 رقم)';
              }
              return null;
            },
          ),
          const SizedBox(height: 4),
          Text(
            'يتم استخدام رقمك فقط لإرسال إشعارات احتياج الفصيلة العاجلة.',
            style: theme.textTheme.labelMedium?.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 14),

          // 3. City / District Dropdown
          Text(
            'المركز / المدينة بمحافظة أسوان *',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedCity,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                items: [
                  'مدينة أسوان (العاصمة)',
                  'مركز كوم أمبو',
                  'مركز إدفو',
                  'مركز نصر النوبة',
                  'مركز دراو',
                ].map((city) {
                  return DropdownMenuItem<String>(
                    value: city,
                    child: Text(
                      city,
                      style: theme.textTheme.bodyLarge,
                    ),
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
          const SizedBox(height: 16),

          // 4. Blood Type Selection
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'فصيلة الدم *',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'اختر فصيلتك بدقة',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  fontSize: 11,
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

          // 5. Age & Weight Fields
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'العمر (سنة) *',
                  hint: '26',
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  prefixIcon: const Icon(Icons.calendar_today_rounded, color: AppColors.textSecondary, size: 18),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'مطلوب';
                    }
                    final age = int.tryParse(value);
                    if (age == null || age < 18 || age > 65) {
                      return 'العمر بين 18-65';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'الوزن (كجم) *',
                  hint: '72',
                  controller: _weightController,
                  keyboardType: TextInputType.number,
                  prefixIcon: const Icon(Icons.monitor_weight_outlined, color: AppColors.textSecondary, size: 18),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'مطلوب';
                    }
                    final w = double.tryParse(value);
                    if (w == null || w < 50) {
                      return 'الوزن ≥ 50';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 6. Last Donation Date
          AppTextField(
            label: 'تاريخ آخر تبرع بالدم',
            hint: 'مثال: 15 يناير 2024',
            controller: _lastDonationController,
            readOnly: _neverDonated,
            prefixIcon: const Icon(Icons.event_repeat_rounded, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Checkbox(
                value: _neverDonated,
                activeColor: AppColors.primary,
                onChanged: (val) {
                  setState(() {
                    _neverDonated = val ?? false;
                    if (_neverDonated) {
                      _lastDonationController.clear();
                    }
                  });
                },
              ),
              Text(
                'لم أقم بالتبرع بالدم من قبل (سيكون هذا تبرعي الأول)',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 7. Health Pledge Checkbox
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceContainer : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.border,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _healthPledgeAccepted,
                  activeColor: AppColors.primary,
                  onChanged: (val) {
                    setState(() {
                      _healthPledgeAccepted = val ?? false;
                    });
                  },
                ),
                Expanded(
                  child: Text(
                    'أقر بأهليتي الصحية للتبرع بالدم وخلوّي من الأمراض المزمنة والموانع الطبية المؤقتة، وموافقتي على التواصل معي عند الحاجة لفصيلتي.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Submit Button
          PrimaryButton(
            text: 'تأكيد التسجيل والانضمام للشبكة',
            icon: Icons.favorite_rounded,
            onPressed: _submitRegister,
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm(ThemeData theme, bool isDark) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            label: 'رقم الهاتف المحمول أو البريد الإلكتروني *',
            hint: '01012345678',
            controller: _loginPhoneController,
            prefixIcon: const Icon(Icons.person_outline_rounded, color: AppColors.textSecondary),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'يرجى إدخال رقم الهاتف أو البريد الإلكتروني';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          AppTextField(
            label: 'كلمة المرور *',
            hint: '••••••••',
            controller: _loginPasswordController,
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.textSecondary),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'يرجى إدخال كلمة المرور';
              }
              if (value.length < 6) {
                return 'كلمة المرور يجب أن تكون 6 خانات على الأقل';
              }
              return null;
            },
          ),
          const SizedBox(height: 6),

          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('سيتم إرسال رمز إعادة تعيين كلمة المرور إلى رقم هاتفك المسجل.'),
                  ),
                );
              },
              child: Text(
                'نسيت كلمة المرور؟',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          PrimaryButton(
            text: 'تسجيل الدخول',
            icon: Icons.login_rounded,
            onPressed: _submitLogin,
          ),
        ],
      ),
    );
  }
}
