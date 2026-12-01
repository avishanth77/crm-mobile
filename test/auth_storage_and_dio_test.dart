import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:texol_mobile_crm/core/constants/api_constants.dart';
import 'package:texol_mobile_crm/core/network/dio_client.dart';
import 'package:texol_mobile_crm/core/storage/storage_service.dart';

class _FailingSecureStorage extends FlutterSecureStorage {
  const _FailingSecureStorage();

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw StateError('OperationError');
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw StateError('OperationError');
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw StateError('OperationError');
  }
}

class _WorkingSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async =>
      _store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

class _StubAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  int statusCode = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromString(
      jsonEncode({'ok': statusCode < 400}),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _ThrowingTokenStorage extends StorageService {
  @override
  Future<String?> getAccessToken() async {
    throw StateError('OperationError');
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('StorageService secure storage fallback', () {
    test('falls back to SharedPreferences when secure storage throws', () async {
      final storage = StorageService(
        secureStorage: const _FailingSecureStorage(),
      );

      await storage.saveTokens(
        accessToken: 'access-123',
        refreshToken: 'refresh-456',
      );

      expect(await storage.getAccessToken(), 'access-123');
      expect(await storage.getRefreshToken(), 'refresh-456');

      // New instance with empty memory cache still reads from SharedPreferences fallback.
      final freshStorage = StorageService(
        secureStorage: const _FailingSecureStorage(),
      );
      expect(await freshStorage.getAccessToken(), 'access-123');
      expect(await freshStorage.getRefreshToken(), 'refresh-456');

      await freshStorage.clearAuthData();
      expect(await freshStorage.getAccessToken(), isNull);
      expect(await freshStorage.getRefreshToken(), isNull);
    });

    test('does not persist plaintext tokens in SharedPreferences when secure storage works', () async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.accessToken: 'stale-plaintext-access',
        StorageKeys.refreshToken: 'stale-plaintext-refresh',
      });
      final secure = _WorkingSecureStorage();
      final storage = StorageService(secureStorage: secure);

      await storage.saveTokens(
        accessToken: 'secure-access',
        refreshToken: 'secure-refresh',
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.accessToken), isNull);
      expect(prefs.getString(StorageKeys.refreshToken), isNull);
      expect(await storage.getAccessToken(), 'secure-access');
      expect(await storage.getRefreshToken(), 'secure-refresh');
    });
  });

  group('StorageService.resolvedBaseUrl', () {
    test('returns a valid HTTPS production base URL', () async {
      final storage = StorageService(secureStorage: _WorkingSecureStorage());
      final url = await storage.getApiBaseUrl();

      final uri = Uri.parse(url);
      expect(uri.scheme, 'https');
      expect(uri.host, isNotEmpty);
      expect(url.endsWith('/'), isFalse);
    });
  });

  group('DioClient request interceptor', () {
    test('skips Authorization header and token read on login endpoint', () async {
      final adapter = _StubAdapter();
      final client = DioClient(storageService: _ThrowingTokenStorage());
      client.dio.httpClientAdapter = adapter;

      await client.dio.post<Map<String, dynamic>>(
        ApiConstants.login,
        data: {'email': 'a@b.com', 'password': 'pw'},
      );

      expect(adapter.lastOptions?.headers['Authorization'], isNull);
    });

    test('attaches Authorization header on authenticated endpoints', () async {
      final storage = StorageService(
        secureStorage: const _FailingSecureStorage(),
      );
      await storage.saveTokens(
        accessToken: 'jwt-token',
        refreshToken: 'jwt-refresh',
      );

      final adapter = _StubAdapter();
      final client = DioClient(storageService: storage);
      client.dio.httpClientAdapter = adapter;

      await client.dio.get<Map<String, dynamic>>(ApiConstants.me);

      expect(adapter.lastOptions?.headers['Authorization'], 'Bearer jwt-token');
    });

    test('calls onSessionExpired and clears auth data on 401 without refresh token', () async {
      final storage = StorageService(secureStorage: _WorkingSecureStorage());
      await storage.saveAccessToken('expired-access');

      var expiredCalled = false;
      final adapter = _StubAdapter()..statusCode = 401;
      final client = DioClient(
        storageService: storage,
        onSessionExpired: () => expiredCalled = true,
      );
      client.dio.httpClientAdapter = adapter;

      await expectLater(
        client.dio.get<Map<String, dynamic>>(ApiConstants.me),
        throwsA(isA<DioException>()),
      );

      expect(expiredCalled, isTrue);
      expect(await storage.getAccessToken(), isNull);
    });
  });
}
