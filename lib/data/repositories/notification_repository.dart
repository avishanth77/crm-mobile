import 'package:dio/dio.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  NotificationRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  List<dynamic> _extractList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      if (raw['results'] is List) return raw['results'] as List;
      if (raw['data'] is List) return raw['data'] as List;
    }
    return const [];
  }

  Future<List<AppNotification>> getNotifications() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.notifications,
        queryParameters: const {'ordering': '-created_at'},
      );
      return _extractList(response.data)
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiConstants.notificationsUnreadCount,
      );
      return (response.data?['count'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> markAsRead(int id) async {
    try {
      await _dio.patch<void>(ApiConstants.notificationRead(id));
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _dio.patch<void>(ApiConstants.notificationsMarkAllRead);
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
