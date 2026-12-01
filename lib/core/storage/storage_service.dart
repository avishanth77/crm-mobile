import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

/// Persists sensitive auth tokens in secure storage and app preferences in SharedPreferences.
class StorageService {
  StorageService({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secureStorage;
  String? _cachedAccessToken;
  String? _cachedRefreshToken;

  Future<String?> _readSecure(String key) async {
    try {
      final value = await _secureStorage.read(key: key);
      if (value != null && value.isNotEmpty) return value;
    } catch (_) {
      // Fall back to SharedPreferences when secure storage fails
      // (e.g., WebCrypto OperationError on Flutter Web or corrupted keystore).
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeSecure(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
      // Remove any legacy/fallback plaintext copy once secure storage succeeds.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(key);
      } catch (_) {}
      return;
    } catch (_) {
      // Fall back to SharedPreferences only when secure storage fails
      // (e.g., WebCrypto OperationError on Flutter Web or corrupted keystore).
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {
      // Ignore SharedPreferences failures; in-memory cache still holds the token.
    }
  }

  Future<void> _deleteSecure(String key) async {
    try {
      await _secureStorage.delete(key: key);
    } catch (_) {
      // Ignore secure storage delete failures (e.g., OperationError).
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }

  Future<String?> getAccessToken() async {
    if (_cachedAccessToken != null && _cachedAccessToken!.isNotEmpty) {
      return _cachedAccessToken;
    }
    _cachedAccessToken = await _readSecure(StorageKeys.accessToken);
    return _cachedAccessToken;
  }

  Future<String?> getRefreshToken() async {
    if (_cachedRefreshToken != null && _cachedRefreshToken!.isNotEmpty) {
      return _cachedRefreshToken;
    }
    _cachedRefreshToken = await _readSecure(StorageKeys.refreshToken);
    return _cachedRefreshToken;
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _cachedAccessToken = accessToken;
    _cachedRefreshToken = refreshToken;
    await Future.wait([
      _writeSecure(StorageKeys.accessToken, accessToken),
      _writeSecure(StorageKeys.refreshToken, refreshToken),
    ]);
  }

  Future<void> saveAccessToken(String accessToken) async {
    _cachedAccessToken = accessToken;
    await _writeSecure(StorageKeys.accessToken, accessToken);
  }

  Future<void> clearAuthData() async {
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      _deleteSecure(StorageKeys.accessToken),
      _deleteSecure(StorageKeys.refreshToken),
      prefs.remove(StorageKeys.userData),
    ]);
  }

  Future<Map<String, dynamic>?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(StorageKeys.userData);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveCachedUser(Map<String, dynamic> userJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StorageKeys.userData, jsonEncode(userJson));
  }

  Future<bool> isBiometricsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(StorageKeys.biometricsEnabled) ?? false;
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(StorageKeys.biometricsEnabled, enabled);
  }

  /// Returns the validated production API base URL configured via environment.
  static String get resolvedBaseUrl {
    final sanitized = ApiConstants.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(sanitized);
    if (uri != null &&
        uri.hasScheme &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.hasAuthority &&
        uri.host.isNotEmpty) {
      return sanitized;
    }
    return 'https://ai-powered-crm-uhrh.onrender.com';
  }

  Future<String> getApiBaseUrl() async => resolvedBaseUrl;
}
