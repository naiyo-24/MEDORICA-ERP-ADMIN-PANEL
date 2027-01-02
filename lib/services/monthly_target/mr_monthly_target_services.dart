import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../../models/monthly_target/mr_monthly_target.dart';
import '../api_url.dart';

class MRMonthlyTargetException implements Exception {
  const MRMonthlyTargetException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MRMonthlyTargetServices {
  MRMonthlyTargetServices({Dio? dio}) : _dio = dio ?? _buildDio();

  final Dio _dio;

  static Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiUrl.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: const {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
        compact: true,
      ),
    );

    return dio;
  }

  Future<MRMonthlyTarget> postOrUpdate({
    required String mrId,
    required int month,
    required int year,
    double? openingTargetRupees,
  }) async {
    final formMap = <String, dynamic>{
      'mr_id': mrId,
      'month': month,
      'year': year,
    };
    if (openingTargetRupees != null) {
      formMap['opening_target_rupees'] = openingTargetRupees;
    }

    try {
      final response = await _dio.post<dynamic>(
        ApiUrl.mrMonthlyTargetPostOrUpdate,
        data: FormData.fromMap(formMap),
      );
      return MRMonthlyTarget.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw MRMonthlyTargetException(_extractErrorMessage(e));
    }
  }

  Future<MRMonthlyTarget?> getByMrYearMonth(
    String mrId,
    int year,
    int month,
  ) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiUrl.mrMonthlyTargetGetByMrYearMonth(mrId, year, month),
      );
      if (response.data is! Map) {
        return null;
      }
      return MRMonthlyTarget.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      throw MRMonthlyTargetException(_extractErrorMessage(e));
    }
  }

  Future<List<MRMonthlyTarget>> getByMr(String mrId) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiUrl.mrMonthlyTargetGetByMr(mrId),
      );
      final payload = response.data;
      if (payload is! List) return const [];
      return payload
          .whereType<Map>()
          .map((e) => MRMonthlyTarget.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } on DioException catch (e) {
      throw MRMonthlyTargetException(_extractErrorMessage(e));
    }
  }

  Future<List<MRMonthlyTarget>> getAll() async {
    try {
      final response = await _dio.get<dynamic>(ApiUrl.mrMonthlyTargetGetAll);
      final payload = response.data;
      if (payload is! List) return const [];
      return payload
          .whereType<Map>()
          .map((e) => MRMonthlyTarget.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } on DioException catch (e) {
      throw MRMonthlyTargetException(_extractErrorMessage(e));
    }
  }

  String _extractErrorMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] != null) {
      return data['detail'].toString();
    }
    if (data is String && data.isNotEmpty) {
      return data;
    }
    return e.message ?? 'Request failed. Please try again.';
  }
}
