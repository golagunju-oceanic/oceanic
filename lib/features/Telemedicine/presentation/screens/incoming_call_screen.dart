import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_ringer.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';

import '../provider/telemedicine_provider.dart';
import '../viewmodel/telemedicine_viewmodel.dart';
import 'connected_call_screen.dart';

class IncomingCallScreen extends ConsumerStatefulWidget {
  final String callId;
  final String appointmentId;
  final String callerName;
  final bool isVideo;
  final TelemedicineViewModel? viewModel;

  const IncomingCallScreen({
    super.key,
    required this.callId,
    required this.appointmentId,
    required this.callerName,
    this.isVideo = true,
    this.viewModel,
  });

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen> {
  late final TelemedicineViewModel _vm;
  StreamSubscription<Map<String, dynamic>>? _statusSub;
  StreamSubscription<Map<String, dynamic>>? _endedSub;
  Timer? _timeout;
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    _vm = widget.viewModel ?? ref.read(telemedicineViewModelProvider);
    _vm.prepareIncomingCall(widget.appointmentId);

    // Cancelled, missed, or answered on this person's other phone.
    _statusSub = CallNotificationService.onCallStatusChanged.listen(_onEvent);
    _endedSub = CallNotificationService.onCallEnded.listen(_onEvent);

    // The server stops ringing after 45 seconds. This is only for a phone
    // that lost its connection while ringing.
    _timeout = Timer(const Duration(seconds: 50), _close);
  }

  void _onEvent(Map<String, dynamic> event) {
    if (event['appointmentId']?.toString() == widget.appointmentId) _close();
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _endedSub?.cancel();
    _timeout?.cancel();
    super.dispose();
  }

  void _close() {
    if (_handled || !mounted) return;
    _handled = true;
    final route = ModalRoute.of(context);
    if (route != null) Navigator.of(context).removeRoute(route);
  }

  void _decline() {
    if (_handled) return;
    CallNotificationService.respondToCall(
      callId: widget.callId,
      accept: false,
    ).then((_) {
      if (defaultTargetPlatform == TargetPlatform.android) {
        CallRinger.stop(widget.callId);
      }
    });
    _close();
  }

  void _accept() {
    if (_handled) return;
    _handled = true;

    final role = ref.read(authProvider).user?.role.toUpperCase();
    _vm.answerIncomingCall(widget.callId, widget.appointmentId);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ConnectedCallScreen(
          viewModel: _vm,
          isVideo: widget.isVideo,
          isDoctor: role == 'DOCTOR',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _decline();
      },
      child: Scaffold(
        backgroundColor: Colors.blueGrey[900],
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.blueAccent.withValues(alpha: 0.3),
                  child: const Icon(
                    Icons.person,
                    size: 55,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  widget.callerName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.isVideo
                      ? 'Incoming Video Consultation'
                      : 'Incoming Audio Consultation',
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 45),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FloatingActionButton(
                        heroTag: 'decline_${widget.callId}',
                        tooltip: 'Decline',
                        backgroundColor: Colors.redAccent,
                        onPressed: _decline,
                        child: const Icon(Icons.call_end, color: Colors.white),
                      ),
                      FloatingActionButton(
                        heroTag: 'accept_${widget.callId}',
                        tooltip: 'Accept',
                        backgroundColor: Colors.green,
                        onPressed: _accept,
                        child: const Icon(Icons.call, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
