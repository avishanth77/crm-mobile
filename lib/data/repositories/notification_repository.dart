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
      for (final key in const ['results', 'notifications', 'items']) {
        if (raw[key] is List) return raw[key] as List;
      }
      final data = raw['data'];
      if (data is List) return data;
      if (data is Map) {
        for (final key in const ['results', 'notifications', 'items']) {
          if (data[key] is List) return data[key] as List;
        }
      }
    }
    return const [];
  }

  int? _parseCount(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  Future<List<AppNotification>> getNotifications() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.notifications,
        queryParameters: const {'ordering': '-created_at'},
      );
      return _extractList(response.data)
          .whereType<Map>()
          .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final response = await _dio.get<dynamic>(
        ApiConstants.notificationsUnreadCount,
      );
      final raw = response.data;
      final direct = _parseCount(raw);
      if (direct != null) return direct;
      if (raw is Map) {
        final payload = raw['data'] is Map ? raw['data'] as Map : raw;
        final count = _parseCount(
          payload['count'] ??
              payload['unread_count'] ??
              raw['count'] ??
              raw['unread_count'],
        );
        if (count != null) return count;
      }
      return 0;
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
