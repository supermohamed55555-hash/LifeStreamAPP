import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/blood_request_model.dart';
import 'blood_type_chip.dart';
import 'urgent_badge.dart';
import 'primary_button.dart';

class HospitalRequestCard extends StatelessWidget {
  final BloodRequestModel request;
  final VoidCallback? onDonatePressed;
  final VoidCallback? onTap;

  const HospitalRequestCard({
    super.key,
    required this.request,
    this.onDonatePressed,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isCritical = request.urgencyLevel.contains('حرجة') || request.urgencyLevel.contains('عاجل');

    final stripeColor = isCritical ? AppColors.primary : AppColors.success;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.border,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Vertical Urgency Stripe on right side (RTL start)
              Container(
                width: 5,
                color: stripeColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Hospital name + Urgent badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  request.hospitalName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'يبعد ${request.distanceKm} كم • ${request.createdAt}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          UrgentBadge(
                            label: request.urgencyLevel,
                            isCritical: isCritical,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Patient/Unit Info
                      Row(
                        children: [
                          BloodTypeChip(
                            bloodType: request.bloodType,
                            isSelected: true,
                            fontSize: 13,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'المطلوب: ${request.unitsNeeded} أكياس دم (تم جمع ${request.unitsCollected})',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'المريض: ${request.patientName}',
                                  style: theme.textTheme.labelMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Donate Now Button
                      PrimaryButton(
                        text: 'تبرع الآن',
                        icon: Icons.favorite_rounded,
                        height: 42,
                        onPressed: onDonatePressed,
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
}
