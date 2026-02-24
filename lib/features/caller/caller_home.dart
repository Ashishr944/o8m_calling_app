import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/auth_service.dart';
import '../../providers/providers.dart';
import 'host_list.dart';
import 'wallet_screen.dart';

class CallerHome extends ConsumerStatefulWidget {
  const CallerHome({super.key});

  @override
  ConsumerState<CallerHome> createState() => _CallerHomeState();
}

class _CallerHomeState extends ConsumerState<CallerHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HostListScreen(),
      const WalletScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caller'),
        actions: [
          IconButton(
            onPressed: () async {
              final authService = AuthService(ref.read(supabaseProvider));
              await authService.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'Hosts'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
        ],
      ),
    );
  }
}
