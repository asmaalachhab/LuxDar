import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import 'notification_repository.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(notificationRepositoryProvider).markAllRead();
              ref.invalidate(notificationsProvider);
              ref.invalidate(unreadNotificationsProvider);
            },
            child: const Text('Tout lu'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async => ref.invalidate(notificationsProvider),
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
          error: (e, _) => const Center(child: Text('Impossible de charger les notifications.')),
          data: (items) {
            if (items.isEmpty) {
              return const Center(child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Aucune notification pour le moment.', textAlign: TextAlign.center),
              ));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final n = items[i];
                return ListTile(
                  leading: Icon(_icon(n.type), color: n.isUnread ? AppColors.gold : AppColors.gray500),
                  title: Text(n.title, style: TextStyle(fontWeight: n.isUnread ? FontWeight.w700 : FontWeight.w500)),
                  subtitle: n.body == null ? null : Text(n.body!),
                  trailing: n.isUnread ? const Icon(Icons.circle, size: 10, color: AppColors.gold) : null,
                  onTap: () async {
                    if (n.isUnread) {
                      await ref.read(notificationRepositoryProvider).markRead(n.id);
                      ref.invalidate(notificationsProvider);
                      ref.invalidate(unreadNotificationsProvider);
                    }
                    final conversationId = n.data['conversationId'] as String?;
                    final propertyId = n.data['propertyId'] as String?;
                    if (conversationId != null && context.mounted) context.push('/chat/$conversationId');
                    else if (propertyId != null && context.mounted) context.push('/property/$propertyId');
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  IconData _icon(String type) {
    switch (type) {
      case 'message': return Icons.message_outlined;
      case 'booking': return Icons.hotel_outlined;
      case 'visit': return Icons.event_available_outlined;
      case 'review': return Icons.star_border;
      case 'favorite': return Icons.favorite_border;
      default: return Icons.notifications_none;
    }
  }
}
