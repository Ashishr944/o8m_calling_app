import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';

import '../../core/services/call_service.dart';
import '../../providers/providers.dart';

class LiveKitCallScreen extends ConsumerStatefulWidget {
  const LiveKitCallScreen({
    super.key,
    required this.callId,
    required this.hostId,
    required this.enableVideo,
  });

  final String callId;
  final String hostId;
  final bool enableVideo;

  @override
  ConsumerState<LiveKitCallScreen> createState() => _LiveKitCallScreenState();
}

class _LiveKitCallScreenState extends ConsumerState<LiveKitCallScreen> {
  Room? _room;
  bool _connecting = true;
  bool _callActive = true;
  bool _lowBalance = false;
  int? _estimatedSecondsLeft;
  DateTime? _estimateUpdatedAt;
  Timer? _countdownTimer;
  int _displaySecondsLeft = 0;
  String _connectionStage = 'idle';
  String? _connectionError;
  String _tokenStatus = 'pending';
  String _roomStatus = 'disconnected';
  final List<String> _debugLines = [];

  @override
  void initState() {
    super.initState();
    _connectLiveKit();
    _startCountdownTicker();
  }

  Future<void> _connectLiveKit() async {
    setState(() {
      _connecting = true;
      _connectionError = null;
      _connectionStage = 'fetching_token';
      _tokenStatus = 'fetching';
      _roomStatus = 'connecting';
    });
    _addDebug('Starting LiveKit connection');
    try {
      final callService = CallService(ref.read(supabaseProvider));
      final tokenData = await callService.getLiveKitToken(roomName: widget.callId);
      final url = tokenData['url'] ?? '';
      final token = tokenData['token'] ?? '';
      if (url.isEmpty || token.isEmpty) {
        throw Exception('Missing LiveKit url/token');
      }
      _addDebug('Token fetched, connecting room');
      setState(() {
        _tokenStatus = 'ok';
        _connectionStage = 'connecting_room';
      });

      final room = Room(
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );
      await room.connect(url, token);
      await room.localParticipant?.setMicrophoneEnabled(true);
      await room.localParticipant?.setCameraEnabled(widget.enableVideo);

      room.addListener(_onRoomEvent);
      _addDebug('Room connected');

      if (mounted) {
        setState(() {
          _room = room;
          _connecting = false;
          _roomStatus = 'connected';
          _connectionStage = 'connected';
        });
      }
    } catch (e) {
      _addDebug('Connect failed: $e');
      if (mounted) {
        setState(() {
          _connecting = false;
          _connectionError = '$e';
          _connectionStage = 'failed';
          _roomStatus = 'failed';
          _tokenStatus = _tokenStatus == 'fetching' ? 'failed' : _tokenStatus;
        });
      }
    }
  }

  void _onRoomEvent() {
    _addDebug(
      'Room update: remotes=${_room?.remoteParticipants.length ?? 0}, '
      'videoRemote=${_firstRemoteVideoTrack() != null}',
    );
    if (mounted) setState(() {});
  }

  void _addDebug(String message) {
    final now = DateTime.now();
    final ts =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    final line = '$ts $message';
    _debugLines.insert(0, line);
    if (_debugLines.length > 8) {
      _debugLines.removeLast();
    }
  }

  void _startCountdownTicker() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_estimatedSecondsLeft == null || _estimateUpdatedAt == null) return;
      final elapsed = DateTime.now().difference(_estimateUpdatedAt!).inSeconds;
      final remaining = (_estimatedSecondsLeft! - elapsed).clamp(0, 24 * 60 * 60);
      setState(() => _displaySecondsLeft = remaining);
    });
  }

  String _formatSeconds(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _room?.removeListener(_onRoomEvent);
    _room?.disconnect();
    _room?.dispose();
    super.dispose();
  }

  VideoTrack? _firstRemoteVideoTrack() {
    if (_room == null) return null;
    for (final participant in _room!.remoteParticipants.values) {
      for (final publication in participant.videoTrackPublications) {
        if (publication.subscribed && publication.track != null) {
          return publication.track as VideoTrack?;
        }
      }
    }
    return null;
  }

  VideoTrack? _localVideoTrack() {
    final participant = _room?.localParticipant;
    if (participant == null) return null;
    for (final publication in participant.videoTrackPublications) {
      if (publication.track != null) {
        return publication.track as VideoTrack?;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final client = ref.watch(supabaseProvider);
    final stream = client
        .from('call_sessions')
        .stream(primaryKey: ['id'])
        .eq('id', widget.callId);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final data = snapshot.data?.isNotEmpty == true ? snapshot.data!.first : <String, dynamic>{};
        _callActive = (data['is_active'] as bool?) ?? true;
        _lowBalance = (data['low_balance_warning'] as bool?) ?? false;
        _estimatedSecondsLeft = (data['estimated_seconds_left'] as num?)?.toInt();
        final estimateTimestamp = data['estimate_updated_at'] as String?;
        if (estimateTimestamp != null) {
          _estimateUpdatedAt = DateTime.tryParse(estimateTimestamp);
        }
        if (_estimatedSecondsLeft != null && _estimateUpdatedAt != null) {
          final elapsed = DateTime.now().difference(_estimateUpdatedAt!).inSeconds;
          _displaySecondsLeft = (_estimatedSecondsLeft! - elapsed).clamp(0, 24 * 60 * 60);
        }

        if (!_callActive) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).pop();
          });
        }

        final remoteTrack = _firstRemoteVideoTrack();
        final localTrack = _localVideoTrack();
        final remoteCount = _room?.remoteParticipants.length ?? 0;
        final diagnostics = <String>[
          'stage=$_connectionStage',
          'token=$_tokenStatus',
          'room=$_roomStatus',
          'remote_count=$remoteCount',
          'remote_video=${remoteTrack != null}',
          'local_video=${localTrack != null}',
          'call_active=$_callActive',
        ];

        return Scaffold(
          appBar: AppBar(title: Text(widget.enableVideo ? 'Video Call' : 'Audio Call')),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_connecting) const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Text('Call ID: ${widget.callId}'),
                const SizedBox(height: 8),
                Text('Diagnostics: ${diagnostics.join(' | ')}',
                    style: Theme.of(context).textTheme.bodySmall),
                if (_connectionError != null)
                  Text('Error: $_connectionError',
                      style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 8),
                if (_estimatedSecondsLeft != null)
                  Text('Estimated balance time: ${_formatSeconds(_displaySecondsLeft)}'),
                if (_lowBalance)
                  const Text('Low balance warning!', style: TextStyle(color: Colors.orange)),
                const SizedBox(height: 12),
                if (widget.enableVideo)
                  Expanded(
                    child: Stack(
                      children: [
                        Container(
                          color: Colors.black,
                          child: remoteTrack != null
                              ? VideoTrackRenderer(remoteTrack)
                              : const Center(
                                  child: Text('Waiting for remote video...', style: TextStyle(color: Colors.white)),
                                ),
                        ),
                        if (localTrack != null)
                          Positioned(
                            right: 12,
                            top: 12,
                            width: 120,
                            height: 160,
                            child: Container(
                              color: Colors.black,
                              child: VideoTrackRenderer(localTrack),
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  Expanded(
                    child: Center(
                      child: Text(
                        _room == null ? 'Connecting...' : 'Audio call in progress',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _callActive
                          ? () async {
                              final callService = CallService(ref.read(supabaseProvider));
                              await callService.endCall(callId: widget.callId);
                            }
                          : null,
                      icon: const Icon(Icons.call_end),
                      label: const Text('End Call'),
                    ),
                    const SizedBox(width: 12),
                    if (widget.enableVideo)
                      ElevatedButton.icon(
                        onPressed: _room == null
                            ? null
                            : () async {
                                final enabled = _room!.localParticipant?.isCameraEnabled() ?? false;
                                await _room!.localParticipant?.setCameraEnabled(!enabled);
                                setState(() {});
                              },
                        icon: const Icon(Icons.videocam),
                        label: const Text('Toggle Camera'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 90,
                  child: ListView.builder(
                    itemCount: _debugLines.length,
                    itemBuilder: (context, index) => Text(
                      _debugLines[index],
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
