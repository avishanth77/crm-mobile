import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:texol_mobile_crm/core/constants/api_constants.dart';
import 'package:texol_mobile_crm/data/models/notification_model.dart';
import 'package:texol_mobile_crm/data/repositories/notification_repository.dart';
import 'package:texol_mobile_crm/presentation/modals/notifications_sheet.dart';
import 'package:texol_mobile_crm/presentation/providers/core_providers.dart';
import 'package:texol_mobile_crm/presentation/providers/notification_provider.dart';

class _MockAdapter implements HttpClientAdapter {
  _MockAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(dynamic data, [int status = 200]) {
  return ResponseBody.fromString(
    jsonEncode(data),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('AppNotification.fromJson', () {
    test('parses flexible field types and fallbacks', () {
      final n = AppNotification.fromJson({
        'id': '12',
        'notification_type': 'lead_assigned',
        'title': 'New Lead',
        'body': 'Assigned to you',
        'entity_type': 'LEAD',
        'lead_id': 99,
        'priority': 'high',
        'is_read': 0,
        'created_at': '2026-12-01T10:00:00Z',
      });

      expect(n.id, 12);
      expect(n.notificationType, 'LEAD_ASSIGNED');
      expect(n.message, 'Assigned to you');
      expect(n.entityType, 'LEAD');
      expect(n.entityId, '99');
      expect(n.priority, 'HIGH');
      expect(n.isRead, isFalse);
    });
  });

  group('NotificationRepository', () {
    test('getUnreadCount unwraps nested data and alternate keys', () async {
      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter(
        (_) => _jsonBody({
          'success': true,
          'data': {'count': 5},
        }),
      );
      final repo = NotificationRepository(dio: dio);
      expect(await repo.getUnreadCount(), 5);

      dio.httpClientAdapter = _MockAdapter(
        (_) => _jsonBody({'unread_count': '3'}),
      );
      expect(await repo.getUnreadCount(), 3);
    });

    test('getNotifications unwraps paginated data.results wrapper', () async {
      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter(
        (_) => _jsonBody({
          'success': true,
          'data': {
            'results': [
              {
                'id': 1,
                'notification_type': 'FOLLOW_UP_DUE',
                'title': 'Call due',
                'message': 'Call Acme',
                'entity_type': 'lead',
                'entity_id': '10',
                'is_read': false,
                'created_at': '2026-12-01T09:00:00Z',
              },
            ],
          },
        }),
      );
      final repo = NotificationRepository(dio: dio);
      final items = await repo.getNotifications();

      expect(items, hasLength(1));
      expect(items.first.id, 1);
      expect(items.first.title, 'Call due');
    });

    test('markAsRead and markAllAsRead send PATCH requests', () async {
      final dio = Dio();
      final adapter = _MockAdapter((_) => _jsonBody({'success': true}));
      dio.httpClientAdapter = adapter;
      final repo = NotificationRepository(dio: dio);

      await repo.markAsRead(7);
      await repo.markAllAsRead();

      expect(adapter.requests[0].method, 'PATCH');
      expect(adapter.requests[0].path, ApiConstants.notificationRead(7));
      expect(adapter.requests[1].method, 'PATCH');
      expect(adapter.requests[1].path, ApiConstants.notificationsMarkAllRead);
    });
  });

  group('NotificationsNotifier & NotificationsSheet', () {
    test('fetchAll sets errorMessage on failure and recovers on retry', () async {
      var shouldFail = true;
      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter((_) {
        if (shouldFail) {
          return _jsonBody({'message': 'Service unavailable'}, 503);
        }
        return _jsonBody({
          'success': true,
          'data': [
            {
              'id': 2,
              'notification_type': 'LEAD_ASSIGNED',
              'title': 'Lead Assigned',
              'message': 'Check new lead',
              'entity_type': 'LEAD',
              'entity_id': 44,
              'is_read': false,
              'created_at': '2026-12-01T09:00:00Z',
            },
          ],
        });
      });

      final notifier = NotificationsNotifier(NotificationRepository(dio: dio));
      await notifier.fetchAll();
      expect(notifier.state.errorMessage, 'Service unavailable');
      expect(notifier.state.items, isEmpty);

      shouldFail = false;
      await notifier.fetchAll();
      expect(notifier.state.errorMessage, isNull);
      expect(notifier.state.items, hasLength(1));
      expect(notifier.state.unreadCount, 1);
    });

    testWidgets('NotificationsSheet handles tap on LEAD notification case-insensitively',
        (tester) async {
      final dio = Dio();
      dio.httpClientAdapter = _MockAdapter((options) {
        if (options.path == ApiConstants.notifications) {
          return _jsonBody({
            'success': true,
            'data': [
              {
                'id': 3,
                'notification_type': 'LEAD_ASSIGNED',
                'title': 'Lead Assigned',
                'message': 'Open lead #55',
                'entity_type': 'LEAD',
                'entity_id': '55',
                'is_read': false,
                'created_at': '2026-12-01T09:00:00Z',
              },
            ],
          });
        }
        return _jsonBody({'success': true});
      });

      int? selectedLeadId;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(dio: dio),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: NotificationsSheet(
                onSelectLead: (id) => selectedLeadId = id,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lead Assigned'), findsOneWidget);
      await tester.tap(find.text('Lead Assigned'));
      await tester.pumpAndSettle();

      expect(selectedLeadId, 55);
    });
  });
}
