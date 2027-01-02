import 'package:oceanic/core/theme/appearance_sheet.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/constants/app_info.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/notifications/domain/entities/notification_preferences.dart';
import 'package:oceanic/features/notifications/presentation/providers/notification_preferences_provider.dart';
import 'package:oceanic/presentation/features/home/view/about_app.dart';
import 'package:oceanic/presentation/features/home/view/delete_profile.dart';
import 'package:oceanic/presentation/features/home/view/help_support.dart';
import 'package:oceanic/presentation/features/home/view/profile.dart';
import 'package:oceanic/presentation/widgets/app_actions.dart';
import 'package:oceanic/presentation/widgets/change_password_sheet.dart';
import 'package:oceanic/presentation/widgets/drawer.dart';
import 'package:oceanic/presentation/widgets/floating_app_bar.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with WidgetsBindingObserver {
  // Kept on the server, so it follows the enrollee to a new phone.
  NotificationPreferences? _preferences;
  bool _preferencesLoading = true;
  bool _preferencesSaving = false;
  String? _preferencesError;

  /// Notifications are switched off for the app in the phone's own settings.
  bool _blockedOnPhone = false;

  // Null until we know whether this phone has a fingerprint or face reader.
  bool? _biometricsOn;
  PackageInfo? _app;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadNotificationPreferences();
      _checkPhoneNotifications();
      _loadPhoneDetails();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // They may be coming back from the phone's settings.
    if (state == AppLifecycleState.resumed) _checkPhoneNotifications();
  }

  Future<void> _checkPhoneNotifications() async {
    try {
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      if (!mounted) return;
      setState(() {
        _blockedOnPhone =
            settings.authorizationStatus == AuthorizationStatus.denied;
      });
    } catch (_) {
      // Not known, so say nothing about it.
    }
  }

  Future<void> _loadPhoneDetails() async {
    final auth = ref.read(authProvider.notifier);
    final app = await PackageInfo.fromPlatform();
    final isOn = await auth.canUseBiometrics()
        ? await auth.isBiometricLoginOn()
        : null;
    if (!mounted) return;
    setState(() {
      _app = app;
      _biometricsOn = isOn;
    });
  }

  Future<void> _setBiometrics(bool isOn) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _biometricsOn = isOn);
    await ref.read(authProvider.notifier).setBiometricLogin(isOn);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isOn
              ? 'It will work after you next sign in with your password'
              : 'Your saved sign-in details were removed from this phone',
        ),
      ),
    );
  }

  Future<void> _loadNotificationPreferences() async {
    final role = ref.read(authProvider).user?.role.toLowerCase();
    if (role != 'member') {
      setState(() {
        _preferencesLoading = false;
        _preferencesError =
            'Health notification preferences are available to enrollees only.';
      });
      return;
    }

    setState(() {
      _preferencesLoading = true;
      _preferencesError = null;
    });

    try {
      final data = await ref
          .read(notificationPreferencesRepositoryProvider)
          .getPreferences();
      if (!mounted) return;
      setState(() {
        _preferences = data;
        _preferencesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _preferencesLoading = false;
        _preferencesError = 'Unable to load notification preferences.';
      });
    }
  }

  Future<void> _setDailyTips(bool isOn) async {
    if (_preferencesLoading || _preferencesSaving || _preferences == null) {
      return;
    }

    setState(() => _preferencesSaving = true);
    try {
      final updated = await ref
          .read(notificationPreferencesRepositoryProvider)
          .updatePreferences(dailyHealthTips: isOn);
      if (!mounted) return;
      setState(() => _preferences = updated);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save notification preferences. Try again.'),
        ),
      );
      // Existing switch values are retained when the API fails.
    } finally {
      if (mounted) setState(() => _preferencesSaving = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  bool get _canEditNotificationPreferences =>
      _preferences != null && !_preferencesLoading && !_preferencesSaving;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final primaryBg = scheme.primary.withValues(alpha: 0.1);
    final dangerBg = scheme.error.withValues(alpha: 0.1);

    return Scaffold(
      key: _scaffoldKey, // Connected Scaffold Key
      drawer: const CustomDrawer(), // Added Drawer Widget
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Settings List
            ListView(
              controller: _scrollController, // Connected ScrollController
              padding: const EdgeInsets.fromLTRB(
                20,
                88,
                20,
                32,
              ), // Top padding prevents header overlap
              children: [
                // --- ACCOUNT & PROFILE ---
                const _SectionLabel('Account & Identity'),
                const SizedBox(height: 8),
                _SettingsCard(
                  children: [
                    _SettingsTile(
                      icon: CupertinoIcons.person_crop_circle_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Personal Profile',
                      subtitle: 'View member ID & info',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfileScreen(),
                          ),
                        );
                      },
                    ),
                    const _Divider(),
                    _SettingsTile(
                      icon: CupertinoIcons.lock_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Change Password',
                      subtitle: 'Update your login password',
                      onTap: () => showChangePasswordSheet(context),
                    ),
                    if (_biometricsOn != null) ...[
                      const _Divider(),
                      _ToggleTile(
                        icon: CupertinoIcons.viewfinder,
                        iconBg: primaryBg,
                        iconColor: scheme.primary,
                        label: 'Biometric sign-in',
                        subtitle: 'Use your fingerprint or face',
                        value: _biometricsOn!,
                        activeColor: scheme.primary,
                        onChanged: _setBiometrics,
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 24),

                // --- NOTIFICATIONS ---
                const _SectionLabel('Appearance'),
                const SizedBox(height: 8),
                _SettingsCard(
                  children: [
                    _SettingsTile(
                      icon: CupertinoIcons.moon_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Light or dark mode',
                      subtitle: 'Change how the app looks',
                      onTap: () => showAppearanceSheet(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const _SectionLabel('Notifications'),
                const SizedBox(height: 8),
                _SettingsCard(
                  children: [
                    if (_blockedOnPhone) ...[
                      _SettingsTile(
                        icon: CupertinoIcons.bell_slash_fill,
                        iconBg: dangerBg,
                        iconColor: scheme.error,
                        label: 'Notifications are blocked on this phone',
                        subtitle:
                            'You may miss calls from your doctor. Tap to turn them on',
                        onTap: openAppSettings,
                      ),
                      const _Divider(),
                    ],
                    if (_preferencesLoading || _preferencesSaving)
                      const LinearProgressIndicator(minHeight: 2),
                    if (_preferencesError != null) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _preferencesError!,
                                style: TextStyle(
                                  color: scheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _preferencesLoading
                                  ? null
                                  : _loadNotificationPreferences,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                      const _Divider(),
                    ],
                    _ToggleTile(
                      icon: CupertinoIcons.heart_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Daily health tips',
                      subtitle: 'One short tip each day',
                      value: _preferences?.dailyHealthTips ?? true,
                      activeColor: scheme.primary,
                      onChanged: _canEditNotificationPreferences
                          ? _setDailyTips
                          : null,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // --- LEGAL & SUPPORT ---
                const _SectionLabel('Support & Information'),
                const SizedBox(height: 8),
                _SettingsCard(
                  children: [
                    _SettingsTile(
                      icon: CupertinoIcons.question_circle_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Help & support',
                      subtitle: 'FAQs, phone and email',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const HelpSupportScreen(),
                        ),
                      ),
                    ),
                    const _Divider(),
                    _SettingsTile(
                      icon: CupertinoIcons.mail_solid,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Email us',
                      subtitle: kSupportEmail,
                      onTap: () => emailSupport(
                        context,
                        subject: 'Feedback on the app',
                      ),
                    ),
                    const _Divider(),
                    _SettingsTile(
                      icon: CupertinoIcons.lock_shield_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Privacy policy',
                      onTap: () => openWebPage(context, kPrivacyPolicyUrl),
                    ),
                    const _Divider(),
                    _SettingsTile(
                      icon: CupertinoIcons.doc_text_fill,
                      iconBg: primaryBg,
                      iconColor: scheme.primary,
                      label: 'Terms of use',
                      onTap: () => openWebPage(context, kTermsUrl),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // --- ACCOUNT ACTIONS (DANGER ZONE) ---
                const _SectionLabel('Account Actions'),
                const SizedBox(height: 8),
                _SettingsCard(
                  children: [
                    _SettingsTile(
                      icon: CupertinoIcons.person_badge_minus_fill,
                      iconBg: dangerBg,
                      iconColor: scheme.error,
                      label: 'Delete my account',
                      labelColor: scheme.error,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DeleteProfilePage(),
                        ),
                      ),
                    ),
                    const _Divider(),
                    _SettingsTile(
                      icon: CupertinoIcons.square_arrow_right_fill,
                      iconBg: dangerBg,
                      iconColor: scheme.error,
                      label: 'Log out',
                      labelColor: scheme.error,
                      onTap: () => confirmLogout(context, ref),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // App Version Footer
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Oceanic Health HMO',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _app == null
                            ? ''
                            : 'Version ${_app!.version} (${_app!.buildNumber})',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface.withValues(alpha: 0.35),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const AboutAppPage(),
                          ),
                        ),
                        child: Text(
                          'About this app',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Connected FloatingAppBar
            FloatingAppBar(
              scrollController: _scrollController,
              text: 'Settings',
              onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ],
        ),
      ),
    );
  }
}

// --- UI CARD & TILE HELPERS ---

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: scheme.primary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String? subtitle;
  final Color? labelColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    this.subtitle,
    required this.onTap,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            _IconBox(icon: icon, bg: iconBg, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: labelColor ?? scheme.onSurface,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: scheme.onSurface.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String? subtitle;
  final bool value;
  final Color activeColor;
  final ValueChanged<bool>? onChanged;

  const _ToggleTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    this.subtitle,
    required this.value,
    required this.activeColor,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _IconBox(icon: icon, bg: iconBg, color: iconColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: activeColor,
          ),
        ],
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color color;

  const _IconBox({required this.icon, required this.bg, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Divider(
      height: 1,
      indent: 64,
      endIndent: 16,
      color: scheme.outlineVariant.withValues(alpha: 0.3),
    );
  }
}
