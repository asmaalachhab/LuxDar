import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import 'message_repository.dart';

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(threadsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: RefreshIndicator(
        color: AppColors.gold,
        onRefresh: () async => ref.invalidate(threadsProvider),
        child: threads.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
          error: (e, _) => const Center(child: Text('Connectez-vous pour voir vos messages.')),
          data: (items) {
            if (items.isEmpty) {
              return const Center(child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('Aucune conversation. Contactez un agent depuis la page d\'un bien.',
                  textAlign: TextAlign.center),
              ));
            }
            return ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final t = items[i];
                return ListTile(
                  leading: t.coverUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(imageUrl: t.coverUrl!,
                          width: 48, height: 48, fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(width: 48, height: 48, color: AppColors.gray200)),
                      )
                    : CircleAvatar(child: Text(
                        t.peerName.isNotEmpty ? t.peerName[0].toUpperCase() : '?')),
                  title: Text(t.peerName.isEmpty ? 'Conversation' : t.peerName,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(t.lastMessage ?? t.propertyTitle ?? '—',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: t.unread > 0
                    ? Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: AppColors.gold, shape: BoxShape.circle),
                        child: Text('${t.unread}',
                          style: const TextStyle(color: AppColors.black,
                            fontSize: 11, fontWeight: FontWeight.w700)),
                      )
                    : const Icon(Icons.chevron_right),
                  onTap: () => context.push('/chat/${t.id}'),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
