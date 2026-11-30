import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/chat/data/api_key_store.dart';
import 'features/chat/data/gemini_chat_service.dart';
import 'features/chat/data/offline_faq_service.dart';
import 'features/chat/presentation/chat_controller.dart';
import 'features/chat/presentation/pages/chat_screen.dart';

void main() {
  final keyStore = SecureApiKeyStore();
  runApp(
    ProviderScope(
      overrides: [
        apiKeyStoreProvider.overrideWithValue(keyStore),
        aiChatServiceProvider.overrideWithValue(
          GeminiChatService(keyStore: keyStore),
        ),
        offlineChatServiceProvider.overrideWithValue(const OfflineFaqService()),
      ],
      child: const CampusAiChatApp(),
    ),
  );
}

class CampusAiChatApp extends StatelessWidget {
  const CampusAiChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asisten Kampus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const ChatScreen(),
    );
  }
}
