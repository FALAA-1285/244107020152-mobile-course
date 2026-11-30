import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/ai_chat_service.dart';
import '../chat_controller.dart';
import '../widgets/api_key_dialog.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    ref.read(chatControllerProvider.notifier).send(text);
  }

  void _showFallbackDialog(AiException error) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.cloud_off),
        title: const Text('Layanan AI Sibuk'),
        content: Text(
          '${error.userMessage}\n\nCoba lagi nanti atau gunakan mode offline. '
          'Jawaban sementara diambil dari FAQ offline.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(chatControllerProvider.notifier).setOfflineMode(true);
              Navigator.pop(dialogContext);
            },
            child: const Text('Gunakan mode offline'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(chatControllerProvider.select((s) => s.lastError), (_, error) {
      if (error != null) _showFallbackDialog(error);
    });
    final chat = ref.watch(chatControllerProvider);
    final messages = chat.messages.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten Kampus'),
        actions: [
          IconButton(
            tooltip: chat.offlineMode ? 'Mode offline aktif' : 'Mode online',
            icon: Icon(chat.offlineMode ? Icons.cloud_off : Icons.cloud_done),
            onPressed: () => ref
                .read(chatControllerProvider.notifier)
                .setOfflineMode(!chat.offlineMode),
          ),
          IconButton(
            tooltip: 'Atur API key',
            icon: const Icon(Icons.key),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const ApiKeyDialog(),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _PrivacyBanner(
            redacted: chat.lastRedacted,
            offline: chat.offlineMode,
          ),
          Expanded(
            child: messages.isEmpty
                ? const _EmptyChat()
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) =>
                        MessageBubble(message: messages[index]),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Tanya seputar akademik...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    key: const Key('send-button'),
                    tooltip: 'Kirim',
                    onPressed: chat.isStreaming ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyBanner extends StatelessWidget {
  const _PrivacyBanner({required this.redacted, required this.offline});

  final bool redacted;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = redacted
        ? 'Data pribadi pada pesan terakhir telah disamarkan sebelum dikirim.'
        : offline
        ? 'Mode offline: jawaban berasal dari FAQ di perangkat.'
        : 'Jangan kirim NIK, nomor HP, atau alamat. Data pribadi otomatis disamarkan.';
    return Container(
      width: double.infinity,
      color: redacted ? scheme.tertiaryContainer : scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(redacted ? Icons.shield : Icons.privacy_tip_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.smart_toy_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            const Text(
              'Tanyakan jadwal, KRS, UTS, atau prosedur akademik.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
