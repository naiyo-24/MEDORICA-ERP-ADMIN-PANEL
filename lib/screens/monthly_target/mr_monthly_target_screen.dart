import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';

import '../../cards/monthly_target/mr/mr_filter_card.dart';
import '../../cards/monthly_target/mr/mr_monthly_target_card.dart';
import '../../models/monthly_target/mr_monthly_target.dart';
import '../../providers/monthly_target/mr_monthly_target_provider.dart';
import '../../providers/onboarding/mr_onboarding_provider.dart';
import '../../services/monthly_target/mr_monthly_target_services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/side_nav_bar_drawer.dart';

class MRMonthlyTargetScreen extends ConsumerStatefulWidget {
  const MRMonthlyTargetScreen({super.key});

  @override
  ConsumerState<MRMonthlyTargetScreen> createState() =>
      _MRMonthlyTargetScreenState();
}

class _MRMonthlyTargetScreenState extends ConsumerState<MRMonthlyTargetScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _selectedNavKey = SideNavItemKeys.mrTargets;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(mrOnboardingNotifierProvider.notifier).loadMRList();
    });
  }

  void _onMenuTap() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _onNavTap(String itemKey) {
    Navigator.of(context).pop();

    final handled = SideNavRouteIndex.handleTap(
      context: context,
      ref: ref,
      itemKey: itemKey,
      currentItemKey: SideNavItemKeys.mrTargets,
    );
    if (handled) {
      return;
    }

    setState(() {
      _selectedNavKey = itemKey;
    });
  }

  Future<void> _openSetTargetDialog({MRMonthlyTarget? existing}) async {
    final state = ref.read(mrMonthlyTargetNotifierProvider);
    final notifier = ref.read(mrMonthlyTargetNotifierProvider.notifier);
    final selectedMR = notifier.findSelectedMR();

    if (state.selectedMRId.isEmpty) {
      return;
    }

    final initialAmount = existing?.totalTarget ?? selectedMR?.monthlyTarget;
    final controller = TextEditingController(
      text: initialAmount != null && initialAmount > 0
          ? initialAmount.toStringAsFixed(0)
          : '',
    );
    final formKey = GlobalKey<FormState>();
    String? dialogError;
    bool isSubmitting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            title: Text(
              existing != null ? 'Update Monthly Target' : 'Set Monthly Target',
            ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MR: ${selectedMR?.name ?? state.selectedMRId} (${state.selectedMonth}/${state.selectedYear})',
                    style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Opening Target (₹)',
                      hintText: selectedMR?.monthlyTarget != null
                          ? 'Default: ₹${selectedMR!.monthlyTarget!.toStringAsFixed(0)}'
                          : 'Enter target amount',
                      prefixIcon: const Icon(Iconsax.chart_1, size: 18),
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return null; // Optional: backend defaults to MR onboarding target.
                      }
                      final parsed = double.tryParse(trimmed);
                      if (parsed == null || parsed < 0) {
                        return 'Enter a valid non-negative number';
                      }
                      return null;
                    },
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      dialogError!,
                      style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        setDialogState(() {
                          isSubmitting = true;
                          dialogError = null;
                        });

                        final raw = controller.text.trim();
                        final amount = raw.isEmpty ? null : double.parse(raw);

                        try {
                          await notifier.setOrUpdateTarget(
                            mrId: state.selectedMRId,
                            month: state.selectedMonth,
                            year: state.selectedYear,
                            openingTargetRupees: amount,
                          );
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  existing != null
                                      ? 'Monthly target updated.'
                                      : 'Monthly target set.',
                                ),
                              ),
                            );
                          }
                        } on MRMonthlyTargetException catch (e) {
                          setDialogState(() {
                            isSubmitting = false;
                            dialogError = e.message;
                          });
                        } catch (_) {
                          setDialogState(() {
                            isSubmitting = false;
                            dialogError = 'Failed to save monthly target.';
                          });
                        }
                      },
                child: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(existing != null ? 'Update' : 'Save Target'),
              ),
            ],
          );
        },
      ),
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(mrMonthlyTargetNotifierProvider);
    final notifier = ref.read(mrMonthlyTargetNotifierProvider.notifier);
    final mrList = ref.watch(mrOnboardingNotifierProvider).mrList;
    final months = ref.watch(monthlyTargetMonthsProvider);
    final years = ref.watch(monthlyTargetYearsProvider);
    final appliedTarget = ref.watch(mrAppliedMonthlyTargetProvider);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.surface,
      appBar: MedoricaAppBar(
        title: 'MR Monthly Targets',
        subtitle: 'Track monthly targets and performance for MRs',
        showMenuButton: true,
        showLogo: false,
        onMenuTap: _onMenuTap,
      ),
      drawer: Drawer(
        width: 320,
        child: SideNavBarDrawer(
          selectedKey: _selectedNavKey,
          onItemTap: _onNavTap,
        ),
      ),
      body: SingleChildScrollView(
        padding: AppLayout.screenPadding(context),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MRFilterCard(
                  mrList: mrList,
                  selectedMRId: state.selectedMRId,
                  selectedMonth: state.selectedMonth,
                  selectedYear: state.selectedYear,
                  months: months,
                  years: years,
                  isApplying: state.isApplying,
                  onMRChanged: (value) {
                    if (value != null) {
                      notifier.setSelectedMR(value);
                    }
                  },
                  onMonthChanged: (value) {
                    if (value != null) {
                      notifier.setSelectedMonth(value);
                    }
                  },
                  onYearChanged: (value) {
                    if (value != null) {
                      notifier.setSelectedYear(value);
                    }
                  },
                  onApply: () async {
                    await notifier.applyFilter();
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                if (state.error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      state.error!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (appliedTarget != null)
                  MRMonthlyTargetCard(
                    target: appliedTarget,
                    onEditTarget: () =>
                        _openSetTargetDialog(existing: appliedTarget),
                  )
                else if (state.hasSearched && state.selectedMRId.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Iconsax.chart_21,
                          size: 52,
                          color: AppColors.quaternary.withAlpha(179),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'No target set yet for ${state.selectedMonth}/${state.selectedYear}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.quaternary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        ElevatedButton.icon(
                          onPressed: () => _openSetTargetDialog(),
                          icon: const Icon(Iconsax.add, size: 18),
                          label: const Text('Set Target'),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Iconsax.chart_21,
                          size: 52,
                          color: AppColors.quaternary.withAlpha(179),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Apply filters to view MR monthly target',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.quaternary,
                          ),
                        ),
                      ],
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
