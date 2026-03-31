import 'dart:developer';

import 'package:dio/dio.dart';

import 'package:eios/core/exceptions/app_exceptions.dart';
import 'package:eios/core/network/api_service.dart';
import 'package:eios/data/models/session_question.dart';
import 'package:eios/data/models/test_profile_for_pass.dart';
import 'package:eios/data/models/test_session.dart';
import 'package:eios/data/models/test_session_result.dart';

class TestsRepository {
  final _dio = ApiClient().dio;
  final Map<String, Future<List<TestProfileForPass>>> _testsRequests = {};
  static const _backendConcurrencyNeedle =
      'A second operation started on this context before a previous asynchronous operation completed';
  static const _backendConcurrencyDelays = <Duration>[
    Duration(milliseconds: 700),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 7),
  ];

  Future<List<TestProfileForPass>> getTestsForPass({
    required bool archive,
    int? count,
    int? offset,
  }) async {
    final requestKey = 'archive=$archive|count=${count ?? ''}|offset=${offset ?? ''}';
    final existing = _testsRequests[requestKey];
    if (existing != null) {
      return existing;
    }

    final future = _fetchTestsForPass(
      archive: archive,
      count: count,
      offset: offset,
    );
    _testsRequests[requestKey] = future;

    try {
      return await future;
    } finally {
      if (identical(_testsRequests[requestKey], future)) {
        _testsRequests.remove(requestKey);
      }
    }
  }

  Future<List<TestProfileForPass>> _fetchTestsForPass({
    required bool archive,
    int? count,
    int? offset,
  }) async {
    final queryParameters = {
      'archive': archive,
      if (count != null) 'count': count,
      if (offset != null) 'offset': offset,
    };

    log(
      'TESTS REQUEST -> GET /v1/TestProfileForPass, params: $queryParameters',
    );

    try {
      final response = await _getTestsForPassWithRetry(
        queryParameters: queryParameters,
      );

      final data = response.data;
      final itemsCount = data is List ? data.length : 0;
      log(
        'TESTS RESPONSE <- GET /v1/TestProfileForPass, status: ${response.statusCode}, items: $itemsCount, body: $data',
      );

      if (data is! List) {
        return [];
      }

      return data
          .map(
            (item) =>
                TestProfileForPass.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on DioException catch (error) {
      log(
        'TESTS ERROR <- GET /v1/TestProfileForPass, status: ${error.response?.statusCode}, body: ${error.response?.data}, message: ${error.message}',
      );
      throw _handleError(error);
    } catch (error) {
      log('TESTS ERROR <- GET /v1/TestProfileForPass, message: $error');
      rethrow;
    }
  }

  Future<Response<dynamic>> _getTestsForPassWithRetry({
    required Map<String, dynamic> queryParameters,
  }) async {
    DioException? lastError;

    for (var attempt = 0; attempt <= _backendConcurrencyDelays.length; attempt++) {
      try {
        return await _dio.get(
          '/v1/TestProfileForPass',
          queryParameters: queryParameters,
          options: Options(
            receiveTimeout: const Duration(seconds: 45),
            sendTimeout: const Duration(seconds: 15),
          ),
        );
      } on DioException catch (error) {
        lastError = error;
        if (!_isBackendConcurrencyError(error) ||
            attempt == _backendConcurrencyDelays.length) {
          rethrow;
        }

        final delay = _backendConcurrencyDelays[attempt];
        log(
          'TESTS RETRY -> GET /v1/TestProfileForPass after ${delay.inMilliseconds}ms because backend context is busy',
        );
        await Future<void>.delayed(delay);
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

  Future<TestSession> createSession({required int profileId}) async {
    log('TESTS REQUEST -> POST /v1/Session, params: {profileId: $profileId}');

    try {
      final response = await _dio.post(
        '/v1/Session',
        queryParameters: {'profileId': profileId},
      );

      log(
        'TESTS RESPONSE <- POST /v1/Session, status: ${response.statusCode}, body: ${response.data}',
      );
      return TestSession.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      log(
        'TESTS ERROR <- POST /v1/Session, status: ${error.response?.statusCode}, body: ${error.response?.data}, message: ${error.message}',
      );
      throw _handleError(error);
    }
  }

  Future<TestSession> getSession({required int sessionId}) async {
    log('TESTS REQUEST -> GET /v1/Session/$sessionId');

    try {
      final response = await _dio.get('/v1/Session/$sessionId');
      log(
        'TESTS RESPONSE <- GET /v1/Session/$sessionId, status: ${response.statusCode}, body: ${response.data}',
      );
      return TestSession.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      log(
        'TESTS ERROR <- GET /v1/Session/$sessionId, status: ${error.response?.statusCode}, body: ${error.response?.data}, message: ${error.message}',
      );
      throw _handleError(error);
    }
  }

  Future<SessionQuestion> getSessionQuestion({required int questionId}) async {
    log('TESTS REQUEST -> GET /v1/SessionQuestion/$questionId');

    try {
      final response = await _dio.get(
        '/v1/SessionQuestion/$questionId',
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 15),
        ),
      );
      log(
        'TESTS RESPONSE <- GET /v1/SessionQuestion/$questionId, status: ${response.statusCode}, body: ${response.data}',
      );
      return SessionQuestion.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      log(
        'TESTS ERROR <- GET /v1/SessionQuestion/$questionId, status: ${error.response?.statusCode}, body: ${error.response?.data}, message: ${error.message}',
      );
      throw _handleError(error);
    }
  }

  Future<void> saveSessionQuestion({required SessionQuestion question}) async {
    final payload = question.toPassJson();
    log('TESTS SAVE SKIPPED -> PUT /v1/SessionQuestion, body: $payload');
  }

  Future<TestSessionResult> finishSession({required int sessionId}) async {
    log(
      'TESTS REQUEST -> POST /v1/TestPoolResult, params: {sessionId: $sessionId}',
    );

    try {
      final response = await _dio.post(
        '/v1/TestPoolResult',
        queryParameters: {'sessionId': sessionId},
      );
      log(
        'TESTS RESPONSE <- POST /v1/TestPoolResult, status: ${response.statusCode}, body: ${response.data}',
      );
      return TestSessionResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      log(
        'TESTS ERROR <- POST /v1/TestPoolResult, status: ${error.response?.statusCode}, body: ${error.response?.data}, message: ${error.message}',
      );
      throw _handleError(error);
    }
  }

  AppException _handleError(DioException error) {
    final statusCode = error.response?.statusCode;
    final message =
        error.response?.data?['message'] ??
        error.response?.data?.toString() ??
        error.message;

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return AppException(
        'Сервер слишком долго отвечает. Попробуйте снова через несколько секунд.',
        statusCode,
      );
    }

    switch (statusCode) {
      case 400:
        return BadRequestException(message ?? 'Некорректный запрос');
      case 403:
        return ForbiddenException(message ?? 'Нет доступа к тестам');
      case 404:
        return NotFoundException(message ?? 'Тесты не найдены');
      case 500:
        return AppException(
          'Сервер не успел обработать или сохранить ответ. Попробуйте еще раз.',
          statusCode,
        );
      default:
        return AppException(message ?? 'Произошла ошибка', statusCode);
    }
  }
}
