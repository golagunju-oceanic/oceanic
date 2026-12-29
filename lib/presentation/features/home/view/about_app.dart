import 'package:flutter/material.dart';
import 'package:oceanic/core/constants/app_info.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AboutAppPage extends StatefulWidget {
  const AboutAppPage({super.key});

  @override
  State<AboutAppPage> createState() => _AboutAppPageState();
}

class _AboutAppPageState extends State<AboutAppPage> {
  final _app = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final body = TextStyle(
      fontSize: 15,
      height: 1.5,
      color: scheme.onSurface.withValues(alpha: 0.8),
    );
    final small = TextStyle(
      fontSize: 12,
      height: 1.5,
      color: scheme.onSurface.withValues(alpha: 0.6),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About this app')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            Image.asset(
              isDark
                  ? 'assets/images/OHMLdark.png'
                  : 'assets/images/OHML.png',
              height: 80,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 12),
            FutureBuilder<PackageInfo>(
              future: _app,
              builder: (context, snapshot) => Text(
                snapshot.hasData ? 'Version ${snapshot.data!.version}' : '',
                textAlign: TextAlign.center,
                style: small,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'The Oceanic Health app lets you see your plan and benefits, find a hospital, speak to a doctor, and send authorization and reimbursement requests.',
              style: body,
            ),
            const SizedBox(height: 16),
            Text('Oceanic Health Management Limited\n$kOfficeAddress', style: body),
            const SizedBox(height: 48),
            Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
            const SizedBox(height: 12),
            Text(
              'Like most apps, this one uses some free software made by other people. Their licences ask us to credit them.',
              style: small,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'Oceanic Health',
                ),
                child: Text(
                  'View software credits',
                  style: small.copyWith(decoration: TextDecoration.underline),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
