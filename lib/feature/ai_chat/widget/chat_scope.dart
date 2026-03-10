import 'package:flutter/material.dart';
import 'package:flutter_application_ai/feature/ai_chat/bloc/chat_bloc.dart';
import 'package:flutter_application_ai/feature/ai_chat/services/call_service.dart';
import 'package:flutter_application_ai/feature/ai_chat/services/session_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChatScope extends StatelessWidget {
  const ChatScope({
    super.key,
    required this.serverUrl,
    required this.child,
  });

  final String serverUrl;

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ChatBloc(
      sessionService: SessionService(serverUrl: serverUrl),
      callService: CallService(),
    ),
    child: child,
  );
}

/// Convenience extension for accessing the bloc from context
extension ChatScopeContext on BuildContext {
  ChatBloc get chatBloc => read<ChatBloc>();
}
