import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/login_request.dart';
import '../../data/models/user_models.dart';
import '../provider/auth_provider.dart';
import '../state/auth_state.dart';
import 'package:oceanic/core/session_cleanup.dart';
import 'package:local_auth/local_auth.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_ringer.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_config.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_booking_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/telemedicine_push.dart';
import 'package:oceanic/main.dart' show navigatorKey;

class AuthViewModel extends Notifier<AuthState> {
  final LocalAuthentication _localAuth = LocalAuthentication();

  @override
  AuthState build() {
    return const AuthState();
  }

  void toggleLoginPassword() {
    state = state.copyWith(obscureLoginPassword: !state.obscureLoginPassword);
  }

  void setVerificationMethod(String method) {
    state = state.copyWith(verificationMethod: method);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  /// Connects chat and calls as the person who is logged in now.
  /// If someone else was connected on this phone, they are disconnected first.
  void _connectTelemedicine() {
    final user = state.user;
    final token = state.token;
    if (user == null || token == null || token.isEmpty) return;
    // The server refuses calls and chat until they choose their own password.
    if (user.mustChangePassword) return;

    CallNotificationService.initSocket(
      baseUrl: telemedicineServerUrl,
      token: token,
      role: user.role.toUpperCase() == 'DOCTOR' ? 'doctor' : 'member',
      navigatorKey: navigatorKey,
    );

    // Registers this phone for push, for enrollees and doctors. The server
    // takes the person from the login token; the id here only tells the
    // service when a different person has logged in.
    unawaited(
      ref.read(notificationDeviceServiceProvider).start(memberId: '${user.id}'),
    );
  }

  /// Stops this phone from receiving the last person's calls and messages.
  /// Must run while the login token is still saved.
  Future<void> _stopPush() async {
    try {
      await ref
          .read(notificationDeviceServiceProvider)
          .stop()
          .timeout(const Duration(seconds: 5));
    } catch (error) {
      debugPrint('Push was not switched off on the server: $error');
      // Offline: throw the phone's address away, so old pushes cannot arrive.
      try {
        await FirebaseMessaging.instance.deleteToken().timeout(
          const Duration(seconds: 5),
        );
      } catch (_) {}
    }
  }

  /// App Startup: Check if token exists in FlutterSecureStorage and fetch user profile
  Future<void> initialize() async {
    try {
      final storage = ref.read(secureStorageProvider);
      final token = await storage.read(key: 'token');

      if (token == null || token.isEmpty) {
        state = state.copyWith(isAuthenticated: false, isLoading: false);
        return;
      }

      state = state.copyWith(isLoading: true, token: token);
      final meUseCase = ref.read(meUseCaseProvider);
      final user = await meUseCase();

      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: user,
      );
      _connectTelemedicine();
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        user: null,
        token: null,
      );
    }
  }

  /// Log In User & Save Token to Storage
  Future<void> login(LoginRequest request) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final loginUseCase = ref.read(loginUseCaseProvider);
      final response = await loginUseCase(request);

      // Someone else may have used this phone before.
      await clearSavedData();
      clearScreens();

      // Save token to secure storage so dioProvider reads it on all subsequent requests
      final storage = ref.read(secureStorageProvider);
      await storage.write(key: 'token', value: response.token);
      if (await isBiometricLoginOn()) {
        await storage.write(key: 'bio_identifier', value: request.identifier);
        await storage.write(key: 'bio_password', value: request.password);
      }

      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: response.user,
        token: response.token,
      );
      _connectTelemedicine();
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  String _resolveViaChannel(String? method) {
    final normalized = method?.toLowerCase().trim();
    if (normalized == 'sms' || normalized == 'phone') return 'sms';
    if (normalized == 'email') return 'email';
    return 'both';
  }

  /// Step 1: Request Password Reset OTP
  Future<bool> requestPasswordResetOtp(String identifier, {String? via}) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final forgotPasswordUseCase = ref.read(forgotPasswordUseCaseProvider);
      final channel = via ?? _resolveViaChannel(state.verificationMethod);
      final result = await forgotPasswordUseCase(identifier, via: channel);

      state = state.copyWith(
        isLoading: false,
        clearOtpData: true,
        maskedEmail: result.maskedEmail,
        maskedPhone: result.maskedPhone,
      );
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  /// Step 2: Verify 6-digit OTP
  Future<bool> verifyOtp({
    required String identifier,
    required String otp,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final verifyOtpUseCase = ref.read(verifyOtpUseCaseProvider);
      final resetToken = await verifyOtpUseCase(
        identifier: identifier,
        otp: otp,
      );

      state = state.copyWith(isLoading: false, resetToken: resetToken);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  /// Step 3: Complete Password Reset
  Future<bool> resetPassword({
    required String newPassword,
    String? resetToken,
    String? identifier,
    String? otp,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final resetPasswordUseCase = ref.read(resetPasswordUseCaseProvider);
      await resetPasswordUseCase(
        newPassword: newPassword,
        resetToken: resetToken ?? state.resetToken,
        identifier: identifier,
        otp: otp,
      );

      state = state.copyWith(isLoading: false, clearOtpData: true);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  /// Log Out
  Future<void> logout() async {
    CallNotificationService.disconnect();
    TelemedicinePush.instance.signedOut();
    if (defaultTargetPlatform == TargetPlatform.android) {
      await CallRinger.stopAll();
    }
    await _stopPush();

    final storage = ref.read(secureStorageProvider);
    await storage.delete(key: 'token');

    state = const AuthState();
    await clearSavedData();

    // Clears the last person's messages and appointments from memory.
    ref.invalidate(telemedicineViewModelProvider);
    ref.invalidate(telemedicineBookingViewModelProvider);
  }

  /// After changing the password: the old login has stopped working, so carry
  /// on with the new one instead of making them sign in again.
  Future<void> useNewLogin(String token) async {
    await ref.read(secureStorageProvider).write(key: 'token', value: token);

    final user = state.user;
    state = state.copyWith(
      token: token,
      user: user != null && user.mustChangePassword
          ? UserModel.fromJson({...user.toJson(), 'mustChangePassword': false})
          : user,
    );

    // The server forgot every phone, so register this one again.
    try {
      await ref
          .read(notificationDeviceServiceProvider)
          .stop()
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // It is already gone from the server.
    }
    _connectTelemedicine();
  }

  // On unless the person has turned it off in Settings.
  Future<bool> isBiometricLoginOn() async =>
      await ref.read(secureStorageProvider).read(key: 'bio_off') != 'true';

  /// Turning it off erases the saved sign-in details from this phone.
  Future<void> setBiometricLogin(bool isOn) async {
    final storage = ref.read(secureStorageProvider);
    if (isOn) {
      await storage.delete(key: 'bio_off');
      return;
    }
    await storage.write(key: 'bio_off', value: 'true');
    await storage.delete(key: 'bio_identifier');
    await storage.delete(key: 'bio_password');
  }

  /// Keeps fingerprint sign-in working after the password is changed.
  Future<void> updateBiometricPassword(String password) async {
    final storage = ref.read(secureStorageProvider);
    if (await storage.read(key: 'bio_password') != null) {
      await storage.write(key: 'bio_password', value: password);
    }
  }

  Future<bool> canUseBiometrics() async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return isSupported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isFaceIdPreferred() async {
    try {
      final biometrics = await _localAuth.getAvailableBiometrics();
      return biometrics.contains(BiometricType.face) &&
          !biometrics.contains(BiometricType.fingerprint);
    } catch (_) {
      return false;
    }
  }

  Future<bool> loginWithBiometrics() async {
    state = state.copyWith(error: null);

    try {
      final storage = ref.read(secureStorageProvider);
      final savedId = await storage.read(key: 'bio_identifier');
      final savedPassword = await storage.read(key: 'bio_password');

      if (savedId == null ||
          savedId.isEmpty ||
          savedPassword == null ||
          savedPassword.isEmpty) {
        state = state.copyWith(
          error:
              'Sign in with your password first. Biometric sign-in must also be on in Settings.',
        );
        return false;
      }

      final canCheck = await canUseBiometrics();
      if (!canCheck) {
        state = state.copyWith(
          error: 'Biometric authentication is not set up on this device.',
        );
        return false;
      }

      // Trigger OS Fingerprint / Face ID prompt (local_auth 3.0+ API)
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Sign in to your Oceanic Health account',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (!didAuthenticate) {
        return false;
      }

      // Credentials verified -> Log in via standard API
      await login(LoginRequest(identifier: savedId, password: savedPassword));

      return state.isAuthenticated && state.error == null;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.userCanceled ||
          e.code == LocalAuthExceptionCode.systemCanceled) {
        return false; // User dismissed prompt, no error snackbar needed
      }
      state = state.copyWith(
        error: 'Biometric authentication failed: ${e.code.name}',
      );
      return false;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}
