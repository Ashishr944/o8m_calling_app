import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';

class AuthService {
  AuthService(this.client);

  final SupabaseClient client;

  Future<void> register({
    required String email,
    required String password,
    required String name,
    required UserRole role,
  }) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'name': name,
        'role': roleToString(role),
      },
    );
    if (response.user == null) {
      throw Exception('Signup failed');
    }

    // If email confirmation is off, session is available and we can create
    // profile immediately. If it is on, profile creation happens on first login.
    if (response.session != null) {
      await client.rpc('create_user_profile', params: {
        'role_input': roleToString(role),
        'name_input': name,
      });
    }
  }

  Future<void> login({required String email, required String password}) async {
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.user == null) {
      throw Exception('Login failed');
    }

    final metadata = response.user!.userMetadata ?? {};
    final role = (metadata['role'] as String?) ?? 'caller';
    final name = (metadata['name'] as String?) ?? '';
    await client.rpc('create_user_profile', params: {
      'role_input': role,
      'name_input': name,
    });
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }
}
