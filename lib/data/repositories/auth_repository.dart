import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../../core/storage/storage_service.dart';
import '../models/user_model.dart';

class AuthRepository {
  AuthRepository({
    required Dio dio,
    required StorageService storageService,
  })  : _dio = dio,
        _storage = storageService;

  final Dio _dio;
  final StorageService _storage;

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

  Future<({bool success, String message})> testConnection([String? testUrl]) async {
    final url = (testUrl != null && testUrl.trim().isNotEmpty)
        ? testUrl.trim().replaceAll(RegExp(r'/+$'), '')
        : await _storage.getApiBaseUrl();

    final probeDio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
        validateStatus: (_) => true,
      ),
    );

    try {
      final res = await probeDio.request<dynamic>(
        '$url${ApiConstants.login}',
        options: Options(method: 'OPTIONS'),
      );
      if (res.statusCode == 200 || res.statusCode == 405 || res.statusCode == 204) {
        return (success: true, message: 'Server reached successfully!');
      }
      return (
        success: false,
        message: 'Unexpected status code: ${res.statusCode}',
      );
    } catch (e) {
      try {
        final res2 = await probeDio.get<dynamic>('$url${ApiConstants.login}');
        if (res2.statusCode == 405 ||
            res2.statusCode == 200 ||
            res2.statusCode == 400) {
          return (success: true, message: 'Server reached successfully!');
        }
      } catch (_) {}
      return (
        success: false,
        message: 'Cannot connect to backend server. Check URL and network.',
      );
    }
  }
}
