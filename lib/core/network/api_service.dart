import 'dart:async';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../data/storage/token_storage.dart';
import 'access_token.dart';

class _SequentialRequestInterceptor extends Interceptor {
  static const _completerKey = '__sequential_request_completer__';
  Future<void> _tail = Future<void>.value();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipSequentialQueue'] == true) {
      handler.next(options);
      return;
    }

    final previous = _tail;
    final completer = Completer<void>();
    options.extra[_completerKey] = completer;
    _tail = previous
        .catchError((_) {})
        .then((_) => completer.future)
        .catchError((_) {});

    await previous.catchError((_) {});
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    release(response.requestOptions);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.requestOptions.extra['holdSequentialQueue'] != true) {
      release(err.requestOptions);
    }
    handler.next(err);
  }

  void release(RequestOptions options) {
    final completer = options.extra.remove(_completerKey);
    if (completer is Completer<void> && !completer.isCompleted) {
      completer.complete();
    }
  }
}

class _BackendConcurrencyRetryInterceptor extends Interceptor {
  static const _retryCountKey = '__backend_concurrency_retry_count__';
  static const _needle =
      'A second operation started on this context before a previous asynchronous operation completed';
  static const _retryDelays = <Duration>[
    Duration(milliseconds: 650),
    Duration(milliseconds: 1400),
    Duration(milliseconds: 2400),
  ];

  bool _shouldRetry(DioException error) {
    final options = error.requestOptions;
    if (options.method.toUpperCase() != 'GET') {
      return false;
    }

    final retryCount = (options.extra[_retryCountKey] as int?) ?? 0;
    if (retryCount >= _retryDelays.length) {
      return false;
    }

    if (error.response?.statusCode != 500) {
      return false;
    }

    final path = options.path;
    final isSupportedPath =
        path.contains('/v1/TestProfileForPass') ||
        path.contains('/v1/StudentTimeTable') ||
        path.contains('/v1/User');
    if (!isSupportedPath) {
      return false;
    }

    final body = error.response?.data?.toString() ?? '';
    return body.contains(_needle);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_shouldRetry(err)) {
      handler.next(err);
      return;
    }

    final options = err.requestOptions;
    final retryCount = (options.extra[_retryCountKey] as int?) ?? 0;
    options.extra[_retryCountKey] = retryCount + 1;

    await Future<void>.delayed(_retryDelays[retryCount]);

    try {
      final response = await ApiClient().dio.fetch(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}

class ApiClient {
  ApiClient._internal();
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late Dio dio;
  final String baseUrl = 'https://papi.mrsu.ru';
  final _sequentialRequestInterceptor = _SequentialRequestInterceptor();
  final _backendConcurrencyRetryInterceptor =
      _BackendConcurrencyRetryInterceptor();

  bool _isLoggingOut = false;
  Future<void> Function()? _onUnauthorized;

  void setUnauthorizedHandler(Future<void> Function() handler) {
    _onUnauthorized = handler;
  }

  void init() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        contentType: 'application/json',
      ),
    );

    dio.interceptors.add(_sequentialRequestInterceptor);
    dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await TokenStorage.getAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final isUnauthorized = error.response?.statusCode == 401;
          final isRefreshRequest = error.requestOptions.path.contains(
            'OAuth/Token',
          );

          if (!isUnauthorized || isRefreshRequest) {
            handler.next(error);
            return;
          }

          final refreshToken = await TokenStorage.getRefreshToken();
          if (refreshToken == null || refreshToken.isEmpty) {
            log('LOG: Refresh token отсутствует в хранилище');
            await _forceLogout();
            handler.next(error);
            return;
          }

          try {
            error.requestOptions.extra['holdSequentialQueue'] = true;
            log('LOG: Токен истек, пытаюсь обновить через Refresh Token...');
            final newTokens = await _refreshTokens(refreshToken);
            await TokenStorage.saveTokens(newTokens);
            log('LOG: Токены успешно обновлены');

            final options = error.requestOptions;
            _sequentialRequestInterceptor.release(options);
            options.headers['Authorization'] = 'Bearer ${newTokens.accessToken}';
            options.extra.remove('holdSequentialQueue');
            options.extra['skipSequentialQueue'] = true;

            final response = await dio.fetch(options);
            handler.resolve(response);
          } catch (refreshError) {
            _sequentialRequestInterceptor.release(error.requestOptions);
            log('LOG: Ошибка при попытке обновить токен: $refreshError');
            await _forceLogout();
            handler.next(error);
          }
        },
      ),
    );
    dio.interceptors.add(_backendConcurrencyRetryInterceptor);

    dio.interceptors.add(LogInterceptor(responseBody: true, requestBody: true));
  }

  Future<AccessToken> _refreshTokens(String refreshToken) async {
    final refreshDio = Dio(BaseOptions(baseUrl: 'https://p.mrsu.ru/'));

    try {
      final response = await refreshDio.post(
        'OAuth/Token',
        data: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
          'client_id': dotenv.env['CLIENT_ID'],
          'client_secret': dotenv.env['CLIENT_SECRET'],
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );

      return AccessToken.fromJson(response.data);
    } on DioException catch (error) {
      log(
        'LOG: Ошибка сервера при refresh_token: ${error.response?.statusCode}',
      );
      rethrow;
    }
  }

  Future<void> _forceLogout() async {
    if (_isLoggingOut) return;
    _isLoggingOut = true;

    log('LOG: Принудительный выход из системы');
    if (_onUnauthorized != null) {
      await _onUnauthorized!.call();
    } else {
      await TokenStorage.logout();
    }

    Future.delayed(const Duration(seconds: 3), () => _isLoggingOut = false);
  }
}
