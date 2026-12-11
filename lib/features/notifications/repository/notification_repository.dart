import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/notification_model.dart';

/// The signed-in user's notification inbox.
class NotificationRepository {
  final Dio _dio;

  NotificationRepository({Dio? dio}) : _dio = dio ?? ApiClient.instance;

  /// Newest first (the server returns at most 100), plus the unread total.
  Future<({List<AppNotification> items, int unread})> getMine() async {
    final response = await _dio.get(ApiEndpoints.myNotifications);
    final body = response.data is Map ? Map<String, dynamic>.from(response.data) : <String, dynamic>{};
    final list = body['data'] is List ? body['data'] as List : const [];
    final items = list
        .whereType<Map>()
        .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final unread = body['unread'] is num
        ? (body['unread'] as num).toInt()
        : items.where((n) => !n.isRead).length;
    return (items: items, unread: unread);
  }

  Future<int> getUnreadCount() async {
    final response = await _dio.get(ApiEndpoints.myUnreadNotificationCount);
    final data = response.data is Map ? response.data['data'] : null;
    final count = data is Map ? data['count'] : null;
    return count is num ? count.toInt() : 0;
  }

  Future<void> markRead(String id) async {
    await _dio.put(ApiEndpoints.notificationById(id), data: {'isRead': true});
  }

  Future<void> markAllRead() async {
    await _dio.put(ApiEndpoints.markAllNotificationsRead);
  }
}
