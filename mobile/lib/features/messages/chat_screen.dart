import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../auth/auth_controller.dart';
import 'message_repository.dart';
import 'socket_service.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});
  final String conversationId;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _local = [];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<void> _connect() async {
    final s = ref.read(socketServiceProvider);
    await s.connect();
    s.joinConversation(widget.conversationId);
    s.on('message', (data) {
      try {
        final m = ChatMessage.fromJson(Map<String, dynamic>.from(data['message']));
        if (data['conversationId'] == widget.conversationId) {
          setState(() => _local.add(m));
          _scrollDown();
        }
      } catch (_) {}
    });
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final sent = await ref.read(messageRepositoryProvider).send(widget.conversationId, text);
      _input.clear();
      setState(() => _local.add(sent));
      _scrollDown();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Envoi impossible. Reessayez.')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    ref.read(socketServiceProvider).leaveConversation(widget.conversationId);
    ref.read(socketServiceProvider).off('message');
    _input.dispose(); _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authControllerProvider).user;
    final loaded = ref.watch(messagesProvider(widget.conversationId));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversation'),
        leading: IconButton(icon: const Icon(Icons.arrow_back),
            onPressed: () => context.canPop() ? context.pop() : context.go('/messages')),
      ),
      body: Column(children: [
        Expanded(
          child: loaded.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.gold)),
            error: (e, _) => const Center(child: Text('Erreur de chargement')),
            data: (history) {
              final all = [...history, ..._local];
              _scrollDown();
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                itemCount: all.length,
                itemBuilder: (_, i) {
                  final m = all[i];
                  final mine = me != null && m.senderId == me.id;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: mine ? AppColors.gold : Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(16),
                          topRight: const Radius.circular(16),
                          bottomLeft: Radius.circular(mine ? 16 : 4),
                          bottomRight: Radius.circular(mine ? 4 : 16),
                        ),
                      ),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                      child: Text(m.body ?? '',
                        style: TextStyle(color: mine ? AppColors.black : null)),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  textInputAction: TextInputAction.send,
                  onChanged: (_) => ref.read(socketServiceProvider).typing(widget.conversationId),
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(hintText: 'Votre message...'),
                ),
              ),
              const SizedBox(width: 8),
              FloatingActionButton.small(
                backgroundColor: AppColors.gold,
                foregroundColor: AppColors.black,
                onPressed: _sending ? null : _send,
                child: const Icon(Icons.send),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
