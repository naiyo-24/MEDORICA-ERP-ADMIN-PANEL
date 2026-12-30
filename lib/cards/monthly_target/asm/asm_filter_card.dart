import 'package:material_ui/material_ui.dart';
import 'package:iconsax/iconsax.dart';


import '../../../models/onboarding/asm.dart';
import '../../../providers/monthly_target/asm_monthly_target_provider.dart';
import '../../../providers/onboarding/asm_onboarding_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';


class ASMFilterCard extends ConsumerWidget {
  const ASMFilterCard({
    super.key,
    required this.asmList,
    required this.selectedASMId,
    required this.selectedMonth,
    required this.selectedYear,
    required this.months,
    required this.years,
    required this.isApplying,
    required this.onASMChanged,
    required this.onMonthChanged,
    required this.onYearChanged,
    required this.onApply,
  });

  final List<ASM> asmList;
  final String selectedASMId;
  final int selectedMonth;
  final int selectedYear;
  final List<int> months;
  final List<int> years;
  final bool isApplying;
  final ValueChanged<String?> onASMChanged;
  final ValueChanged<int?> onMonthChanged;
  final ValueChanged<int?> onYearChanged;
  final VoidCallback onApply;

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filteredASMList = ref.watch(asmListProvider);

    final notifier = ref.read(asmMonthlyTargetNotifierProvider.notifier);

    void handleASMChanged(String? value) {
      if (value != null) {
        notifier.setSelectedASM(value);
      }
    }

    void handleMonthChanged(int? value) {
      if (value != null) {
        notifier.setSelectedMonth(value);
      }
    }

    void handleYearChanged(int? value) {
      if (value != null) {
        notifier.setSelectedYear(value);
      }
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Iconsax.filter_search,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Filter Monthly Target',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              SizedBox(
                width: 300,
                child: DropdownButtonFormField<String>(
                  initialValue: selectedASMId.isEmpty ? null : selectedASMId,
                  decoration: const InputDecoration(
                    labelText: 'Select ASM',
                    prefixIcon: Icon(Iconsax.user_octagon),
                  ),
                  items: filteredASMList
                      .map(
                        (asm) => DropdownMenuItem<String>(
                          value: asm.asmId,
                          child: Text(asm.name),
                        ),
                      )
                      .toList(),
                  onChanged: handleASMChanged,
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<int>(
                  initialValue: selectedMonth,
                  decoration: const InputDecoration(
                    labelText: 'Select Month',
                    prefixIcon: Icon(Iconsax.calendar_1),
                  ),
                  items: months
                      .map(
                        (month) => DropdownMenuItem<int>(
                          value: month,
                          child: Text(_monthNames[month - 1]),
                        ),
                      )
                      .toList(),
                  onChanged: handleMonthChanged,
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<int>(
                  initialValue: selectedYear,
                  decoration: const InputDecoration(
                    labelText: 'Select Year',
                    prefixIcon: Icon(Iconsax.calendar),
                  ),
                  items: years
                      .map(
                        (year) => DropdownMenuItem<int>(
                          value: year,
                          child: Text(year.toString()),
                        ),
                      )
                      .toList(),
                  onChanged: handleYearChanged,
                ),
              ),
              SizedBox(
                width: 180,
                child: ElevatedButton.icon(
                  onPressed: isApplying ? null : onApply,
                  icon: isApplying
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.white,
                            ),
                          ),
                        )
                      : const Icon(Iconsax.search_normal_1, size: 18),
                  label: Text(isApplying ? 'Applying...' : 'Apply Filter'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
