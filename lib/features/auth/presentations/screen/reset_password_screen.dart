import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:oceanic/features/auth/data/models/login_request.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/auth_screen.dart';
import 'package:oceanic/features/doctor/presentation/screens/doctor_appointments_screen.dart';
import 'package:oceanic/presentation/widgets/background_image.dart';
import 'package:oceanic/presentation/widgets/bottom_nav_bar.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String identifier;

  final bool isFirstTime;

  const ResetPasswordScreen({
    super.key,
    required this.identifier,
    this.isFirstTime = false,
  });

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    FocusScope.of(context).unfocus();

    final password = _passwordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();

    if (password.length < 8) {
      _showError('Password must be at least 8 characters long');
      return;
    }

    if (password != confirm) {
      _showError('Passwords do not match');
      return;
    }

    final success = await ref
        .read(authProvider.notifier)
        .resetPassword(newPassword: password);

    if (!mounted) return;

    if (success) {
      if (widget.isFirstTime) {
        await _signIn(password);
      } else {
        _showSuccessDialog();
      }
    } else {
      final error =
          ref.read(authProvider).error ??
          'Failed to reset password. Please try again.';
      _showError(error);
    }
  }

  /// They have just proved who they are, so don't make them type it all again.
  Future<void> _signIn(String password) async {
    await ref
        .read(authProvider.notifier)
        .login(LoginRequest(identifier: widget.identifier, password: password));
    if (!mounted) return;

    final state = ref.read(authProvider);
    if (state.error != null || !state.isAuthenticated) {
      // The password is saved. Let them sign in from the login screen.
      _showSuccessDialog();
      return;
    }

    final isDoctor =
        (state.user?.isDoctor ?? false) ||
        state.user?.role.toUpperCase() == 'DOCTOR';
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => isDoctor
            ? const DoctorAppointmentsScreen()
            : const CustomBottomNavBar(),
      ),
      (route) => false,
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32.r,
              backgroundColor: const Color(0xFF25D366),
              child: const Icon(Icons.check, color: Colors.white, size: 36),
            ),
            SizedBox(height: 16.h),
            Text(
              widget.isFirstTime
                  ? 'Your password is set'
                  : 'Password Reset Successful!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'Your password has been updated. You can now log in with your new credentials.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            SizedBox(height: 20.h),
            SizedBox(
              width: double.infinity,
              height: 46.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                    (route) => false,
                  );
                },
                child: const Text(
                  'Back to Login',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final state = ref.watch(authProvider);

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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.isFirstTime
                            ? 'Create your password'
                            : 'Set New Password',
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.3,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        'Use at least 8 characters. Your surname won\'t be accepted.',
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.6),
                          fontSize: 12.sp,
                          height: 1.35,
                        ),
                      ),
                      SizedBox(height: 20.h),

                      // New Password Field
                      _buildPasswordField(
                        controller: _passwordController,
                        hint: 'New Password',
                        obscure: _obscurePassword,
                        onToggle: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                      SizedBox(height: 14.h),

                      // Confirm Password Field
                      _buildPasswordField(
                        controller: _confirmPasswordController,
                        hint: 'Confirm New Password',
                        obscure: _obscureConfirm,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                        scheme: scheme,
                        isDark: isDark,
                      ),
                      SizedBox(height: 24.h),

                      // Submit Button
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
                          onPressed: state.isLoading ? null : _handleReset,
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
                                      ? 'SAVE AND SIGN IN'
                                      : 'RESET PASSWORD',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                        ),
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

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
    required ColorScheme scheme,
    required bool isDark,
  }) {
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
        obscureText: obscure,
        style: TextStyle(fontSize: 13.sp, color: scheme.onSurface),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 13.sp,
            color: scheme.onSurface.withValues(alpha: 0.40),
          ),
          prefixIcon: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Icon(
              Icons.lock_outline_rounded,
              size: 20.r,
              color: scheme.primary,
            ),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: 48.w),
          suffixIcon: IconButton(
            icon: Icon(
              obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 19.r,
              color: scheme.onSurface.withValues(alpha: 0.50),
            ),
            onPressed: onToggle,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 14.w,
            vertical: 15.h,
          ),
        ),
      ),
    );
  }
}
