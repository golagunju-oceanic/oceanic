import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/presentation/widgets/background_image.dart';
import 'reset_password_screen.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  final String identifier;

  final bool isFirstTime;

  const OtpVerificationScreen({
    super.key,
    required this.identifier,
    this.isFirstTime = false,
  });

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  int _secondsRemaining = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  Future<void> _handleVerify() async {
    final code = _otpCode;
    if (code.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter all 6 digits of the verification code'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final success = await ref
        .read(authProvider.notifier)
        .verifyOtp(identifier: widget.identifier, otp: code);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResetPasswordScreen(
            identifier: widget.identifier,
            isFirstTime: widget.isFirstTime,
          ),
        ),
      );
    } else {
      final error =
          ref.read(authProvider).error ?? 'Invalid or expired OTP code';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0) return;

    final success = await ref
        .read(authProvider.notifier)
        .requestPasswordResetOtp(widget.identifier);

    if (!mounted) return;

    if (success) {
      _startCountdown();
      final updatedState = ref.read(authProvider);
      final dest = updatedState.verificationMethod == 'sms'
          ? (updatedState.maskedPhone ?? updatedState.maskedEmail)
          : (updatedState.maskedEmail ?? updatedState.maskedPhone);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            dest != null
                ? 'A fresh verification code has been sent to $dest.'
                : 'A fresh verification code has been sent.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      final error = ref.read(authProvider).error ?? 'Failed to resend code';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(authProvider);

    final isSms = state.verificationMethod == 'sms';
    final destination = isSms
        ? (state.maskedPhone ?? state.maskedEmail)
        : (state.maskedEmail ?? state.maskedPhone);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: scheme.onSurface,
            size: 20.r,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: BackgroundImage()),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: !isDark
                      ? [
                          Colors.black.withValues(alpha: 0.08),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.25),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.10),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.35),
                        ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 12.h),
                child: Container(
                  padding: EdgeInsets.all(22.r),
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 28.r,
                        backgroundColor: scheme.primary.withValues(alpha: 0.12),
                        child: Icon(
                          isSms
                              ? Icons.sms_outlined
                              : Icons.mark_email_read_outlined,
                          size: 28.r,
                          color: scheme.primary,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Enter Verification Code',
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        destination != null
                            ? 'Enter the 6-digit code sent to $destination'
                            : 'If ${widget.identifier} is registered, a 6-digit code is on its way.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.6),
                          fontSize: 12.sp,
                          height: 1.35,
                        ),
                      ),
                      SizedBox(height: 24.h),

                      // 6-Digit Pin Input Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (i) {
                          return SizedBox(
                            width: 42.w,
                            height: 52.h,
                            child: TextField(
                              controller: _controllers[i],
                              focusNode: _focusNodes[i],
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              maxLength: 1,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color: scheme.onSurface,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                counterText: '',
                                filled: true,
                                fillColor: isDark
                                    ? scheme.onSurface.withValues(alpha: 0.06)
                                    : scheme.onSurface.withValues(alpha: 0.035),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                  borderSide: BorderSide(
                                    color: scheme.onSurface.withValues(
                                      alpha: isDark ? 0.15 : 0.08,
                                    ),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                  borderSide: BorderSide(
                                    color: scheme.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              onChanged: (val) {
                                if (val.isNotEmpty && i < 5) {
                                  _focusNodes[i + 1].requestFocus();
                                } else if (val.isEmpty && i > 0) {
                                  _focusNodes[i - 1].requestFocus();
                                }
                                if (_otpCode.length == 6 &&
                                    !ref.read(authProvider).isLoading) {
                                  FocusScope.of(context).unfocus();
                                  _handleVerify();
                                }
                              },
                            ),
                          );
                        }),
                      ),

                      SizedBox(height: 24.h),

                      // Verify Button
                      SizedBox(
                        width: double.infinity,
                        height: 48.h,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          onPressed: state.isLoading ? null : _handleVerify,
                          child: state.isLoading
                              ? SizedBox(
                                  width: 20.r,
                                  height: 20.r,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.r,
                                    color: scheme.onPrimary,
                                  ),
                                )
                              : Text(
                                  'VERIFY CODE',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                        ),
                      ),

                      SizedBox(height: 16.h),

                      // Countdown / Resend
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Didn't receive code? ",
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: scheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                          TextButton(
                            onPressed: _secondsRemaining == 0
                                ? _handleResend
                                : null,
                            child: Text(
                              _secondsRemaining == 0
                                  ? 'Resend Code'
                                  : 'Resend in ${_secondsRemaining}s',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                                color: _secondsRemaining == 0
                                    ? scheme.primary
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
