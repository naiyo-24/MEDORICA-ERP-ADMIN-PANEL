import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../../services/api_url.dart';
import '../../models/mr_monthly_plan.dart';

class MRMonthPlanService {
  final Dio _dio;

  MRMonthPlanService()
      : _dio = Dio(
          BaseOptions(
            baseUrl: ApiUrl.baseUrl,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        )..interceptors.add(PrettyDioLogger());

  Future<List<MonthlyPlan>> getAllPlans() async {
    final response = await _dio.get(ApiUrl.mrMonthlyPlanGetAll);
    return (response.data as List)
        .map((e) => MonthlyPlan.fromJson(e))
        .toList();
  }

  Future<List<MRDayPlanResponse>> getPlansByMr(String mrId) async {
    final response = await _dio.get(ApiUrl.mrMonthlyPlanGetByMr(mrId));
    return (response.data as List)
        .map((e) => MRDayPlanResponse.fromJson(e))
        .toList();
  }

  Future<MRDayPlanResponse> getPlanByMrAndDate(String mrId, String planDate) async {
    final response = await _dio.get(ApiUrl.mrMonthlyPlanGetByMrAndDate(mrId, planDate));
    return MRDayPlanResponse.fromJson(response.data);
  }

  Future<void> createPlan({
    required String asmId,
    required int teamId,
    required String mrId,
    required DateTime planDate,
    required List<Activity> activities,
    String status = 'active',
  }) async {
    await _dio.post(
      ApiUrl.mrMonthlyPlanPost,
      data: _buildPayload(
        asmId: asmId,
        teamId: teamId,
        mrId: mrId,
        planDate: planDate,
        activities: activities,
        status: status,
      ),
    );
  }

  Future<void> updatePlan({
    required int planId,
    required String asmId,
    required int teamId,
    required String mrId,
    required DateTime planDate,
    required List<Activity> activities,
    String status = 'active',
  }) async {
    await _dio.put(
      ApiUrl.mrMonthlyPlanUpdateById(planId),
      data: _buildPayload(
        asmId: asmId,
        teamId: teamId,
        mrId: mrId,
        planDate: planDate,
        activities: activities,
        status: status,
      ),
    );
  }

  Future<void> deletePlan(int planId) async {
    await _dio.delete(ApiUrl.mrMonthlyPlanDeleteById(planId));
  }

  Map<String, dynamic> _buildPayload({
    required String asmId,
    required int teamId,
    required String mrId,
    required DateTime planDate,
    required List<Activity> activities,
    required String status,
  }) {
    final formattedDate =
        '${planDate.year}-${planDate.month.toString().padLeft(2, '0')}-${planDate.day.toString().padLeft(2, '0')}';
    return {
      'asm_id': asmId,
      'team_id': teamId,
      'plan_date': formattedDate,
      'status': status,
      'member_day_plans': [
        {
          'mr_id': mrId,
          'activities': activities.map((a) => a.toJson()).toList(),
        },
      ],
    };
  }
}
