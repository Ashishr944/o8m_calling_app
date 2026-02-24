import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/host_service.dart';
import '../../providers/providers.dart';

class HostProfileScreen extends ConsumerStatefulWidget {
  const HostProfileScreen({super.key});

  @override
  ConsumerState<HostProfileScreen> createState() => _HostProfileScreenState();
}

class _HostProfileScreenState extends ConsumerState<HostProfileScreen> {
  final _textRateController = TextEditingController();
  final _audioRateController = TextEditingController();
  final _videoRateController = TextEditingController();
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _textRateController.dispose();
    _audioRateController.dispose();
    _videoRateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(supabaseProvider).auth.currentUser?.id ?? '';
    final hostAsync = ref.watch(hostProfileProvider(uid));
    return hostAsync.when(
      data: (host) {
        if (host == null) {
          return const Center(child: Text('Host profile not found'));
        }
        if (!_initialized) {
          _textRateController.text = host.textRate.toString();
          _audioRateController.text = host.audioRate.toString();
          _videoRateController.text = host.videoRate.toString();
          _initialized = true;
        }

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                value: host.isOnline,
                onChanged: (value) async {
                  final service = HostService(ref.read(supabaseProvider));
                  await service.updateOnline(hostId: uid, isOnline: value);
                },
                title: const Text('Online'),
              ),
              TextField(
                controller: _textRateController,
                decoration: const InputDecoration(labelText: 'Text rate (₹/message)'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: _audioRateController,
                decoration: const InputDecoration(labelText: 'Audio rate (₹/minute)'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: _videoRateController,
                decoration: const InputDecoration(labelText: 'Video rate (₹/minute)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () async {
                        setState(() {
                          _loading = true;
                          _error = null;
                        });
                        try {
                          final service = HostService(ref.read(supabaseProvider));
                          await service.updateRates(
                            hostId: uid,
                            textRate: double.parse(_textRateController.text),
                            audioRate: double.parse(_audioRateController.text),
                            videoRate: double.parse(_videoRateController.text),
                          );
                        } catch (e) {
                          setState(() => _error = e.toString());
                        } finally {
                          if (mounted) {
                            setState(() => _loading = false);
                          }
                        }
                      },
                child: _loading ? const CircularProgressIndicator() : const Text('Save Rates'),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}
