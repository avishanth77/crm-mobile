import 'dart:async';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../storage/storage_service.dart';

/// Configured Dio HTTP client with dynamic baseUrl resolution and queued 401 JWT refresh.
class DioClient {
  DioClient({
    required StorageService storageService,
    void Function()? onSessionExpired,
  })  : _storage = storageService,
        _onSessionExpired = onSessionExpired {
    _dio = Dio(
      BaseOptions(
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      QueuedInterceptorsWrapper(
        onRequest: _onRequest,
        onError: _onError,
      ),
    );
  }

  final StorageService _storage;
  final void Function()? _onSessionExpired;
  late final Dio _dio;

  Dio get dio => _dio;

  Future<void> _onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.baseUrl = await _storage.getApiBaseUrl();
    final path = options.path;
    final isAuthEndpoint =
        path.contains(ApiConstants.login) || path.contains(ApiConstants.refresh);
    if (!isAuthEndpoint) {
      try {
        final token = await _storage.getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
      } catch (_) {
        // Proceed without Authorization header if token retrieval fails.
      }
    }
    handler.next(options);
  }

  Future<void> _onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    final path = requestOptions.path;

    // Avoid refresh loops on auth endpoints
    if (path.contains(ApiConstants.login) ||
        path.contains(ApiConstants.refresh)) {
      handler.next(err);
      return;
    }

    final isUnauthorized = err.response?.statusCode == 401;
    final alreadyRetried = requestOptions.extra['_retry'] == true;

    if (!isUnauthorized || alreadyRetried) {
      handler.next(err);
      return;
    }

    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _storage.clearAuthData();
        _onSessionExpired?.call();
        handler.next(err);
        return;
      }

      final baseUrl = await _storage.getApiBaseUrl();
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: ApiConstants.connectTimeout,
          receiveTimeout: ApiConstants.receiveTimeout,
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      final refreshResponse = await refreshDio.post<Map<String, dynamic>>(
        ApiConstants.refresh,
        data: {'refresh': refreshToken},
      );

      final responseData = refreshResponse.data;
      final newAccess = (responseData?['access'] ??
              (responseData?['data'] as Map?)?['access'])
          ?.toString();

      if (newAccess == null || newAccess.isEmpty) {
        throw Exception('Invalid refresh response');
      }

      await _storage.saveAccessToken(newAccess);

      requestOptions.extra['_retry'] = true;
      requestOptions.headers['Authorization'] = 'Bearer $newAccess';
      requestOptions.baseUrl = baseUrl;

      final retryResponse = await _dio.fetch<dynamic>(requestOptions);
      handler.resolve(retryResponse);
    } catch (_) {
      await _storage.clearAuthData();
      _onSessionExpired?.call();
      handler.next(err);
    }
  }
}
