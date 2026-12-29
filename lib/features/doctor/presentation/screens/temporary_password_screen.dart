import 'package:flutter/material.dart';
import 'package:oceanic/presentation/widgets/change_password_sheet.dart';

/// Shown to a doctor until they replace the temporary password an admin gave
/// them. The server refuses everything else until then.
class TemporaryPasswordScreen extends StatelessWidget {
  const TemporaryPasswordScreen({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
          children: [
            Text(
              'Your password is temporary, and an admin has seen it. Choose your own to protect your patients\' records.',
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            // The screen closes by itself once the password is changed.
            const ChangePasswordForm(
              title: 'Choose your password',
              currentLabel: 'Temporary password',
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onLogout, child: const Text('Log out')),
          ],
        ),
      ),
    );
  }
}
