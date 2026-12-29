import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/chat_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/connected_call_screen.dart';

class ConsultationAlertBanner extends ConsumerStatefulWidget {
  final AppointmentModel appointment;
  final bool isDoctor;

  const ConsultationAlertBanner({
    super.key,
    required this.appointment,
    required this.isDoctor,
  });

  @override
  ConsumerState<ConsultationAlertBanner> createState() =>
      _ConsultationAlertBannerState();
}

class _ConsultationAlertBannerState
    extends ConsumerState<ConsultationAlertBanner> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Update countdown every 30 seconds
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final aptTime = widget.appointment.appointmentDate.toLocal();
    final diff = aptTime.difference(now);
    final minutesLeft = diff.inMinutes;

    final durationMins = widget.appointment.durationMinutes;
    final isOngoing = diff.isNegative && diff.inMinutes.abs() <= durationMins;
    final isWithin5Minutes = minutesLeft >= 0 && minutesLeft <= 5;

    // Only show if consultation is within 5 minutes or currently ongoing
    if (!isWithin5Minutes && !isOngoing) {
      return const SizedBox.shrink();
    }

    final peerName = widget.isDoctor
        ? (widget.appointment.patient?.fullName ?? 'Patient Enrollee')
        : (widget.appointment.doctor?.fullName ?? 'Doctor');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOngoing
              ? [const Color(0xFF00796B), const Color(0xFF004D40)]
              : [const Color(0xFFE65100), const Color(0xFFBF360C)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isOngoing ? Colors.teal : Colors.deepOrange).withValues(
              alpha: 0.3,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.alarm, color: Colors.white, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      isOngoing
                          ? "HAPPENING NOW"
                          : "STARTING IN $minutesLeft MIN",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                widget.appointment.type,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            "Consultation with $peerName",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isOngoing
                ? "Your consultation session is currently active."
                : "Your appointment starts in approximately $minutesLeft minutes.",
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // WhatsApp Chat Button
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.chat, size: 16),
                  label: const Text("Chat"),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(
                          appointment: widget.appointment,
                          isDoctor: widget.isDoctor,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              // Call Now Button
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: isOngoing
                        ? Colors.teal[900]
                        : Colors.deepOrange[900],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: Icon(
                    widget.appointment.isVideo ? Icons.videocam : Icons.call,
                    size: 16,
                  ),
                  label: const Text(
                    "Join Call",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    final callVm = ref.read(telemedicineViewModelProvider);
                    callVm.startCallRing(widget.appointment.id);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ConnectedCallScreen(
                          viewModel: callVm,
                          isVideo: widget.appointment.isVideo,
                          isDoctor: widget.isDoctor,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
