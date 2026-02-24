import 'package:flutter/material.dart';

import 'livekit_call_screen.dart';

class VideoCallScreen extends StatelessWidget {
  const VideoCallScreen({super.key, required this.callId, required this.hostId});

  final String callId;
  final String hostId;

  @override
  Widget build(BuildContext context) {
    return LiveKitCallScreen(
      callId: callId,
      hostId: hostId,
      enableVideo: true,
    );
  }
}
