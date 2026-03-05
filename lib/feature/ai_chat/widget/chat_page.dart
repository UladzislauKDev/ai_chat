import 'package:flutter/material.dart';
import 'package:flutter_application_ai/feature/ai_chat/bloc/chat_event.dart';
import 'package:flutter_application_ai/feature/ai_chat/widget/chat_scope.dart';
import 'package:flutter_application_ai/feature/ai_chat/widget/common/bottom_bar.dart';
import 'package:flutter_application_ai/feature/ai_chat/widget/common/message_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/chat_state.dart';
import '../bloc/chat_bloc.dart';

class ChatPage extends StatelessWidget {
  final String serverUrl;

  const ChatPage({super.key, required this.serverUrl});

  @override
  Widget build(BuildContext context) {
    return ChatScope(serverUrl: serverUrl, child: const _ChatView());
  }
}

class _ChatView extends StatelessWidget {
  const _ChatView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          BlocBuilder<ChatBloc, ChatState>(
            builder: (context, state) {
              if (state.isConnecting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              return !state.isConnected
                  ? ElevatedButton(
                      onPressed: () =>
                          context.read<ChatBloc>().add(ChatConnectRequested()),
                      child: const Text('Connect'),
                    )
                  : ElevatedButton(
                      onPressed: () => context.read<ChatBloc>().add(
                        ChatDisconnectRequested(),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text(
                        'Disconnect',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
            },
          ),
        ],
        title: BlocSelector<ChatBloc, ChatState, ConnectionStatus>(
          selector: (s) => s.connectionStatus,
          builder: (_, status) => Text(switch (status) {
            ConnectionStatus.connected => 'Connected',
            ConnectionStatus.connecting => 'Connecting…',
            ConnectionStatus.disconnected => 'AI Chat',
          }),
        ),
      ),
      body: SafeArea(
        child: const Column(
          children: [
            Expanded(child: MessageList()),
            BottomBar(),
          ],
        ),
      ),
    );
  }
}
