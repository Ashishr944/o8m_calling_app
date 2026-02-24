import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/auth_service.dart';
import '../../providers/providers.dart';
import 'host_profile_screen.dart';
import 'host_earnings_screen.dart';
import 'host_calls_screen.dart';

class HostHome extends ConsumerStatefulWidget {
  const HostHome({super.key});

  @override
  ConsumerState<HostHome> createState() => _HostHomeState();
}

class _HostHomeState extends ConsumerState<HostHome> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HostProfileScreen(),
      const HostCallsScreen(),
      const HostEarningsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Host'),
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
          NavigationDestination(icon: Icon(Icons.settings), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.call), label: 'Calls'),
          NavigationDestination(icon: Icon(Icons.insights), label: 'Earnings'),
        ],
      ),
    );
  }
}
