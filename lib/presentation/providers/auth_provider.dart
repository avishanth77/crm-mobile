import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/constants/api_constants.dart';
import '../../core/storage/storage_service.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import 'core_providers.dart';

class AuthState {
  final AppUser? user;
  final bool isLoading;
  final String serverUrl;
  final bool isBiometricsSupported;
  final bool isBiometricsEnabled;

  const AuthState({
    this.user,
    this.isLoading = true,
    this.serverUrl = ApiConstants.liveServerUrl,
    this.isBiometricsSupported = false,
    this.isBiometricsEnabled = false,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    bool? isLoading,
    String? serverUrl,
    bool? isBiometricsSupported,
    bool? isBiometricsEnabled,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      serverUrl: serverUrl ?? this.serverUrl,
      isBiometricsSupported:
          isBiometricsSupported ?? this.isBiometricsSupported,
      isBiometricsEnabled: isBiometricsEnabled ?? this.isBiometricsEnabled,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier({
    required StorageService storage,
    required AuthRepository authRepo,
  })  : _storage = storage,
        _authRepo = authRepo,
        super(const AuthState()) {
    _init();
  }

  final StorageService _storage;
  final AuthRepository _authRepo;
  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<void> _init() async {
    try {
      final url = await _storage.getApiBaseUrl();
      bool bioSupported = false;
      try {
        final canCheck = await _localAuth.canCheckBiometrics;
        final isSupported = await _localAuth.isDeviceSupported();
        bioSupported = canCheck && isSupported;
      } catch (_) {
        bioSupported = false;
      }
      final bioEnabled = await _storage.isBiometricsEnabled();

      final token = await _storage.getAccessToken();
      final cachedUser = await _storage.getCachedUser();

      AppUser? restoredUser;
      if (token != null && token.isNotEmpty && cachedUser != null) {
        restoredUser = AppUser.fromJson(cachedUser);
      }

      state = state.copyWith(
        user: restoredUser,
        serverUrl: url,
        isBiometricsSupported: bioSupported,
        isBiometricsEnabled: bioEnabled,
        isLoading: false,
      );

      // Refresh user profile in background if authenticated
      if (restoredUser != null) {
        try {
          final fresh = await _authRepo.getMe();
          await _storage.saveCachedUser(fresh.toJson());
          state = state.copyWith(user: fresh);
        } catch (_) {
          // Keep cached user when offline
        }
      }
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> login(String email, String password) async {
    final res = await _authRepo.login(email, password);
    await _storage.saveTokens(
      accessToken: res.access,
      refreshToken: res.refresh,
    );
    await _storage.saveCachedUser(res.user.toJson());
    state = state.copyWith(user: res.user);
  }

  Future<bool> loginWithBiometrics() async {
    if (!state.isBiometricsSupported || !state.isBiometricsEnabled) {
      return false;
    }
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock Texol CRM',
        options: const AuthenticationOptions(biometricOnly: false),
      );
      if (!authenticated) return false;

      final token = await _storage.getAccessToken();
      final cached = await _storage.getCachedUser();
      if (token != null && token.isNotEmpty && cached != null) {
        state = state.copyWith(user: AppUser.fromJson(cached));
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true);
    try {
      final refresh = await _storage.getRefreshToken();
      await _authRepo.logout(refresh);
    } finally {
      await _storage.clearAuthData();
      state = state.copyWith(clearUser: true, isLoading: false);
    }
  }

  void handleSessionExpired() {
    state = state.copyWith(clearUser: true, isLoading: false);
  }

  Future<void> updateServerUrl(String url) async {
    await _storage.setApiBaseUrl(url);
    final updated = await _storage.getApiBaseUrl();
    state = state.copyWith(serverUrl: updated);
  }

  Future<void> toggleBiometrics(bool enabled) async {
    await _storage.setBiometricsEnabled(enabled);
    state = state.copyWith(isBiometricsEnabled: enabled);
  }

  Future<void> refreshUser() async {
    try {
      final fresh = await _authRepo.getMe();
      await _storage.saveCachedUser(fresh.toJson());
      state = state.copyWith(user: fresh);
    } catch (_) {}
  }
}

final StateNotifierProvider<AuthNotifier, AuthState> authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    storage: ref.watch(storageServiceProvider),
    authRepo: ref.watch(authRepositoryProvider),
  );
});
