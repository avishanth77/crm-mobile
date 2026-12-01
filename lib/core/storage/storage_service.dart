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
  String? _cachedBaseUrl;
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
    } catch (_) {
      // Ignore secure storage write failures and persist via SharedPreferences fallback.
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

  Future<String> getApiBaseUrl() async {
    if (_cachedBaseUrl != null) return _cachedBaseUrl!;

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(StorageKeys.serverUrl);
    if (saved != null && saved.trim().isNotEmpty) {
      final sanitized = saved.trim().replaceAll(RegExp(r'/+$'), '');
      // Auto-upgrade legacy local dev URLs to live Render backend
      if (sanitized == 'http://localhost:8000' ||
          sanitized == 'http://10.0.2.2:8000' ||
          sanitized == 'http://192.168.1.36:8000' ||
          sanitized.contains('10.0.2.2')) {
        _cachedBaseUrl = ApiConstants.liveServerUrl;
        await prefs.setString(StorageKeys.serverUrl, _cachedBaseUrl!);
        return _cachedBaseUrl!;
      }
      _cachedBaseUrl = sanitized;
      return _cachedBaseUrl!;
    }

    _cachedBaseUrl = ApiConstants.liveServerUrl;
    return _cachedBaseUrl!;
  }

  Future<void> setApiBaseUrl(String url) async {
    final sanitized = url.trim().replaceAll(RegExp(r'/+$'), '');
    _cachedBaseUrl = sanitized.isEmpty ? ApiConstants.liveServerUrl : sanitized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(StorageKeys.serverUrl, _cachedBaseUrl!);
  }
}
