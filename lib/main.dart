import 'package:flutter/material.dart';
import 'package:flutter_application_ai/feature/ai_chat/widget/chat_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Chat',
      theme: ThemeData(useMaterial3: true),
      home: const ChatPage(
        serverUrl: 'https://starpipe.bershadsky.dev/api/connect',
      ),
    );
  }
}
