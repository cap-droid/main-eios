import 'package:dio/dio.dart';

import 'package:eios/core/network/api_service.dart';
import 'package:eios/data/models/user_model.dart';

class UserRepository {
  final _dio = ApiClient().dio;
  static const _backendConcurrencyNeedle =
      'A second operation started on this context before a previous asynchronous operation completed';
  static const _backendConcurrencyDelays = <Duration>[
    Duration(milliseconds: 700),
    Duration(seconds: 2),
    Duration(seconds: 4),
  ];

  Future<UserModel> getUserProfile() async {
    try {
      final response = await _getUserProfileWithRetry();
      return UserModel.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<Response<dynamic>> _getUserProfileWithRetry() async {
    DioException? lastError;

    for (var attempt = 0; attempt <= _backendConcurrencyDelays.length; attempt++) {
      try {
        return await _dio.get('/v1/User');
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
}
