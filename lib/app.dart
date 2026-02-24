import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'features/auth/login_screen.dart';
import 'features/caller/caller_home.dart';
import 'features/host/host_home.dart';
import 'providers/providers.dart';
import 'core/models/app_user.dart';
import 'core/runtime_config.dart';
import 'core/services/notification_service.dart';

class O8MApp extends ConsumerWidget {
  const O8MApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'o8m Calling App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const RootGate(),
    );
  }
}

class RootGate extends ConsumerStatefulWidget {
  const RootGate({super.key});

  @override
  ConsumerState<RootGate> createState() => _RootGateState();
}

class _RootGateState extends ConsumerState<RootGate> {
  bool _tokenRegistered = false;
  NotificationService? _notificationService;
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    return authState.when(
      data: (state) {
        final session = state.session;
        if (session == null) {
          _notificationService?.dispose();
          _notificationService = null;
          _tokenRegistered = false;
          return const LoginScreen();
        }
        if (!_tokenRegistered && RuntimeConfig.firebaseEnabled) {
          _tokenRegistered = true;
          _notificationService = NotificationService(
            FirebaseMessaging.instance,
            ref.read(supabaseProvider),
          );
          _notificationService!.registerDeviceToken();
        }
        final appUserAsync = ref.watch(appUserProvider);
        return appUserAsync.when(
          data: (appUser) {
            if (appUser == null) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return appUser.role == UserRole.host
                ? const HostHome()
                : const CallerHome();
          },
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}
