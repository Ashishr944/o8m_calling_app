class HostProfile {
  const HostProfile({
    required this.hostId,
    required this.textRate,
    required this.audioRate,
    required this.videoRate,
    required this.isOnline,
    required this.earnings,
  });

  final String hostId;
  final double textRate;
  final double audioRate;
  final double videoRate;
  final bool isOnline;
  final double earnings;

  factory HostProfile.fromMap(Map<String, dynamic> data) {
    return HostProfile(
      hostId: (data['host_id'] as String?) ?? '',
      textRate: (data['text_rate'] as num?)?.toDouble() ?? 0,
      audioRate: (data['audio_rate'] as num?)?.toDouble() ?? 0,
      videoRate: (data['video_rate'] as num?)?.toDouble() ?? 0,
      isOnline: (data['is_online'] as bool?) ?? false,
      earnings: (data['earnings'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'host_id': hostId,
      'text_rate': textRate,
      'audio_rate': audioRate,
      'video_rate': videoRate,
      'is_online': isOnline,
      'earnings': earnings,
    };
  }
}
