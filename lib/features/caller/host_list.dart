import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import 'host_profile_detail.dart';

class HostListScreen extends ConsumerWidget {
  const HostListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hostsAsync = ref.watch(hostListProvider);
    return hostsAsync.when(
      data: (hosts) {
        if (hosts.isEmpty) {
          return const Center(child: Text('No hosts available.'));
        }
        return ListView.builder(
          itemCount: hosts.length,
          itemBuilder: (context, index) {
            final host = hosts[index];
            return ListTile(
              title: Text('Host ${host.hostId.substring(0, 6)}'),
              subtitle: Text('Text ₹${host.textRate} • Audio ₹${host.audioRate}/min • Video ₹${host.videoRate}/min'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(host.isOnline ? Icons.circle : Icons.circle_outlined,
                      color: host.isOnline ? Colors.green : Colors.grey, size: 12),
                  const SizedBox(width: 6),
                  Text(host.isOnline ? 'Online' : 'Offline'),
                ],
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => HostProfileDetail(hostId: host.hostId),
                  ),
                );
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}
