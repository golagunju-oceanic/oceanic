import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/constants/app_info.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/auth_screen.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a web page on top of the app, so closing it comes straight back.
Future<void> openWebPage(BuildContext context, String url) => _launch(
  context,
  Uri.parse(url),
  LaunchMode.inAppBrowserView,
  'This page could not be opened. Check your connection.',
);

/// Opens the phone's dialler with the number ready. It does not call by itself.
Future<void> callNumber(BuildContext context, String number) => _launch(
  context,
  Uri(scheme: 'tel', path: number),
  LaunchMode.externalApplication,
  'This device cannot make calls. The number is $number.',
);

Future<void> emailSupport(BuildContext context, {required String subject}) =>
    _launch(
      context,
      Uri(
        scheme: 'mailto',
        path: kSupportEmail,
        query: 'subject=${Uri.encodeComponent(subject)}',
      ),
      LaunchMode.externalApplication,
      'No email app was found. Write to $kSupportEmail.',
    );

Future<void> _launch(
  BuildContext context,
  Uri uri,
  LaunchMode mode,
  String problem,
) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: mode);
  } catch (_) {
    // Reported below.
  }
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(problem)));
}

/// Asks first, then signs out properly: the server stops sending this phone
/// notifications, the login is erased, and the last person's data is cleared.
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
  final scheme = Theme.of(context).colorScheme;
  final auth = ref.read(authProvider.notifier);
  final navigator = Navigator.of(context, rootNavigator: true);
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Log out?'),
      content: const Text(
        'You will need to sign in again. Calls and notifications will stop on this phone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  if (confirmed != true || !navigator.mounted) return;

  // Telling the server can take a few seconds on a slow connection.
  showDialog<void>(
    context: navigator.context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator.adaptive()),
    ),
  );

  try {
    await auth.logout();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
      (_) => false,
    );
  } catch (_) {
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Unable to log out. Please try again.')),
    );
  }
}
