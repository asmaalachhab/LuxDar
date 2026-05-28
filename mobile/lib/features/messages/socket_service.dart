import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../core/constants/app_constants.dart';
import '../../core/network/token_storage.dart';

final socketServiceProvider = Provider<SocketService>((ref) {
  final s = SocketService();
  ref.onDispose(s.dispose);
  return s;
});

class SocketService {
  io.Socket? _socket;
  bool get isConnected => _socket?.connected == true;

  Future<void> connect() async {
    if (_socket?.connected == true) return;
    final token = await TokenStorage.instance.getAccess();
    // Base URL sans /api/v1
    final base = AppConstants.apiBaseUrl.replaceAll('/api/v1', '');
    _socket = io.io(base, io.OptionBuilder()
      .setTransports(['websocket'])
      .enableReconnection()
      .setAuth({'token': token ?? ''})
      .build());
    _socket!.connect();
  }

  void on(String event, void Function(dynamic) cb) => _socket?.on(event, cb);
  void off(String event) => _socket?.off(event);
  void emit(String event, dynamic data) => _socket?.emit(event, data);
  void joinConversation(String conversationId) => emit('conversation:join', {'conversationId': conversationId});
  void leaveConversation(String conversationId) => emit('conversation:leave', {'conversationId': conversationId});
  void typing(String conversationId) => emit('typing', {'conversationId': conversationId});

  void dispose() {
    _socket?.dispose();
    _socket = null;
  }
}
