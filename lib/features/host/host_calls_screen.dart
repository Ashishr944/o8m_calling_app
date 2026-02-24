import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../call/audio_call_screen.dart';
import '../call/video_call_screen.dart';

class HostCallsScreen extends ConsumerWidget {
  const HostCallsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final client = ref.watch(supabaseProvider);
    final uid = client.auth.currentUser?.id ?? '';

    final callsStream = client
        .from('call_sessions')
        .stream(primaryKey: ['id'])
        .eq('host_id', uid);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: callsStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snapshot.data!
            .where((row) => (row['is_active'] as bool?) ?? false)
            .toList();
        if (rows.isEmpty) {
          return const Center(child: Text('No active calls.'));
        }
        return ListView.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) {
            final data = rows[index];
            final callId = data['id'] as String? ?? '';
            final type = data['type'] as String? ?? 'audio';
            final callerId = data['caller_id'] as String? ?? '';
            final shortId = callerId.length > 6 ? callerId.substring(0, 6) : callerId;
            return ListTile(
              title: Text('Call from $shortId'),
              subtitle: Text('Type: $type'),
              trailing: const Icon(Icons.call),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => type == 'video'
                        ? VideoCallScreen(callId: callId, hostId: uid)
                        : AudioCallScreen(callId: callId, hostId: uid),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
