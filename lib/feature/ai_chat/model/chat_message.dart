enum MessageRole { user, bot }

class ChatMessage {
  const ChatMessage({required this.text, required this.role});

  final String text;
  final MessageRole role;

  bool get isUser => role == MessageRole.user;

  ChatMessage copyWith({String? text}) =>
      ChatMessage(text: text ?? this.text, role: role);
}
