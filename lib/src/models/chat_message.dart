/// A single message in a chat conversation.
class ChatMessage {
  final String role;
  final String content;

  const ChatMessage({required this.role, required this.content});

  /// Convenience constructor for a user message.
  factory ChatMessage.user(String content) =>
      ChatMessage(role: 'user', content: content);

  /// Convenience constructor for an assistant message.
  factory ChatMessage.assistant(String content) =>
      ChatMessage(role: 'assistant', content: content);

  /// Convenience constructor for a system message.
  factory ChatMessage.system(String content) =>
      ChatMessage(role: 'system', content: content);

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}
