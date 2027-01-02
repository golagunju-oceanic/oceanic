import 'package:flutter/material.dart';
import 'package:oceanic/core/theme/app_theme_mode.dart';

/// Asks once after sign-in. Does nothing when a choice was already made, or
/// when something more important, such as a call, is on the screen.
Future<void> askForAppearanceOnce(BuildContext context) async {
  if (!AppThemeMode.instance.needsChoice) return;

  // Lets an answered call or a tapped notification open first.
  await Future<void>.delayed(const Duration(milliseconds: 900));
  if (!context.mounted || !AppThemeMode.instance.needsChoice) return;
  if (ModalRoute.of(context)?.isCurrent != true) return;

  await showAppearanceSheet(context, firstTime: true);
}

/// Lets the person choose light or dark. Each tap shows it straight away.
Future<void> showAppearanceSheet(
  BuildContext context, {
  bool firstTime = false,
}) async {
  final before = AppThemeMode.instance.mode.value;

  final chosen = await showModalBottomSheet<ThemeMode>(
    context: context,
    isScrollControlled: true,
    isDismissible: !firstTime,
    enableDrag: !firstTime,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AppearanceSheet(firstTime: firstTime),
  );

  if (chosen != null) {
    await AppThemeMode.instance.save(chosen);
  } else {
    AppThemeMode.instance.preview(before);
  }
}

class _AppearanceSheet extends StatelessWidget {
  const _AppearanceSheet({required this.firstTime});

  final bool firstTime;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !firstTime,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: AppThemeMode.instance.mode,
        builder: (context, mode, _) {
          final scheme = Theme.of(context).colorScheme;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Choose how the app looks',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  firstTime
                      ? 'Tap one to see it. You can change it later in Settings.'
                      : 'Tap one to see it.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: scheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _ModeCard(
                        label: 'Light',
                        icon: Icons.light_mode_rounded,
                        selected: mode != ThemeMode.dark,
                        onTap: () =>
                            AppThemeMode.instance.preview(ThemeMode.light),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ModeCard(
                        label: 'Dark',
                        icon: Icons.dark_mode_rounded,
                        selected: mode == ThemeMode.dark,
                        onTap: () =>
                            AppThemeMode.instance.preview(ThemeMode.dark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(mode),
                  child: Text(
                    mode == ThemeMode.dark ? 'Use dark mode' : 'Use light mode',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              width: 2,
              color: selected
                  ? scheme.primary
                  : scheme.onSurface.withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 34,
                color: selected
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
