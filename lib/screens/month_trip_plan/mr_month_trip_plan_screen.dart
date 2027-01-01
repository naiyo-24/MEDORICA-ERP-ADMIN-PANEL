import 'package:iconsax/iconsax.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/mr_monthly_plan.dart';
import '../../notifiers/mr_month_trip_plan_notifier.dart';
import '../../cards/month_trip_plan/mr/create_edit_plan_dialog.dart';
import '../../cards/month_trip_plan/mr/mr_filter_card.dart';
import '../../cards/month_trip_plan/mr/plan_calendar_card.dart';
import '../../cards/month_trip_plan/mr/plan_details_card.dart';
import '../../providers/onboarding/mr_onboarding_provider.dart';
import '../../providers/team_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/side_nav_bar_drawer.dart';

class MRMonthTripPlanScreen extends ConsumerStatefulWidget {
  const MRMonthTripPlanScreen({super.key});

  @override
  ConsumerState<MRMonthTripPlanScreen> createState() =>
      _MRMonthTripPlanScreenState();
}

class _MRMonthTripPlanScreenState extends ConsumerState<MRMonthTripPlanScreen> {
  String? selectedMrId;
  DateTime? selectedDate;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(mrOnboardingNotifierProvider.notifier).loadMRList();
      ref.read(teamNotifierProvider.notifier).loadTeams();
    });
  }

  void _onMenuTap() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _onNavTap(String itemKey) {
    Navigator.of(context).pop();
    SideNavRouteIndex.handleTap(
      context: context,
      ref: ref,
      itemKey: itemKey,
      currentItemKey: SideNavItemKeys.mrTripPlan,
    );
  }

  MRDayPlanResponse? _findPlanForDate(
    List<MRDayPlanResponse> plans,
    DateTime? date,
  ) {
    if (date == null) return null;
    for (final plan in plans) {
      if (plan.planDate.year == date.year &&
          plan.planDate.month == date.month &&
          plan.planDate.day == date.day) {
        return plan;
      }
    }
    return null;
  }

  Future<void> _openCreateOrEditDialog({
    required DateTime date,
    MRDayPlanResponse? existingPlan,
  }) async {
    final mrId = selectedMrId;
    if (mrId == null || mrId.isEmpty) return;

    final teams = ref.read(teamListProvider);

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CreateEditPlanDialog(
        mrId: mrId,
        selectedDate: date,
        teams: teams,
        existingPlan: existingPlan,
        onSave: (submission) async {
          final notifier = ref.read(mrMonthTripPlanNotifierProvider.notifier);
          if (existingPlan != null) {
            await notifier.updatePlan(
              planId: existingPlan.id,
              asmId: submission.asmId,
              teamId: submission.teamId,
              mrId: mrId,
              planDate: date,
              activities: submission.activities,
            );
          } else {
            await notifier.createPlan(
              asmId: submission.asmId,
              teamId: submission.teamId,
              mrId: mrId,
              planDate: date,
              activities: submission.activities,
            );
          }
        },
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingPlan != null
                ? 'Trip plan updated successfully.'
                : 'Trip plan created successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _deletePlan(MRDayPlanResponse plan) async {
    final mrId = selectedMrId;
    if (mrId == null || mrId.isEmpty) return;

    try {
      await ref
          .read(mrMonthTripPlanNotifierProvider.notifier)
          .deletePlan(planId: plan.id, mrId: mrId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trip plan deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete plan: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = ref.watch(mrMonthTripPlanNotifierProvider);
    final mrList = ref.watch(mrListProvider);
    final selectedPlan = _findPlanForDate(plans, selectedDate);

    return Scaffold(
      key: _scaffoldKey,
      appBar: MedoricaAppBar(
        title: 'MR Month Trip Plan',
        subtitle: 'View and manage MR trip plans',
        showMenuButton: true,
        showLogo: false,
        showSubtitle: true,
        onMenuTap: _onMenuTap,
      ),
      drawer: Drawer(
        width: 320,
        child: SideNavBarDrawer(
          selectedKey: SideNavItemKeys.mrTripPlan,
          onItemTap: _onNavTap,
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            MRFilterCard(
              mrList: mrList,
              selectedMrId: selectedMrId,
              onMrChanged: (mrId) {
                setState(() {
                  selectedMrId = mrId;
                  selectedDate = null;
                });
                if (mrId.isNotEmpty) {
                  ref
                      .read(mrMonthTripPlanNotifierProvider.notifier)
                      .fetchPlans(mrId);
                }
              },
            ),
            if (selectedMrId != null && selectedMrId!.isNotEmpty)
              PlanCalendarCard(
                plans: plans,
                selectedDate: selectedDate,
                onDateSelected: (date) {
                  setState(() {
                    selectedDate = date;
                  });
                  final plan = _findPlanForDate(plans, date);
                  if (plan == null) {
                    _openCreateOrEditDialog(date: date);
                  }
                },
              ),
            if (selectedPlan != null)
              PlanDetailsCard(
                plan: selectedPlan,
                onEdit: () => _openCreateOrEditDialog(
                  date: selectedPlan.planDate,
                  existingPlan: selectedPlan,
                ),
                onDelete: () => _deletePlan(selectedPlan),
              )
            else if (selectedMrId != null &&
                selectedMrId!.isNotEmpty &&
                selectedDate != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ElevatedButton.icon(
                  onPressed: () =>
                      _openCreateOrEditDialog(date: selectedDate!),
                  icon: const Icon(Iconsax.calendar_add),
                  label: Text(
                    'Add Trip Plan for ${selectedDate!.day}/${selectedDate!.month}/${selectedDate!.year}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
