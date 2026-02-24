import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationService {
  NotificationService(this.messaging, this.client);

  final FirebaseMessaging messaging;
  final SupabaseClient client;

  StreamSubscription<String>? _tokenSub;

  Future<void> registerDeviceToken() async {
    await messaging.requestPermission();
    final token = await messaging.getToken();
    if (token != null) {
      await _sendToken(token);
    }
    _tokenSub?.cancel();
    _tokenSub = messaging.onTokenRefresh.listen((newToken) async {
      await _sendToken(newToken);
    });
  }

  Future<void> _sendToken(String token) async {
    await client.rpc('update_fcm_token', params: {'token_input': token});
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
  }
}
