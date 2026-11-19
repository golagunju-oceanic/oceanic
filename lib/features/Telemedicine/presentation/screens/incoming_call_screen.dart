import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../provider/telemedicine_provider.dart';
import '../viewmodel/telemedicine_viewmodel.dart';
import 'connected_call_screen.dart';

class IncomingCallScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = viewModel ?? ref.watch(telemedicineViewModelProvider);

    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            CircleAvatar(
              radius: 50,
              backgroundColor: Colors.blueAccent.withValues(alpha: 0.3),
              child: const Icon(Icons.person, size: 55, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              callerName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isVideo
                  ? "Incoming Video Consultation"
                  : "Incoming Audio Consultation",
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: 45),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FloatingActionButton(
                    heroTag: "decline",
                    backgroundColor: Colors.redAccent,
                    onPressed: () {
                      vm?.endConsultation();
                      Navigator.pop(context);
                    },
                    child: const Icon(Icons.call_end, color: Colors.white),
                  ),
                  FloatingActionButton(
                    heroTag: "accept",
                    backgroundColor: Colors.green,
                    onPressed: () {
                      vm?.answerIncomingCall(callId, appointmentId);
                      if (vm != null) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ConnectedCallScreen(
                              viewModel: vm,
                              isVideo: isVideo,
                            ),
                          ),
                        );
                      }
                    },
                    child: const Icon(Icons.call, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
