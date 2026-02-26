import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/runtime_config.dart';
import 'core/supabase_config.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('SUPABASE_URL_RUNTIME=${SupabaseConfig.url}');
  await Supabase.initialize(
    url: 'https://dindxmnkfuagklrdhadz.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRpbmR4bW5rZnVhZ2tscmRoYWR6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE3OTA3OTIsImV4cCI6MjA4NzM2Njc5Mn0.2L7Yfkrp9NOwxyTwl_ncaEIiJAuy9Uc61crrJVgYnW0',
  );
  final uri = Uri.base;

  if (uri.queryParameters.containsKey('code')) {
    await Supabase.instance.client.auth.getSessionFromUrl(uri);
  }
  final firebaseOptions = DefaultFirebaseOptions.currentPlatform;
  final hasValidFirebaseConfig =
      firebaseOptions.appId.isNotEmpty &&
      !firebaseOptions.appId.contains('REPLACE_ME') &&
      firebaseOptions.apiKey.isNotEmpty &&
      !firebaseOptions.apiKey.contains('REPLACE_ME') &&
      firebaseOptions.projectId.isNotEmpty &&
      !firebaseOptions.projectId.contains('REPLACE_ME');

  if (hasValidFirebaseConfig) {
    await Firebase.initializeApp(options: firebaseOptions);
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    RuntimeConfig.firebaseEnabled = true;
  } else {
    RuntimeConfig.firebaseEnabled = false;
    debugPrint('Firebase disabled: placeholder firebase_options.dart detected');
  }
  runApp(const ProviderScope(child: O8MApp()));
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  final firebaseOptions = DefaultFirebaseOptions.currentPlatform;
  if (firebaseOptions.appId.contains('REPLACE_ME')) return;
  await Firebase.initializeApp(options: firebaseOptions);
}
