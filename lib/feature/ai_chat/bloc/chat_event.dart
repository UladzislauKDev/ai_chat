abstract class ChatEvent {}

/// User pressed Connect
class ChatConnectRequested extends ChatEvent {}

/// User pressed Disconnect
class ChatDisconnectRequested extends ChatEvent {}

/// User toggled microphone
class ChatMicToggled extends ChatEvent {}

/// User sent a text message
class ChatTextMessageSent extends ChatEvent {
  final String text;
  ChatTextMessageSent(this.text);
}

// ── Internal events (from services) ──────────────────────────────────────────

class ChatCallConnected extends ChatEvent {}

class ChatCallDisconnected extends ChatEvent {}

class ChatBotOutputReceived extends ChatEvent {
  final String text;
  ChatBotOutputReceived(this.text);
}

class ChatUserTranscriptionReceived extends ChatEvent {
  final String text;
  ChatUserTranscriptionReceived(this.text);
}
