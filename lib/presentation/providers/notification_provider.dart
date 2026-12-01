import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/notification_model.dart';
import '../../data/repositories/notification_repository.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

class NotificationsState {
  final List<AppNotification> items;
  final int unreadCount;
  final bool isLoading;
  final String? errorMessage;

  const NotificationsState({
    this.items = const [],
    this.unreadCount = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  NotificationsState copyWith({
    List<AppNotification>? items,
    int? unreadCount,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier(this._repo) : super(const NotificationsState());

  final NotificationRepository _repo;

  Future<void> refreshUnreadCount() async {
    final count = await _repo.getUnreadCount();
    if (!mounted) return;
    state = state.copyWith(unreadCount: count);
  }

  Future<void> fetchAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final list = await _repo.getNotifications();
      if (!mounted) return;
      final unread = list.where((n) => !n.isRead).length;
      state = state.copyWith(
        items: list,
        unreadCount: unread,
        isLoading: false,
        clearError: true,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load notifications.',
      );
    }
  }

  Future<void> markAsRead(int id) async {
    final previous = state;
    final optimistic = state.items
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    final unread = optimistic.where((n) => !n.isRead).length;
    state = state.copyWith(items: optimistic, unreadCount: unread);

    try {
      await _repo.markAsRead(id);
    } catch (_) {
      if (!mounted) return;
      state = previous;
    }
  }

  Future<void> markAllAsRead() async {
    await _repo.markAllAsRead();
    if (!mounted) return;
    final updated = state.items.map((n) => n.copyWith(isRead: true)).toList();
    state = state.copyWith(items: updated, unreadCount: 0, clearError: true);
  }

  void reset() {
    state = const NotificationsState();
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final notifier = NotificationsNotifier(
    ref.watch(notificationRepositoryProvider),
  );
  final userId = ref.watch(authProvider.select((s) => s.user?.id));
  if (userId != null) {
    notifier.refreshUnreadCount();
  }
  return notifier;
});
