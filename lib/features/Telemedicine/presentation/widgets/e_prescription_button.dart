import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';

/// Opens the prescription form over the call, so the call keeps running.
/// Works on video and audio calls.
Future<void> showEPrescriptionForm(
  BuildContext context,
  String appointmentId,
) async {
  final messenger = ScaffoldMessenger.of(context);

  final sent = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Closed only with the X, so a stray touch cannot lose the form.
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _EPrescriptionForm(appointmentId: appointmentId),
  );

  if (sent != null) {
    messenger.showSnackBar(SnackBar(content: Text(sent)));
  }
}

/// The text boxes for one drug.
class _DrugFields {
  final name = TextEditingController();
  final dosage = TextEditingController();
  final frequency = TextEditingController();
  final duration = TextEditingController();
  final instructions = TextEditingController();

  List<TextEditingController> get all => [
    name,
    dosage,
    frequency,
    duration,
    instructions,
  ];

  bool get isBlank => all.every((field) => field.text.trim().isEmpty);

  Map<String, dynamic> toJson() => {
    'drugName': name.text.trim(),
    'dosage': dosage.text.trim(),
    'frequency': frequency.text.trim(),
    'duration': duration.text.trim(),
    'instructions': instructions.text.trim(),
  };

  void dispose() {
    for (final controller in all) {
      controller.dispose();
    }
  }
}

class _EPrescriptionForm extends ConsumerStatefulWidget {
  const _EPrescriptionForm({required this.appointmentId});

  final String appointmentId;

  @override
  ConsumerState<_EPrescriptionForm> createState() => _EPrescriptionFormState();
}

class _EPrescriptionFormState extends ConsumerState<_EPrescriptionForm> {
  static const _maxDrugs = 20;

  final _formKey = GlobalKey<FormState>();
  final _diagnosis = TextEditingController();
  final _notes = TextEditingController();
  final _lab = TextEditingController();
  final List<_DrugFields> _drugs = [_DrugFields()];

  /// The same for every tap of Send on this form, so a slow network and a
  /// second tap cannot save the prescription twice.
  late final String _requestId;

  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final random = Random.secure();
    _requestId = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  @override
  void dispose() {
    _diagnosis.dispose();
    _notes.dispose();
    _lab.dispose();
    for (final drug in _drugs) {
      drug.dispose();
    }
    super.dispose();
  }

  bool get _hasText => [
    _diagnosis,
    _notes,
    _lab,
    for (final drug in _drugs) ...drug.all,
  ].any((controller) => controller.text.trim().isNotEmpty);

  Future<void> _close() async {
    if (_sending) return;

    if (_hasText) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Discard this?'),
          content: const Text('It has not been sent to the patient.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Keep writing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }

    if (mounted) Navigator.pop(context);
  }

  void _removeDrug(int index) {
    final removed = _drugs[index];
    setState(() => _drugs.removeAt(index));
    // After this frame, because the text boxes are still on screen until then.
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  Future<void> _send() async {
    if (_sending || !_formKey.currentState!.validate()) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      final response = await ref
          .read(apiClientProvider)
          .post(
            '/telemedicine/appointments/${widget.appointmentId}/e-prescriptions',
            body: {
              'requestId': _requestId,
              'diagnosis': _diagnosis.text.trim(),
              'notes': _notes.text.trim(),
              'labInvestigation': _lab.text.trim(),
              'items': [
                for (final drug in _drugs)
                  if (!drug.isBlank) drug.toJson(),
              ],
            },
          );
      if (mounted) {
        Navigator.pop(context, '${response.data['message'] ?? 'Sent'}');
      }
    } catch (e) {
      // The form stays open with everything the doctor typed.
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    bool required = true,
    int maxLength = 100,
    int maxLines = 1,
    _DrugFields? drug,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        enabled: !_sending,
        maxLength: maxLength,
        minLines: 1,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        // Autocorrect can silently change a drug name.
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: required ? label : '$label (optional)',
          hintText: hint,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (!required || (value != null && value.trim().isNotEmpty)) {
            return null;
          }
          // An empty drug is left out when there is a lab investigation.
          final canSkip =
              drug != null && drug.isBlank && _lab.text.trim().isNotEmpty;
          return canSkip ? null : '$label is required';
        },
      ),
    );
  }

  Widget _drugCard(int index) {
    final drug = _drugs[index];
    return Card(
      key: ObjectKey(drug),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  'Drug ${index + 1}',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Remove drug',
                  onPressed: _drugs.length == 1 || _sending
                      ? null
                      : () => _removeDrug(index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            _field(drug.name, 'Drug name', maxLength: 200, drug: drug),
            _field(
              drug.dosage,
              'Dosage',
              hint: 'e.g. 500 mg, 1 tablet',
              drug: drug,
            ),
            _field(
              drug.frequency,
              'How often',
              hint: 'e.g. Twice daily',
              drug: drug,
            ),
            _field(
              drug.duration,
              'For how long',
              hint: 'e.g. 5 days',
              drug: drug,
            ),
            _field(
              drug.instructions,
              'How to use it',
              hint: 'e.g. After food',
              required: false,
              maxLength: 500,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                child: Row(
                  children: [
                    Text(
                      'Prescription or lab test',
                      style: theme.textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _sending ? null : _close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field(
                        _diagnosis,
                        'Diagnosis',
                        required: false,
                        maxLength: 500,
                        maxLines: 3,
                      ),
                      _field(
                        _lab,
                        'Lab investigation',
                        hint: 'e.g. I suspect malaria. Please do an MP test',
                        required: false,
                        maxLength: 2000,
                        maxLines: 4,
                      ),
                      const Text(
                        'For a lab test only, leave the drug below empty.',
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < _drugs.length; i++) _drugCard(i),
                      if (_drugs.length < _maxDrugs)
                        OutlinedButton.icon(
                          onPressed: _sending
                              ? null
                              : () => setState(() => _drugs.add(_DrugFields())),
                          icon: const Icon(Icons.add),
                          label: const Text('Add another drug'),
                        ),
                      const SizedBox(height: 16),
                      _field(
                        _notes,
                        'Notes for the patient',
                        required: false,
                        maxLength: 2000,
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _sending ? null : _send,
                    child: Text(_sending ? 'Sending...' : 'Send'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
