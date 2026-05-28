import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import '../messages/socket_service.dart';
import 'notification_repository.dart';

class NotificationSocketListener extends ConsumerStatefulWidget {
  const NotificationSocketListener({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<NotificationSocketListener> createState() => _NotificationSocketListenerState();
}

class _NotificationSocketListenerState extends ConsumerState<NotificationSocketListener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  Future<void> _connect() async {
    final s = ref.read(socketServiceProvider);
    await s.connect();
    s.on('notification', (_) {
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationsProvider);
    });
    s.on('message', (_) {
      ref.invalidate(unreadNotificationsProvider);
    });
  }

  @override
  void dispose() {
    final s = ref.read(socketServiceProvider);
    s.off('notification');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (_, next) {
      if (next.isAuthenticated) _connect();
    });
    return widget.child;
  }
}
