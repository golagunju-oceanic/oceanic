import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/account/account_repository.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/auth_screen.dart';

/// Closes the enrollee's app account. Apple and Google both look for this.
class DeleteProfilePage extends ConsumerStatefulWidget {
  const DeleteProfilePage({super.key});

  @override
  ConsumerState<DeleteProfilePage> createState() => _DeleteProfilePageState();
}

class _DeleteProfilePageState extends ConsumerState<DeleteProfilePage> {
  final _password = TextEditingController();
  final _reason = TextEditingController();

  bool _understood = false;
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_password.text.isEmpty) {
      setState(() => _error = 'Enter your password');
      return;
    }
    setState(() {
      _deleting = true;
      _error = null;
    });

    final navigator = Navigator.of(context);
    final auth = ref.read(authProvider.notifier);
    try {
      await ref
          .read(accountRepositoryProvider)
          .deleteAccount(
            password: _password.text,
            reason: _reason.text.trim(),
          );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = error.toString();
      });
      return;
    }

    // The account is closed. Whatever happens now, leave the signed-in app.
    try {
      await auth.setBiometricLogin(false);
      await auth.logout();
    } catch (_) {
      // The server already refuses the old login.
    }
    if (!navigator.mounted) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
      (_) => false,
    );
    await showDialog<void>(
      context: navigator.context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Your account is closed'),
        content: const Text(
          'You have been signed out. Your health plan is not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    InputDecoration field(String label) => InputDecoration(
      labelText: label,
      contentPadding: const EdgeInsets.all(16),
      border: border,
      enabledBorder: border,
    );

    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Delete my account')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
          children: [
            const Text(
              'This closes your app account straight away.',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            const _Points(
              title: 'What is deleted',
              points: [
                'Your access to the app',
                'Notifications on all your phones, and your settings',
                'Consultations you booked that have not happened, which are cancelled',
              ],
            ),
            const _Points(
              title: 'What stays',
              points: [
                'Your health plan. You can still use it with your member card',
                'Your claims, authorizations, prescriptions and consultation records, for as long as the law requires',
              ],
            ),
            TextField(
              controller: _reason,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              enabled: !_deleting,
              decoration: field('Why are you leaving? (optional)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _password,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              enabled: !_deleting,
              decoration: field('Your password'),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _understood,
              onChanged: _deleting
                  ? null
                  : (value) => setState(() => _understood = value ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                'I understand I will not be able to sign in again',
                style: TextStyle(fontSize: 14),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_error!, style: TextStyle(color: scheme.error)),
              ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                onPressed: _understood && !_deleting ? _delete : null,
                child: Text(_deleting ? 'Deleting...' : 'Delete my account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({required this.title, required this.points});
  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        for (final point in points)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('•  '),
                Expanded(child: Text(point, style: const TextStyle(height: 1.4))),
              ],
            ),
          ),
      ],
    ),
  );
}
