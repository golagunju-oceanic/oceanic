import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';

import 'consultation_files.dart';

/// Shows every prescription for one appointment. Works during the call and
/// at any time after it, for both the doctor and the enrollee.
Future<void> showEPrescriptions(
  BuildContext context,
  String appointmentId, {
  bool isDoctor = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _EPrescriptionList(appointmentId: appointmentId, isDoctor: isDoctor),
  );
}

class _EPrescriptionList extends ConsumerStatefulWidget {
  const _EPrescriptionList({
    required this.appointmentId,
    required this.isDoctor,
  });

  final String appointmentId;
  final bool isDoctor;

  @override
  ConsumerState<_EPrescriptionList> createState() => _EPrescriptionListState();
}

class _EPrescriptionListState extends ConsumerState<_EPrescriptionList> {
  late Future<List<dynamic>> _list = _load();

  Future<List<dynamic>> _load() async {
    final dynamic response = await ref
        .read(apiClientProvider)
        .get(
          '/telemedicine/appointments/${widget.appointmentId}/e-prescriptions',
        );
    final dynamic body = response is Map ? response : response.data;
    return body['data'] as List<dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _list,
      builder: (context, snapshot) {
        final Widget content;
        if (snapshot.connectionState != ConnectionState.done) {
          content = const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          content = Center(
            child: TextButton(
              onPressed: () {
                final again = _load();
                setState(() => _list = again);
              },
              child: const Text('Could not load. Tap to try again'),
            ),
          );
        } else if (snapshot.data!.isEmpty) {
          content = const Center(child: Text('No prescription or lab test yet'));
        } else {
          content = ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [for (final item in snapshot.data!) _card(item as Map)],
          );
        }

        return SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              ListTile(
                title: Text(
                  'Prescriptions and lab tests',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                trailing: IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(child: content),
            ],
          ),
        );
      },
    );
  }

  Widget _status(IconData icon, String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Map<dynamic, dynamic> prescription) {
    final theme = Theme.of(context);
    final isCancelled = prescription['cancelledAt'] != null;
    final diagnosis = prescription['diagnosis'];
    final notes = prescription['notes'];
    final lab = prescription['labInvestigation'];
    final reviewNote = prescription['reviewNote'];
    final status = prescription['status'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCancelled)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'CANCELLED BY THE DOCTOR. DO NOT USE.',
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            if (!isCancelled && status == 'PENDING')
              _status(
                Icons.hourglass_top,
                widget.isDoctor
                    ? 'Waiting for approval by Oceanic Health'
                    : 'Your doctor prescribed medicine. Waiting for approval '
                          'by Oceanic Health.',
                Colors.orange,
              ),
            if (!isCancelled && status == 'APPROVED')
              _status(Icons.check_circle_outline, 'Approved', Colors.green),
            if (!isCancelled && status == 'REJECTED')
              _status(
                Icons.info_outline,
                widget.isDoctor
                    ? 'Not approved. ${reviewNote ?? ''}'
                    : 'This prescription was not approved. Your doctor has '
                          'been told.',
                theme.colorScheme.error,
              ),
            if (lab != null) ...[
              Text('Lab investigation', style: theme.textTheme.titleMedium),
              Text('$lab'),
              if (!widget.isDoctor && !isCancelled)
                TextButton.icon(
                  onPressed: () => showConsultationFiles(
                    context,
                    widget.appointmentId,
                    isDoctor: false,
                  ),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Add your lab result'),
                ),
              const SizedBox(height: 12),
            ],
            if (diagnosis != null) ...[
              Text('Diagnosis: $diagnosis'),
              const SizedBox(height: 12),
            ],
            for (final drug in prescription['items'] as List<dynamic>)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${drug['drugName']}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: isCancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    Text('Dosage: ${drug['dosage']}'),
                    Text('How often: ${drug['frequency']}'),
                    Text('For how long: ${drug['duration']}'),
                    if (drug['instructions'] != null)
                      Text('How to use it: ${drug['instructions']}'),
                  ],
                ),
              ),
            if (notes != null) Text('Notes: $notes'),
          ],
        ),
      ),
    );
  }
}
