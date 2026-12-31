import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';

import '../provider/telemedicine_booking_provider.dart';

const _states = [
  'Abia', 'Abuja (FCT)', 'Adamawa', 'Akwa Ibom', 'Anambra', 'Bauchi', //
  'Bayelsa', 'Benue', 'Borno', 'Cross River', 'Delta', 'Ebonyi', 'Edo', //
  'Ekiti', 'Enugu', 'Gombe', 'Imo', 'Jigawa', 'Kaduna', 'Kano', 'Katsina', //
  'Kebbi', 'Kogi', 'Kwara', 'Lagos', 'Nasarawa', 'Niger', 'Ogun', 'Ondo', //
  'Osun', 'Oyo', 'Plateau', 'Rivers', 'Sokoto', 'Taraba', 'Yobe', 'Zamfara', //
];

/// Where to deliver medicine. Empty the first time. After that, the last
/// address is shown with an Edit button. The doctor never sees it.
class DeliveryAddressSection extends ConsumerStatefulWidget {
  const DeliveryAddressSection({super.key});

  @override
  ConsumerState<DeliveryAddressSection> createState() =>
      _DeliveryAddressSectionState();
}

class _DeliveryAddressSectionState
    extends ConsumerState<DeliveryAddressSection> {
  final _street = TextEditingController();
  final _area = TextEditingController();
  final _city = TextEditingController();
  final _landmark = TextEditingController();
  String? _state;

  bool _isLoading = true;
  bool _isEditing = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final controller in [_street, _area, _city, _landmark]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    ref.read(telemedicineBookingViewModelProvider).setAddress(null);
    try {
      final response = await ref
          .read(apiClientProvider)
          .get('/telemedicine/address');
      final saved = response.data['data'];
      if (!mounted) return;
      if (saved is Map) {
        _street.text = '${saved['street'] ?? ''}';
        _area.text = '${saved['area'] ?? ''}';
        _city.text = '${saved['city'] ?? ''}';
        _landmark.text = '${saved['landmark'] ?? ''}';
        _state = _states.contains(saved['state']) ? '${saved['state']}' : null;
        _isEditing = _state == null;
      }
    } catch (error) {
      // They can still type it.
      debugPrint('⚠️ Could not load the last address: $error');
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
    _changed();
  }

  bool get _isComplete =>
      _street.text.trim().length >= 5 &&
      _area.text.trim().length >= 2 &&
      _city.text.trim().length >= 2 &&
      _state != null;

  /// Tells the booking form the address, or null while it is incomplete.
  void _changed() {
    ref
        .read(telemedicineBookingViewModelProvider)
        .setAddress(
          _isComplete
              ? {
                  'street': _street.text.trim(),
                  'area': _area.text.trim(),
                  'city': _city.text.trim(),
                  'state': _state!,
                  'landmark': _landmark.text.trim(),
                }
              : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Delivery address',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'For delivering medicine if it is prescribed. Your doctor will not '
          'see it.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          const LinearProgressIndicator()
        else if (_isEditing)
          ..._form()
        else
          _savedCard(theme),
      ],
    );
  }

  Widget _savedCard(ThemeData theme) {
    final landmark = _landmark.text.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              [
                '${_street.text.trim()}, ${_area.text.trim()}',
                '${_city.text.trim()}, $_state',
                if (landmark.isNotEmpty) 'Near $landmark',
              ].join('\n'),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _isEditing = true),
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  List<Widget> _form() => [
    _field(_street, 'House number and street', maxLength: 200),
    _field(_area, 'Area', hint: 'For example: Ikeja GRA'),
    _field(_city, 'City or town'),
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _state,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'State',
          border: OutlineInputBorder(),
        ),
        items: [
          for (final state in _states)
            DropdownMenuItem(value: state, child: Text(state)),
        ],
        onChanged: (value) {
          setState(() => _state = value);
          _changed();
        },
      ),
    ),
    _field(
      _landmark,
      'Nearest landmark (optional)',
      hint: 'For example: opposite the filling station',
      maxLength: 200,
    ),
  ];

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLength = 100,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLength: maxLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => _changed(),
      ),
    );
  }
}
