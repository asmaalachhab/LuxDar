import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

final messageRepositoryProvider = Provider<MessageRepository>(
  (ref) => MessageRepository(ref.watch(apiClientProvider)),
);

final threadsProvider = FutureProvider<List<Thread>>(
  (ref) => ref.watch(messageRepositoryProvider).threads(),
);

final messagesProvider = FutureProvider.family<List<ChatMessage>, String>(
  (ref, id) => ref.watch(messageRepositoryProvider).messages(id),
);

class Thread {
  Thread({
    required this.id,
    required this.propertyId,
    required this.clientId,
    required this.agentId,
    this.propertyTitle,
    this.coverUrl,
    this.peerName = '',
    this.peerAvatarUrl,
    this.lastMessage,
    this.lastMessageAt,
    this.unread = 0,
  });
  final String id;
  final String? propertyId;
  final String clientId;
  final String agentId;
  final String? propertyTitle;
  final String? coverUrl;
  final String peerName;
  final String? peerAvatarUrl;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unread;

  factory Thread.fromJson(Map<String, dynamic> j) => Thread(
    id: j['id'] as String,
    propertyId: j['property_id'] as String?,
    clientId: j['client_id'] as String,
    agentId: j['agent_id'] as String,
    propertyTitle: j['property_title'] as String?,
    coverUrl: j['cover_url'] as String?,
    peerName: '${j['peer_first_name'] ?? ''} ${j['peer_last_name'] ?? ''}'.trim(),
    peerAvatarUrl: j['peer_avatar_url'] as String?,
    lastMessage: j['last_message'] as String?,
    lastMessageAt: j['last_message_at'] != null ? DateTime.parse(j['last_message_at'] as String) : null,
    unread: (j['unread'] as num?)?.toInt() ?? 0,
  );
}

class ChatMessage {
  ChatMessage({required this.id, required this.senderId, this.body, this.attachmentUrl, required this.createdAt, this.readAt});
  final String id;
  final String senderId;
  final String? body;
  final String? attachmentUrl;
  final DateTime createdAt;
  final DateTime? readAt;

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    senderId: j['sender_id'] as String,
    body: j['body'] as String?,
    attachmentUrl: j['attachment_url'] as String?,
    createdAt: DateTime.parse(j['created_at'] as String),
    readAt: j['read_at'] != null ? DateTime.parse(j['read_at'] as String) : null,
  );
}

class MessageRepository {
  MessageRepository(this._api);
  final ApiClient _api;

  Future<List<Thread>> threads() async {
    final r = await _api.dio.get('/messages/threads');
    return (r.data['data'] as List)
        .map((e) => Thread.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<List<ChatMessage>> messages(String conversationId) async {
    final r = await _api.dio.get('/messages/$conversationId');
    return (r.data['data'] as List)
        .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  Future<Map<String, dynamic>> openConversation(String propertyId) async {
    final r = await _api.dio.post('/messages/open', data: {'propertyId': propertyId});
    return Map<String, dynamic>.from(r.data['data']);
  }

  Future<ChatMessage> send(String conversationId, String body) async {
    final r = await _api.dio.post('/messages/$conversationId/send', data: {'body': body});
    return ChatMessage.fromJson(Map<String, dynamic>.from(r.data['data']));
  }
}
