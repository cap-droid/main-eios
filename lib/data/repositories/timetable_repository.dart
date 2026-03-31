import 'package:dio/dio.dart';

import 'package:eios/core/network/api_service.dart';
import 'package:eios/data/models/student_rating_plan.dart';
import 'package:eios/data/models/student_time_table.dart';

class TimetableRepository {
  final _dio = ApiClient().dio;
  final Map<String, Future<List<StudentTimeTable>>> _timetableRequests = {};
  static const _backendConcurrencyNeedle =
      'A second operation started on this context before a previous asynchronous operation completed';
  static const _backendConcurrencyDelays = <Duration>[
    Duration(milliseconds: 700),
    Duration(seconds: 2),
    Duration(seconds: 4),
  ];

  Future<List<StudentTimeTable>> getStudentTimeTable({
    required String date,
  }) async {
    final existing = _timetableRequests[date];
    if (existing != null) {
      return existing;
    }

    final future = _fetchStudentTimeTable(date);
    _timetableRequests[date] = future;

    try {
      return await future;
    } finally {
      if (identical(_timetableRequests[date], future)) {
        _timetableRequests.remove(date);
      }
    }
  }

  Future<List<StudentTimeTable>> _fetchStudentTimeTable(String date) async {
    try {
      final response = await _getStudentTimeTableWithRetry(date: date);

      if (response.data is! List) {
        return [];
      }

      return (response.data as List)
          .map((e) => StudentTimeTable.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 500) {
        throw Exception('Сервер временно недоступен. Попробуйте позже.');
      }
      rethrow;
    }
  }

  Future<Response<dynamic>> _getStudentTimeTableWithRetry({
    required String date,
  }) async {
    DioException? lastError;

    for (var attempt = 0; attempt <= _backendConcurrencyDelays.length; attempt++) {
      try {
        return await _dio.get(
          '/v1/StudentTimeTable',
          queryParameters: {'date': date},
        );
      } on DioException catch (error) {
        lastError = error;
        if (!_isBackendConcurrencyError(error) ||
            attempt == _backendConcurrencyDelays.length) {
          rethrow;
        }

        await Future<void>.delayed(_backendConcurrencyDelays[attempt]);
      }
    }

    throw lastError!;
  }

  bool _isBackendConcurrencyError(DioException error) {
    if (error.response?.statusCode != 500) {
      return false;
    }

    final body = error.response?.data?.toString() ?? '';
    return body.contains(_backendConcurrencyNeedle);
  }

  Future<StudentRatingPlan> getRatingPlan(int disciplineId) async {
    try {
      final response = await _dio.get(
        '/v2/StudentRatingPlan/',
        queryParameters: {'id': disciplineId},
      );

      if (response.statusCode == 200) {
        return StudentRatingPlan.fromJson(response.data);
      }

      throw Exception('Ошибка сервера: ${response.statusCode}');
    } catch (e) {
      throw Exception('Не удалось загрузить рейтинг-план: $e');
    }
  }
}
