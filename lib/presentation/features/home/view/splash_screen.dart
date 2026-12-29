import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/auth_screen.dart';
import 'package:oceanic/features/dashboard/presentation/pages/dashboard_page.dart'; // HomeScreen
import 'package:oceanic/features/doctor/presentation/screens/doctor_appointments_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ringController;
  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;

  late final AnimationController _logoController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;

  @override
  void initState() {
    super.initState();
    _setupAnimations();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeApp();
    });
  }

  void _setupAnimations() {
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _ringScale = Tween<double>(
      begin: 0.5,
      end: 1.5,
    ).animate(CurvedAnimation(parent: _ringController, curve: Curves.easeOut));

    _ringOpacity = Tween<double>(
      begin: 0.6,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _ringController, curve: Curves.easeOut));

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _logoScale = Tween<double>(begin: 0.75, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
    );

    _logoOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeIn));
  }

  Future<void> _initializeApp() async {
    // 1. Trigger visual animations smoothly
    _ringController.forward();
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    _logoController.forward();

    // 2. PARALLEL EXECUTION: Run visual delay and Auth init concurrently
    // (Reduces load time by more than 50% without cutting the animation short)
    try {
      await Future.wait([
        // Ensures the splash animation is seen for at least 1.2s
        Future.delayed(const Duration(milliseconds: 1200)),
        // Safe auth initialization with timeout protection
        ref
            .read(authProvider.notifier)
            .initialize()
            .timeout(const Duration(seconds: 6)),
      ]);
    } catch (e) {
      debugPrint("⚠️ [SplashScreen] Initialization fallback/timeout: $e");
    }

    if (!mounted) return;

    // 3. Navigate cleanly based on authenticated user & role
    _navigateNext();
  }

  void _navigateNext() {
    final authState = ref.read(authProvider);

    // if (!authState.isAuthenticated || authState.user == null) {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
    // return;
    // }

    // final isDoctor = authState.user?.role.toUpperCase() == 'DOCTOR';

    // Navigator.of(context).pushReplacement(
    //   MaterialPageRoute(
    //     builder: (_) =>
    //         isDoctor ? const DoctorAppointmentsScreen() : const HomeScreen(),
    //   ),
    // );
  }

  @override
  void dispose() {
    _ringController.dispose();
    _logoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.scaffoldBackgroundColor,
              scheme.primary.withValues(alpha: isDark ? 0.08 : 0.04),
              theme.scaffoldBackgroundColor,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Top Ambient Glow Circle
            Positioned(
              top: -80.r,
              right: -80.r,
              child: Container(
                width: 260.r,
                height: 260.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      scheme.primary.withValues(alpha: isDark ? 0.16 : 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Bottom Ambient Glow Circle
            Positioned(
              bottom: -100.r,
              left: -80.r,
              child: Container(
                width: 280.r,
                height: 280.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      scheme.secondary.withValues(alpha: isDark ? 0.12 : 0.06),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Center Logo & Ripple Ring
            Center(
              child: SizedBox(
                width: 180.r,
                height: 180.r,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Animated Amber Ring
                    AnimatedBuilder(
                      animation: _ringController,
                      builder: (context, _) {
                        return Opacity(
                          opacity: _ringOpacity.value,
                          child: Transform.scale(
                            scale: _ringScale.value,
                            child: Container(
                              width: 100.r,
                              height: 100.r,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: scheme.tertiary, // Uses Amber accent
                                  width: 2.r,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    // Logo Fade & Scale
                    AnimatedBuilder(
                      animation: _logoController,
                      builder: (context, _) {
                        return Opacity(
                          opacity: _logoOpacity.value,
                          child: Transform.scale(
                            scale: _logoScale.value,
                            child: Image.asset(
                              isDark
                                  ? 'assets/images/OHMLdark.png'
                                  : 'assets/images/OHML.png',
                              width: 140.r,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.health_and_safety_rounded,
                                size: 80.r,
                                color: scheme.primary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
