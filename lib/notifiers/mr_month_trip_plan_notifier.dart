import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/mr_monthly_plan.dart';
import '../providers/mr_month_trip_plan_provider.dart';

class MRMonthTripPlanNotifier extends Notifier<List<MRDayPlanResponse>> {
  @override
  List<MRDayPlanResponse> build() {
    return [];
  }

  Future<void> fetchPlans(String mrId) async {
    final service = ref.read(mrMonthPlanServiceProvider);
    final plans = await service.getPlansByMr(mrId);
    state = plans;
  }

  Future<void> createPlan({
    required String asmId,
    required int teamId,
    required String mrId,
    required DateTime planDate,
    required List<Activity> activities,
  }) async {
    final service = ref.read(mrMonthPlanServiceProvider);
    await service.createPlan(
      asmId: asmId,
      teamId: teamId,
      mrId: mrId,
      planDate: planDate,
      activities: activities,
    );
    await fetchPlans(mrId);
  }

  Future<void> updatePlan({
    required int planId,
    required String asmId,
    required int teamId,
    required String mrId,
    required DateTime planDate,
    required List<Activity> activities,
  }) async {
    final service = ref.read(mrMonthPlanServiceProvider);
    await service.updatePlan(
      planId: planId,
      asmId: asmId,
      teamId: teamId,
      mrId: mrId,
      planDate: planDate,
      activities: activities,
    );
    await fetchPlans(mrId);
  }

  Future<void> deletePlan({
    required int planId,
    required String mrId,
  }) async {
    final service = ref.read(mrMonthPlanServiceProvider);
    await service.deletePlan(planId);
    await fetchPlans(mrId);
  }

  void clear() {
    state = [];
  }
}

final mrMonthTripPlanNotifierProvider = NotifierProvider<MRMonthTripPlanNotifier, List<MRDayPlanResponse>>(
  MRMonthTripPlanNotifier.new,
);
