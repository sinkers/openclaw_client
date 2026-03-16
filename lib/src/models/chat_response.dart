/// The response from a chat completion request.
class ChatResponse {
  final String id;
  final String model;
  final String content;
  final String finishReason;

  const ChatResponse({
    required this.id,
    required this.model,
    required this.content,
    required this.finishReason,
  });

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    final choices = json['choices'] as List<dynamic>;
    final choice = choices.first as Map<String, dynamic>;
    final message = choice['message'] as Map<String, dynamic>;

    return ChatResponse(
      id: json['id'] as String? ?? '',
      model: json['model'] as String? ?? '',
      content: message['content'] as String? ?? '',
      finishReason: choice['finish_reason'] as String? ?? '',
    );
  }
}
