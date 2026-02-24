import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';

class HostEarningsScreen extends ConsumerWidget {
  const HostEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(supabaseProvider).auth.currentUser?.id ?? '';
    final hostAsync = ref.watch(hostProfileProvider(uid));
    return hostAsync.when(
      data: (host) {
        final earnings = host?.earnings ?? 0;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total earnings: ₹${earnings.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              const Text('Payout flow is mocked. Ledger is tracked server-side.'),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}
