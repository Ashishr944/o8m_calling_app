import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/models/app_user.dart';
import '../core/models/host_profile.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(supabaseProvider).auth.onAuthStateChange;
});

final appUserProvider = StreamProvider<AppUser?>((ref) {
  final client = ref.watch(supabaseProvider);
  final userId = client.auth.currentUser?.id;
  if (userId == null) {
    return Stream.value(null);
  }
  return client
      .from('users')
      .stream(primaryKey: ['id'])
      .eq('id', userId)
      .map((rows) => rows.isNotEmpty ? AppUser.fromMap(rows.first) : null);
});

final hostProfileProvider = StreamProvider.family<HostProfile?, String>((ref, hostId) {
  final client = ref.watch(supabaseProvider);
  return client
      .from('host_profiles')
      .stream(primaryKey: ['host_id'])
      .eq('host_id', hostId)
      .map((rows) => rows.isNotEmpty ? HostProfile.fromMap(rows.first) : null);
});

final hostListProvider = StreamProvider<List<HostProfile>>((ref) {
  final client = ref.watch(supabaseProvider);
  return client
      .from('host_profiles')
      .stream(primaryKey: ['host_id'])
      .map((rows) => rows.map(HostProfile.fromMap).toList());
});
