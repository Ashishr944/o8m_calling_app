import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/call_service.dart';
import '../../providers/providers.dart';
import '../call/audio_call_screen.dart';
import '../call/video_call_screen.dart';
import '../chat/chat_screen.dart';

class HostProfileDetail extends ConsumerWidget {
  const HostProfileDetail({super.key, required this.hostId});

  final String hostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hostAsync = ref.watch(hostProfileProvider(hostId));
    return Scaffold(
      appBar: AppBar(title: const Text('Host Profile')),
      body: hostAsync.when(
        data: (host) {
          if (host == null) {
            return const Center(child: Text('Host not found'));
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Host ${host.hostId.substring(0, 6)}', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Text('Text rate: ₹${host.textRate} per message'),
                Text('Audio rate: ₹${host.audioRate} per minute'),
                Text('Video rate: ₹${host.videoRate} per minute'),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChatScreen(hostId: host.hostId)),
                    );
                  },
                  icon: const Icon(Icons.chat),
                  label: const Text('Paid Text Chat'),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: host.isOnline
                      ? () async {
                          final callService = CallService(ref.read(supabaseProvider));
                          final callId = await callService.startCall(hostId: host.hostId, type: 'audio');
                          if (context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AudioCallScreen(callId: callId, hostId: host.hostId),
                              ),
                            );
                          }
                        }
                      : null,
                  icon: const Icon(Icons.call),
                  label: const Text('Audio Call'),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: host.isOnline
                      ? () async {
                          final callService = CallService(ref.read(supabaseProvider));
                          final callId = await callService.startCall(hostId: host.hostId, type: 'video');
                          if (context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => VideoCallScreen(callId: callId, hostId: host.hostId),
                              ),
                            );
                          }
                        }
                      : null,
                  icon: const Icon(Icons.videocam),
                  label: const Text('Video Call'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
