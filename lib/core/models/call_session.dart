enum CallType { audio, video }

CallType callTypeFromString(String value) {
  return value == 'video' ? CallType.video : CallType.audio;
}

String callTypeToString(CallType type) => type == CallType.video ? 'video' : 'audio';

class CallSession {
  const CallSession({
    required this.id,
    required this.callerId,
    required this.hostId,
    required this.type,
    required this.startedAt,
    required this.isActive,
    required this.totalMinutes,
  });

  final String id;
  final String callerId;
  final String hostId;
  final CallType type;
  final DateTime startedAt;
  final bool isActive;
  final int totalMinutes;

  factory CallSession.fromMap(Map<String, dynamic> data) {
    return CallSession(
      id: (data['id'] as String?) ?? '',
      callerId: (data['caller_id'] as String?) ?? '',
      hostId: (data['host_id'] as String?) ?? '',
      type: callTypeFromString((data['type'] as String?) ?? 'audio'),
      startedAt: DateTime.tryParse((data['started_at'] as String?) ?? '') ?? DateTime.now(),
      isActive: (data['is_active'] as bool?) ?? false,
      totalMinutes: (data['total_minutes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'caller_id': callerId,
      'host_id': hostId,
      'type': callTypeToString(type),
      'started_at': startedAt.toIso8601String(),
      'is_active': isActive,
      'total_minutes': totalMinutes,
    };
  }
}
