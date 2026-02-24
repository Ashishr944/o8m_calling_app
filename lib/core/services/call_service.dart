import 'package:supabase_flutter/supabase_flutter.dart';

class CallService {
  CallService(this.client);

  final SupabaseClient client;

  Future<String> startCall({required String hostId, required String type}) async {
    final result = await client.rpc('start_call', params: {
      'host_id_input': hostId,
      'type_input': type,
    });
    if (result == null) return '';
    return result['call_id'] as String? ?? '';
  }

  Future<void> endCall({required String callId}) async {
    await client.rpc('end_call', params: {'call_id_input': callId});
  }

  Future<Map<String, String>> getLiveKitToken({required String roomName}) async {
    final response = await client.functions.invoke('livekit-token', body: {
      'roomName': roomName,
    });
    final data = response.data as Map<String, dynamic>? ?? {};
    return {
      'token': (data['token'] as String?) ?? '',
      'url': (data['url'] as String?) ?? '',
    };
  }
}
