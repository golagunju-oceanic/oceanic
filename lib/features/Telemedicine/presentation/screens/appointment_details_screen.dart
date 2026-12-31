import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/chat_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/connected_call_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/consultation_files.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/e_prescription_view.dart';

/// One consultation, for the enrollee.
class AppointmentDetailsScreen extends ConsumerWidget {
  final AppointmentModel appointment;

  const AppointmentDetailsScreen({super.key, required this.appointment});

  static String _statusText(String status) => switch (status) {
    'PENDING' => 'Waiting for the doctor to approve',
    'CONFIRMED' => 'Approved',
    'IN_PROGRESS' => 'In progress',
    'COMPLETED' => 'Finished',
    'CANCELLED' => 'Cancelled',
    'MISSED' => 'Missed',
    _ => status,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final date = appointment.appointmentDate.toLocal();
    final time =
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
    final canStart = appointment.isConfirmed || appointment.isInProgress;

    return Scaffold(
      appBar: AppBar(title: const Text('Consultation details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.doctor?.fullName ?? 'Your doctor',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(_statusText(appointment.status)),
                  const Divider(height: 28),
                  _fact('Type', appointment.typeLabel),
                  _fact('Date', '${date.day}/${date.month}/${date.year}'),
                  _fact('Time', time),
                  _fact('Length', '${appointment.durationMinutes} minutes'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (canStart)
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                icon: Icon(
                  appointment.isChat ? Icons.chat_rounded : Icons.call,
                ),
                label: Text(appointment.isChat ? 'Open chat' : 'Start call'),
                onPressed: () =>
                    appointment.isChat ? _openChat(context) : _call(context, ref),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _link(
                  Icons.science_outlined,
                  'Lab results and documents',
                  'Add a photo or PDF of your result',
                  () => showConsultationFiles(
                    context,
                    appointment.id,
                    isDoctor: false,
                  ),
                ),
                _link(
                  Icons.medication_outlined,
                  'Prescriptions and lab tests',
                  'What your doctor asked for',
                  () => showEPrescriptions(context, appointment.id),
                ),
                if (!appointment.isChat || !canStart)
                  _link(
                    Icons.history,
                    'Messages',
                    'Read your past messages',
                    () => _openChat(context),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openChat(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ChatScreen(appointment: appointment, isDoctor: false),
      ),
    );
  }

  void _call(BuildContext context, WidgetRef ref) {
    final callVm = ref.read(telemedicineViewModelProvider);
    callVm.startCallRing(appointment.id);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ConnectedCallScreen(viewModel: callVm),
      ),
    );
  }

  Widget _fact(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _link(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
