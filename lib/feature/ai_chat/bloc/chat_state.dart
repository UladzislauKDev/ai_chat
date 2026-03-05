import 'package:flutter_application_ai/feature/ai_chat/model/chat_message.dart';

enum ConnectionStatus { disconnected, connecting, connected }

class ChatState {
  final ConnectionStatus connectionStatus;
  final List<ChatMessage> messages;
  final bool micEnabled;
  final String? error;

  // Index of the current bot message being streamed into
  final int? currentBotMessageIndex;

  const ChatState({
    this.connectionStatus = ConnectionStatus.disconnected,
    this.messages = const [],
    this.micEnabled = false,
    this.error,
    this.currentBotMessageIndex,
  });

  bool get isConnected => connectionStatus == ConnectionStatus.connected;
  bool get isConnecting => connectionStatus == ConnectionStatus.connecting;

  ChatState copyWith({
    ConnectionStatus? connectionStatus,
    List<ChatMessage>? messages,
    bool? micEnabled,
    String? error,
    bool clearError = false,
    int? currentBotMessageIndex,
    bool clearBotIndex = false,
  }) {
    return ChatState(
      connectionStatus: connectionStatus ?? this.connectionStatus,
      messages: messages ?? this.messages,
      micEnabled: micEnabled ?? this.micEnabled,
      error: clearError ? null : (error ?? this.error),
      currentBotMessageIndex: clearBotIndex
          ? null
          : (currentBotMessageIndex ?? this.currentBotMessageIndex),
    );
  }
}
