class Message {
  const Message({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.chatId,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String fromId;
  final String toId;
  final String chatId;
  final String text;
  final DateTime createdAt;

  factory Message.fromMap(Map<String, dynamic> data) {
    return Message(
      id: (data['id'] as String?) ?? '',
      fromId: (data['from_id'] as String?) ?? '',
      toId: (data['to_id'] as String?) ?? '',
      chatId: (data['chat_id'] as String?) ?? '',
      text: (data['text'] as String?) ?? '',
      createdAt: DateTime.tryParse((data['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'from_id': fromId,
      'to_id': toId,
      'chat_id': chatId,
      'text': text,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
