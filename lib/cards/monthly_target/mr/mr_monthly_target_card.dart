import 'package:iconsax/iconsax.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../models/monthly_target/mr_monthly_target.dart';
import '../../../theme/app_theme.dart';

class MRMonthlyTargetCard extends StatelessWidget {
  const MRMonthlyTargetCard({
    super.key,
    required this.target,
    this.onEditTarget,
  });

  final MRMonthlyTarget target;
  final VoidCallback? onEditTarget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final number = NumberFormat.decimalPattern('en_IN');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target.mrName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Monthly Target Summary (${target.month}/${target.year})',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.quaternary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onEditTarget != null)
                OutlinedButton.icon(
                  onPressed: onEditTarget,
                  icon: const Icon(Iconsax.edit, size: 16),
                  label: const Text('Update Target'),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              _MetricTile(
                label: 'Target Amount',
                value: '₹${number.format(target.totalTarget.round())}',
                valueColor: AppColors.primary,
              ),
              _MetricTile(
                label: 'Target Achieved',
                value: '₹${number.format(target.targetAchieved.round())}',
                valueColor: AppColors.success,
              ),
              _MetricTile(
                label: 'Yet to Achieve',
                value: '₹${number.format(target.remainingTarget.round())}',
                valueColor: AppColors.quaternary,
              ),
              if (target.isPastMonth)
                _MetricTile(
                  label: 'Target Missed',
                  value: '₹${number.format(target.targetMissed.round())}',
                  valueColor: AppColors.error,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Progress ${(target.progress * 100).toStringAsFixed(1)}%',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: target.progress,
              backgroundColor: AppColors.surface300,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 250,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.quaternary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
