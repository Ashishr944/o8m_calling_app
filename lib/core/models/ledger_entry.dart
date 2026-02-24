enum LedgerType { text, audio, video }

LedgerType ledgerTypeFromString(String value) {
  switch (value) {
    case 'audio':
      return LedgerType.audio;
    case 'video':
      return LedgerType.video;
    default:
      return LedgerType.text;
  }
}

String ledgerTypeToString(LedgerType type) {
  switch (type) {
    case LedgerType.audio:
      return 'audio';
    case LedgerType.video:
      return 'video';
    case LedgerType.text:
      return 'text';
  }
}

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.callerId,
    required this.hostId,
    required this.type,
    required this.amountCharged,
    required this.platformCut,
    required this.hostEarned,
    required this.timestamp,
  });

  final String id;
  final String callerId;
  final String hostId;
  final LedgerType type;
  final double amountCharged;
  final double platformCut;
  final double hostEarned;
  final DateTime timestamp;

  factory LedgerEntry.fromMap(Map<String, dynamic> data) {
    return LedgerEntry(
      id: (data['id'] as String?) ?? '',
      callerId: (data['caller_id'] as String?) ?? '',
      hostId: (data['host_id'] as String?) ?? '',
      type: ledgerTypeFromString((data['type'] as String?) ?? 'text'),
      amountCharged: (data['amount_charged'] as num?)?.toDouble() ?? 0,
      platformCut: (data['platform_cut'] as num?)?.toDouble() ?? 0,
      hostEarned: (data['host_earned'] as num?)?.toDouble() ?? 0,
      timestamp: DateTime.tryParse((data['timestamp'] as String?) ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'caller_id': callerId,
      'host_id': hostId,
      'type': ledgerTypeToString(type),
      'amount_charged': amountCharged,
      'platform_cut': platformCut,
      'host_earned': hostEarned,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
