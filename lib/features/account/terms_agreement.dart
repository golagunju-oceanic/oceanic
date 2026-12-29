import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/constants/app_info.dart';
import 'package:oceanic/core/network/network_exception.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/presentation/widgets/app_actions.dart';

/// Shows the terms once to an enrollee who hasn't agreed to the current
/// version. If the server can't be reached they carry on into the app and are
/// asked next time, so a bad connection never locks anyone out of care.
Future<void> askForTerms(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final String version;
  try {
    final response = await container
        .read(apiClientProvider)
        .get('/account/terms');
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    if (data['accepted'] == true) return;
    version = data['version'] as String;
  } catch (error) {
    debugPrint('[TERMS] Could not check: $error');
    return;
  }

  // Don't cover a call, or anything else opened in the meantime.
  if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => TermsAgreementPage(version: version),
    ),
  );
}

class TermsAgreementPage extends ConsumerStatefulWidget {
  const TermsAgreementPage({super.key, required this.version});

  final String version;

  @override
  ConsumerState<TermsAgreementPage> createState() => _TermsAgreementPageState();
}

class _TermsAgreementPageState extends ConsumerState<TermsAgreementPage> {
  bool _agreed = false;
  bool _saving = false;
  String? _error;

  Future<void> _accept() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post('/account/terms/accept', body: {'version': widget.version});
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is DioException
            ? NetworkException.fromDio(error).toString()
            : 'Something went wrong. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                  children: [
                    Text(
                      'Before you start',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'These are the main points of our terms.',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _Point(
                      icon: Icons.emergency_outlined,
                      title: 'Not for emergencies',
                      text:
                          'In an emergency, go to the nearest hospital or call $kSupportPhone.',
                    ),
                    const _Point(
                      icon: Icons.health_and_safety_outlined,
                      title: 'Your policy decides your cover',
                      text:
                          'If the app and your policy document differ, the policy document applies.',
                    ),
                    const _Point(
                      icon: Icons.receipt_long_outlined,
                      title: 'Requests are reviewed',
                      text:
                          'Sending a claim or authorization does not mean it is approved.',
                    ),
                    const _Point(
                      icon: Icons.lock_outline_rounded,
                      title: 'Keep your account private',
                      text:
                          'Don\'t share your password or use another person\'s account.',
                    ),
                    const SizedBox(height: 4),
                    _LinkRow(
                      label: 'Read the full Terms of Service',
                      onTap: () => openWebPage(context, kTermsUrl),
                    ),
                    _LinkRow(
                      label: 'Read the Privacy Policy',
                      onTap: () => openWebPage(context, kPrivacyPolicyUrl),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  children: [
                    CheckboxListTile(
                      value: _agreed,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _agreed = value ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'I agree to the Terms of Service and have read the Privacy Policy.',
                        style: TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: _agreed && !_saving ? _accept : null,
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Agree and continue'),
                      ),
                    ),
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => confirmLogout(context, ref),
                      child: const Text('Log out instead'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24, color: scheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: scheme.primary,
        ),
      ),
      trailing: Icon(
        Icons.open_in_new_rounded,
        size: 18,
        color: scheme.primary,
      ),
    );
  }
}
