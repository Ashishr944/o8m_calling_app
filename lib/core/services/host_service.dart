import 'package:supabase_flutter/supabase_flutter.dart';

class HostService {
  HostService(this.client);

  final SupabaseClient client;

  Future<void> updateRates({
    required String hostId,
    required double textRate,
    required double audioRate,
    required double videoRate,
  }) async {
    await client.from('host_profiles').update({
      'text_rate': textRate,
      'audio_rate': audioRate,
      'video_rate': videoRate,
    }).eq('host_id', hostId);
  }

  Future<void> updateOnline({required String hostId, required bool isOnline}) async {
    await client.from('host_profiles').update({
      'is_online': isOnline,
    }).eq('host_id', hostId);
  }
}
