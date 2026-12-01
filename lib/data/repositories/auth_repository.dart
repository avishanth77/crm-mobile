import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../models/user_model.dart';

class AuthRepository {
  AuthRepository({
    required Dio dio,
  }) : _dio = dio;

  final Dio _dio;

  Future<LoginResponse> login(String email, String password) async {
    try {
      final ident = email.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        ApiConstants.login,
        data: {
          'email': ident,
          'username': ident,
          'password': password,
        },
      );
      final raw = response.data ?? const {};
      final payload =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return LoginResponse.fromJson(payload);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<AppUser> getMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiConstants.me);
      final raw = response.data ?? const {};
      final payload =
          raw['data'] is Map<String, dynamic> ? raw['data'] as Map<String, dynamic> : raw;
      return AppUser.fromJson(payload);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> logout(String? refreshToken) async {
    if (refreshToken == null || refreshToken.isEmpty) return;
    try {
      await _dio.post<void>(
        ApiConstants.logout,
        data: {'refresh': refreshToken},
      );
    } catch (_) {
      // Ignore network errors during logout; local tokens are cleared regardless.
    }
  }
}
