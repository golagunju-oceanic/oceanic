import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/account/account_repository.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';

/// Works for enrollees and doctors.
Future<void> showChangePasswordSheet(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(sheetContext).viewInsets.bottom + 24,
      ),
      child: ChangePasswordForm(
        title: 'Change password',
        onChanged: () => Navigator.pop(sheetContext, true),
      ),
    ),
  );
  if (changed == true) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Your password has been changed')),
    );
  }
}

class ChangePasswordForm extends ConsumerStatefulWidget {
  const ChangePasswordForm({
    super.key,
    required this.title,
    this.currentLabel = 'Current password',
    this.onChanged,
  });

  final String title;
  final String currentLabel;
  final VoidCallback? onChanged;

  @override
  ConsumerState<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  bool _hidden = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final auth = ref.read(authProvider.notifier);
    try {
      final token = await ref
          .read(accountRepositoryProvider)
          .changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      // Fingerprint sign-in keeps a copy, which would now be the old password.
      await auth.updateBiometricPassword(_next.text);
      await auth.useNewLogin(token);
      if (mounted) widget.onChanged?.call();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String? Function(String value) check,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: _hidden,
        autocorrect: false,
        enableSuggestions: false,
        validator: (value) => check(value ?? ''),
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.all(16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: _hidden ? 'Show passwords' : 'Hide passwords',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _field(
            _current,
            widget.currentLabel,
            (value) =>
                value.isEmpty ? 'Enter your ${widget.currentLabel.toLowerCase()}' : null,
          ),
          _field(_next, 'New password', (value) {
            if (value.length < 8) return 'Use at least 8 characters';
            if (value == _current.text) return 'Choose a different password';
            return null;
          }),
          _field(
            _repeat,
            'New password again',
            (value) =>
                value == _next.text ? null : 'The new passwords are different',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(_error!, style: TextStyle(color: scheme.error)),
            ),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Change password'),
            ),
          ),
        ],
      ),
    );
  }
}
