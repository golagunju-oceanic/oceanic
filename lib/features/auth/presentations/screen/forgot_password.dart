import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/otp_verification_screen.dart';
import 'package:oceanic/presentation/widgets/background_image.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    this.isFirstTime = false,
    this.initialId = '',
  });

  /// The same steps, worded for someone setting up their account.
  final bool isFirstTime;
  final String initialId;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final TextEditingController _idController;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(text: widget.initialId);
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  Future<void> _handleSendResetLink() async {
    FocusScope.of(context).unfocus();

    final input = _idController.text.trim();
    if (input.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isFirstTime
                ? 'Please enter your Member ID'
                : 'Please enter your Member ID, Doctor ID, Email, or Phone',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final success = await ref
        .read(authProvider.notifier)
        .requestPasswordResetOtp(input);

    if (!mounted) return;

    if (success) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            identifier: input,
            isFirstTime: widget.isFirstTime,
          ),
        ),
      );
    } else {
      final error =
          ref.read(authProvider).error ??
          'Failed to send verification code. Please try again.';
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
    final viewModel = ref.read(authProvider.notifier);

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 12.h,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 24.h,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isFirstTime
                                    ? 'Set up your account'
                                    : 'Forgot Password',
                                style: TextStyle(
                                  color: scheme.onSurface,
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                widget.isFirstTime
                                    ? 'Enter the Member ID on your card. We will send a code to the email or phone number we have for you.'
                                    : 'Enter your Member ID, Doctor ID, Email, or Phone to receive a verification code.',
                                style: TextStyle(
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                  fontSize: 12.5.sp,
                                  height: 1.35,
                                ),
                              ),
                              SizedBox(height: 24.h),
                              CustomTextField(
                                controller: _idController,
                                hint: widget.isFirstTime
                                    ? 'Member ID'
                                    : 'Member ID, Doctor ID, Email, or Phone',
                                prefixIcon: Icons.badge_outlined,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) {
                                  if (!state.isLoading) {
                                    _handleSendResetLink();
                                  }
                                },
                              ),
                              SizedBox(height: 20.h),
                              Text(
                                'Receive verification code via:',
                                style: TextStyle(
                                  color: scheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5.sp,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Row(
                                children: [
                                  _buildOptionChip(
                                    label: 'Email',
                                    icon: Icons.email_outlined,
                                    isSelected:
                                        state.verificationMethod == 'email',
                                    onTap: () => viewModel
                                        .setVerificationMethod('email'),
                                    scheme: scheme,
                                  ),
                                  SizedBox(width: 12.w),
                                  _buildOptionChip(
                                    label: 'SMS',
                                    icon: Icons.sms_outlined,
                                    isSelected:
                                        state.verificationMethod == 'sms',
                                    onTap: () =>
                                        viewModel.setVerificationMethod('sms'),
                                    scheme: scheme,
                                  ),
                                ],
                              ),
                              SizedBox(height: 26.h),
                              SizedBox(
                                width: double.infinity,
                                height: 48.h,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: scheme.primary,
                                    foregroundColor: scheme.onPrimary,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                  ),
                                  onPressed: state.isLoading
                                      ? null
                                      : _handleSendResetLink,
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
                                          widget.isFirstTime
                                              ? 'SEND CODE'
                                              : 'SEND RESET CODE',
                                          style: TextStyle(
                                            color: scheme.onPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget _buildOptionChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ColorScheme scheme,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: isSelected
                ? scheme.primary.withValues(alpha: 0.12)
                : scheme.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: isSelected ? scheme.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16.r,
                color: isSelected
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.6),
              ),
              SizedBox(width: 6.w),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? scheme.primary
                      : scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomTextField extends StatelessWidget {
  final String hint;
  final IconData prefixIcon;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextEditingController controller;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final List<String>? autofillHints;
  final TextInputType? keyboardType;

  const CustomTextField({
    super.key,
    required this.hint,
    required this.prefixIcon,
    required this.controller,
    this.obscureText = false,
    this.suffixIcon,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? scheme.onSurface.withValues(alpha: 0.06)
            : scheme.onSurface.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.12 : 0.07),
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        textInputAction: textInputAction,
        keyboardType: keyboardType,
        onSubmitted: onSubmitted,
        autofillHints: autofillHints,
        cursorColor: scheme.primary,
        style: TextStyle(
          fontSize: 13.sp,
          height: 1.2,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w400,
            color: scheme.onSurface.withValues(alpha: 0.40),
          ),
          prefixIcon: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Icon(prefixIcon, size: 21.r, color: scheme.primary),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: 48.w),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 14.w,
            vertical: 15.h,
          ),
        ),
      ),
    );
  }
}
