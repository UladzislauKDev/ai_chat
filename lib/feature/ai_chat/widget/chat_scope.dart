import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/chat_bloc.dart';
import '../services/call_service.dart';
import '../services/session_service.dart';

class ChatScope extends StatelessWidget {
  final String serverUrl;
  final Widget child;

  const ChatScope({super.key, required this.serverUrl, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ChatBloc(
        sessionService: SessionService(serverUrl: serverUrl),
        callService: CallService(),
      ),
      child: child,
    );
  }
}

/// Convenience extension for accessing the bloc from context
extension ChatScopeContext on BuildContext {
  ChatBloc get chatBloc => read<ChatBloc>();
}
