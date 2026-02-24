import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/wallet_service.dart';
import '../../providers/providers.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _loading = false;
  String? _error;

  Future<void> _addBalance(int amount) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final walletService = WalletService(ref.read(supabaseProvider));
      await walletService.addBalance(amount);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(appUserProvider);
    return userAsync.when(
      data: (user) {
        final balance = user?.walletBalance ?? 0;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Balance: ₹${balance.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                children: [
                  ElevatedButton(
                    onPressed: _loading ? null : () => _addBalance(100),
                    child: const Text('Add ₹100'),
                  ),
                  ElevatedButton(
                    onPressed: _loading ? null : () => _addBalance(500),
                    child: const Text('Add ₹500'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Note: Wallet deductions are server-authoritative.'),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}
