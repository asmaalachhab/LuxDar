import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);

final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) => ref.watch(notificationRepositoryProvider).mine(),
);

final unreadNotificationsProvider = FutureProvider<int>(
  (ref) => ref.watch(notificationRepositoryProvider).unreadCount(),
);

class AppNotification {
  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    this.data = const {},
    this.readAt,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String? body;
  final Map<String, dynamic> data;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isUnread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    type: j['type'] as String? ?? 'system',
    title: j['title'] as String? ?? 'Notification',
    body: j['body'] as String?,
    data: Map<String, dynamic>.from(j['data'] as Map? ?? const {}),
    readAt: j['read_at'] != null ? DateTime.parse(j['read_at'] as String) : null,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

class NotificationRepository {
  NotificationRepository(this._api);
  final ApiClient _api;

  Future<List<AppNotification>> mine({bool unreadOnly = false}) async {
    final r = await _api.dio.get('/notifications', queryParameters: {'unread': unreadOnly});
    return (r.data['data'] as List)
        .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<int> unreadCount() async {
    final r = await _api.dio.get('/notifications/unread-count');
    return (r.data['unread'] as num?)?.toInt() ?? 0;
  }

  Future<void> markRead(String id) async {
    await _api.dio.put('/notifications/$id/read');
  }

  Future<void> markAllRead() async {
    await _api.dio.put('/notifications/read-all');
  }
}
