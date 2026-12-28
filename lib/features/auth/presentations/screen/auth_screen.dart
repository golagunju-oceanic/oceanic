import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:oceanic/core/utils/utils.dart';
import 'package:oceanic/features/auth/data/models/login_request.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/forgot_password.dart';
import 'package:oceanic/features/doctor/presentation/screens/doctor_appointments_screen.dart';
import 'package:oceanic/presentation/widgets/background_image.dart';
import 'package:oceanic/presentation/widgets/bottom_nav_bar.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final memberIdController = TextEditingController();
  final passwordController = TextEditingController();

  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  bool _biometricsSupported = false;
  bool _useFaceIdIcon = false;

  @override
  void initState() {
    super.initState();

    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _showLegalSheet(
        title: 'Terms of Service',
        body:
            'Welcome to Oceanic Health Management Ltd. By accessing and using this mobile application, you agree to abide by your policy terms, telehealth consultation guidelines, and responsible use of medical services provided through our network of healthcare professionals.',
      );

    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _showLegalSheet(
        title: 'Privacy Policy',
        body:
            'Oceanic Health Management Ltd is committed to protecting your personal and medical information in accordance with the Nigeria Data Protection Act (NDPA). Your health records, consultation chats, and audio/video sessions are encrypted and only shared with authorized healthcare providers for your treatment and policy administration.',
      );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBiometricSupport();
    });
  }

  Future<void> _checkBiometricSupport() async {
    final notifier = ref.read(authProvider.notifier);
    final supported = await notifier.canUseBiometrics();
    final faceId = await notifier.isFaceIdPreferred();

    if (mounted) {
      setState(() {
        _biometricsSupported = supported;
        _useFaceIdIcon = faceId;
      });
    }
  }

  @override
  void dispose() {
    memberIdController.dispose();
    passwordController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _showLegalSheet({required String title, required String body}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(22.w, 16.h, 22.w, 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                body,
                style: TextStyle(
                  fontSize: 13.sp,
                  height: 1.5,
                  color: Colors.red.withValues(alpha: 0.75),
                ),
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 44.h,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    // scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToDashboard() {
    final state = ref.read(authProvider);
    final isDoctor =
        (state.user?.isDoctor ?? false) ||
        (state.user?.role.toUpperCase() == 'DOCTOR');

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => isDoctor
            ? const DoctorAppointmentsScreen()
            : const CustomBottomNavBar(),
      ),
    );
  }

  Future<void> loginUser() async {
    FocusScope.of(context).unfocus();

    final memberId = memberIdController.text.trim();
    final password = passwordController.text.trim();

    if (memberId.isEmpty) {
      showSnackBar(context, 'Please enter your Member ID');
      return;
    }

    if (password.isEmpty) {
      showSnackBar(context, 'Please enter your password');
      return;
    }

    final viewModel = ref.read(authProvider.notifier);

    await viewModel.login(
      LoginRequest(identifier: memberId, password: password),
    );

    final state = ref.read(authProvider);

    if (!mounted) return;

    if (state.error != null) {
      showSnackBar(context, state.error!);
      return;
    }

    _navigateToDashboard();
  }

  Future<void> loginWithBiometrics() async {
    FocusScope.of(context).unfocus();

    final viewModel = ref.read(authProvider.notifier);
    final success = await viewModel.loginWithBiometrics();

    if (!mounted) return;

    if (success) {
      _navigateToDashboard();
    } else {
      final error = ref.read(authProvider).error;
      if (error != null && error.isNotEmpty) {
        showSnackBar(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final state = ref.watch(authProvider);
    final viewModel = ref.read(authProvider.notifier);

    final outsideTitleColor = isDark
        ? const Color(0xFFF7F8FF)
        : const Color(0xFF0D1B3D);
    final outsideBodyColor = isDark
        ? const Color(0xFFD2D8E8)
        : const Color(0xFF16264A);
    final outsideSecondaryColor = isDark
        ? const Color(0xFFB9C2D8)
        : const Color(0xFF243557);
    final labelColor = isDark
        ? const Color(0xFFE6E9F2)
        : const Color(0xFF252A42);

    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          const Positioned.fill(child: BackgroundImage()),

          // Ambient Lighting Overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: !isDark
                      ? [
                          Colors.black.withValues(alpha: 0.10),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.28),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.12),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.25),
                        ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 22.w,
                          vertical: 12.h,
                        ),
                        child: Column(
                          children: [
                            SizedBox(height: 10.h),

                            // LOGO
                            Center(
                              child: Image.asset(
                                isDark
                                    ? 'assets/images/OHMLdark.png'
                                    : 'assets/images/OHML.png',
                                width: 200.w,
                                height: 85.h,
                                fit: BoxFit.contain,
                              ),
                            ),

                            SizedBox(height: 14.h),

                            // WELCOME HEADINGS
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Welcome',
                                style: TextStyle(
                                  fontSize: 26.sp,
                                  height: 1.1,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: outsideTitleColor,
                                ),
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Sign in to continue to your Oceanic account.',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  height: 1.35,
                                  fontWeight: FontWeight.w500,
                                  color: outsideBodyColor,
                                ),
                              ),
                            ),

                            SizedBox(height: 16.h),

                            // LOGIN CARD
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: 18.w,
                                vertical: 18.h,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? scheme.surface.withValues(alpha: 0.92)
                                    : Colors.white.withValues(alpha: 0.90),
                                borderRadius: BorderRadius.circular(22.r),
                                border: Border.all(
                                  color: scheme.onSurface.withValues(
                                    alpha: isDark ? 0.08 : 0.05,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: isDark ? 0.20 : 0.06,
                                    ),
                                    blurRadius: 18.r,
                                    offset: Offset(0, 6.h),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sign in',
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'Enter your account details below.',
                                    style: TextStyle(
                                      fontSize: 11.5.sp,
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  ),

                                  SizedBox(height: 16.h),

                                  // MEMBER ID
                                  Text(
                                    'Member ID / Doctor ID',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      color: labelColor,
                                    ),
                                  ),
                                  SizedBox(height: 6.h),
                                  CustomTextField(
                                    hint: 'Enter your ID',
                                    prefixIcon: Icons.badge_outlined,
                                    controller: memberIdController,
                                    textInputAction: TextInputAction.next,
                                  ),

                                  SizedBox(height: 12.h),

                                  // PASSWORD
                                  Text(
                                    'Password',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w600,
                                      color: labelColor,
                                    ),
                                  ),
                                  SizedBox(height: 6.h),
                                  CustomTextField(
                                    controller: passwordController,
                                    hint: 'Enter your password',
                                    prefixIcon: Icons.lock_outline_rounded,
                                    obscureText: state.obscureLoginPassword,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) {
                                      if (!state.isLoading) loginUser();
                                    },
                                    suffixIcon: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: Icon(
                                        state.obscureLoginPassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 19.r,
                                        color: scheme.onSurface.withValues(
                                          alpha: 0.50,
                                        ),
                                      ),
                                      onPressed: viewModel.toggleLoginPassword,
                                    ),
                                  ),

                                  SizedBox(height: 4.h),

                                  // FORGOT PASSWORD
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 4.h,
                                          horizontal: 2.w,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const ForgotPasswordScreen(),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        'Forgot password?',
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ),
                                  ),

                                  SizedBox(height: 14.h),

                                  // LOGIN + BIOMETRIC BUTTON ROW
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 46.h,
                                          child: ElevatedButton(
                                            onPressed: state.isLoading
                                                ? null
                                                : loginUser,
                                            style: ElevatedButton.styleFrom(
                                              elevation: 0,
                                              backgroundColor:Colors.red,
                                              //  scheme.primary,
                                              foregroundColor: scheme.onPrimary,
                                              disabledBackgroundColor: scheme
                                                  .primary
                                                  .withValues(alpha: 0.50),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14.r),
                                              ),
                                            ),
                                            child: state.isLoading
                                                ? SizedBox(
                                                    width: 20.r,
                                                    height: 20.r,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2.r,
                                                          color:
                                                              scheme.onPrimary,
                                                        ),
                                                  )
                                                : Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Text(
                                                        'Login',
                                                        style: TextStyle(
                                                          fontSize: 14.sp,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                      SizedBox(width: 7.w),
                                                      Icon(
                                                        Icons
                                                            .arrow_forward_rounded,
                                                        size: 18.r,
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                      ),
                                      if (_biometricsSupported) ...[
                                        SizedBox(width: 10.w),
                                        Tooltip(
                                          message: _useFaceIdIcon
                                              ? 'Sign in with Face ID'
                                              : 'Sign in with Fingerprint',
                                          child: SizedBox(
                                            width: 48.w,
                                            height: 46.h,
                                            child: OutlinedButton(
                                              onPressed: state.isLoading
                                                  ? null
                                                  : loginWithBiometrics,
                                              style: OutlinedButton.styleFrom(
                                                padding: EdgeInsets.zero,
                                                side: BorderSide(
                                                  color: scheme.primary
                                                      .withValues(alpha: 0.55),
                                                  width: 1.4,
                                                ),
                                                backgroundColor: scheme.primary
                                                    .withValues(alpha: 0.08),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        14.r,
                                                      ),
                                                ),
                                              ),
                                              child: Icon(
                                                _useFaceIdIcon
                                                    ? Icons.face_rounded
                                                    : Icons.fingerprint_rounded,
                                                size: 26.r,
                                                color: scheme.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),

                                  SizedBox(height: 12.h),

                                  // TERMS & PRIVACY POLICY NOTICE
                                  Center(
                                    child: Text.rich(
                                      TextSpan(
                                        text:
                                            'By signing in, you agree to our ',
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          height: 1.4,
                                          color: scheme.onSurface.withValues(
                                            alpha: 0.60,
                                          ),
                                        ),
                                        children: [
                                          TextSpan(
                                            text: 'Terms of Service',
                                            recognizer: _termsRecognizer,
                                            style: TextStyle(
                                              color: scheme.primary,
                                              fontWeight: FontWeight.w600,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor: scheme.primary,
                                            ),
                                          ),
                                          const TextSpan(text: ' and '),
                                          TextSpan(
                                            text: 'Privacy Policy',
                                            recognizer: _privacyRecognizer,
                                            style: TextStyle(
                                              color: scheme.primary,
                                              fontWeight: FontWeight.w600,
                                              decoration:
                                                  TextDecoration.underline,
                                              decorationColor: scheme.primary,
                                            ),
                                          ),
                                          const TextSpan(text: '.'),
                                        ],
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const Spacer(),
                            SizedBox(height: 12.h),

                            // SECURITY BADGE
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 26.r,
                                  height: 26.r,
                                  decoration: BoxDecoration(
                                    color: scheme.secondary.withValues(
                                      alpha: 0.15,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.shield_outlined,
                                    size: 15.r,
                                    color: scheme.secondary,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Flexible(
                                  child: Text(
                                    'Your information is securely protected',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: outsideSecondaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: 8.h),

                            // ATCA FOOTER LOGO
                            Image.asset(
                              'assets/images/atca.png',
                              width: 150.w,
                              height: 60.h,
                              fit: BoxFit.contain,
                            ),

                            SizedBox(height: 4.h),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
