import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eios/core/network/access_token.dart';
import 'package:eios/data/repositories/user_repository.dart';
import 'package:eios/data/storage/token_storage.dart';

class AuthRepository {
  AuthRepository({UserRepository? userRepository})
    : _userRepository = userRepository ?? UserRepository();

  static const _userIdKey = 'user_id';

  final UserRepository _userRepository;
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://p.mrsu.ru/',
      connectTimeout: const Duration(seconds: 15),
      contentType: Headers.formUrlEncodedContentType,
    ),
  );

  Future<bool> login(String username, String password) async {
    try {
      final response = await _dio.post(
        'OAuth/Token',
        data: {
          'username': username,
          'password': password,
          'grant_type': 'password',
          'client_id': dotenv.env['CLIENT_ID'],
          'client_secret': dotenv.env['CLIENT_SECRET'],
        },
      );

      if (response.statusCode != 200 || response.data == null) {
        return false;
      }

      final tokens = AccessToken.fromJson(response.data);
      await TokenStorage.saveTokens(tokens);
      await _persistCurrentUserId();

      log('LOG: Авторизация успешна');
      return true;
    } on DioException catch (error) {
      log('Ошибка авторизации: ${error.response?.data ?? error.message}');
      return false;
    } catch (error) {
      log('Непредвиденная ошибка: $error');
      return false;
    }
  }

  Future<bool> isAuthorized() => TokenStorage.isAuthorized();

  Future<void> logout() async {
    await TokenStorage.logout();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
  }

  Future<String?> getSavedUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<void> _persistCurrentUserId() async {
    final userModel = await _userRepository.getUserProfile();
    final userId = userModel.id;
    if (userId == null || userId.isEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
  }
}
