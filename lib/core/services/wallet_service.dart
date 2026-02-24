import 'package:supabase_flutter/supabase_flutter.dart';

class WalletService {
  WalletService(this.client);

  final SupabaseClient client;

  Future<void> addBalance(int amount) async {
    await client.rpc('add_balance', params: {'amount_input': amount});
  }
}
