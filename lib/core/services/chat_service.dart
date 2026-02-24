import 'package:supabase_flutter/supabase_flutter.dart';

class ChatService {
  ChatService(this.client);

  final SupabaseClient client;

  Future<void> sendPaidMessage({required String hostId, required String text}) async {
    await client.rpc('send_message_paid', params: {
      'host_id_input': hostId,
      'text_input': text,
    });
  }
}
