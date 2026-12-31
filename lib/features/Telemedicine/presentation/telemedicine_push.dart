import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/services/notification_service.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/main.dart' show navigatorKey;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasource/call_notification_service.dart';
import '../data/datasource/call_ringer.dart';
import 'provider/telemedicine_booking_provider.dart';
import 'provider/telemedicine_provider.dart';
import 'screens/chat_screen.dart';
import 'screens/connected_call_screen.dart';
import 'screens/telemedicine_screen.dart';
import 'widgets/consultation_files.dart';
import 'widgets/e_prescription_view.dart';
import 'package:oceanic/features/authorization/presentation/view/authorization_screen.dart';


/// Connects push notifications to the app's screens.
///
/// After a cold start there is no user and no home screen yet, so an accepted
/// call or a tap waits here until [homeReady].
class TelemedicinePush with WidgetsBindingObserver {
  TelemedicinePush._();

  static final TelemedicinePush instance = TelemedicinePush._();

  bool _started = false;
  bool _isHomeReady = false;
  String? _lastAccepted;
  Map<String, String>? _waitingCall;
  Map<String, dynamic>? _waitingTap;

  /// Call once, before NotificationService.initialize().
  Future<void> start() async {
    if (_started) return;
    _started = true;

    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.onTap = _tapped;
    NotificationService.instance.onData = _dataWhileOpen;

    if (!_isAndroid) return;
    CallRinger.listen(onAccept: _accepted);
    await _checkAccepted();
  }

  /// Call when the home screen is showing, for doctors and enrollees.
  void homeReady() {
    _isHomeReady = true;

    final call = _waitingCall;
    final tap = _waitingTap;
    _waitingCall = null;
    _waitingTap = null;

    if (call != null) {
      _openCall(call);
    } else if (tap != null) {
      _openTap(tap);
    } else {
      unawaited(_askForFullScreenCalls());
    }
  }

  void signedOut() {
    _isHomeReady = false;
    _waitingCall = null;
    _waitingTap = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      CallNotificationService.setInBackground(false);
      if (_isAndroid) unawaited(_checkAccepted());
    } else if (state == AppLifecycleState.paused) {
      CallNotificationService.setInBackground(true);
    }
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // ===========================================================================
  // CALLS
  // ===========================================================================

  Future<void> _dataWhileOpen(Map<String, dynamic> data) async {
    if (!_isAndroid || !CallRinger.isCallPush(data)) return;
    // With the app open, the socket already shows the in-app call screen.
    if (data['type'] == 'incoming_call' &&
        CallNotificationService.isConnected) {
      return;
    }
    await CallRinger.handlePush(data);
  }

  Future<void> _checkAccepted() async {
    final call = await CallRinger.acceptedCall();
    if (call != null) _accepted(call);
  }

  void _accepted(Map<String, String> call) {
    // The same tap can be reported twice after a cold start.
    final key = CallRinger.ringKey(call);
    if (key == _lastAccepted) return;
    _lastAccepted = key;

    if (_isHomeReady) {
      _openCall(call);
    } else {
      _waitingCall = call;
    }
  }

  void _openCall(Map<String, String> call) {
    final context = navigatorKey.currentContext;
    final navigator = navigatorKey.currentState;
    final callId = call['callId'];
    final appointmentId = call['appointmentId'];
    if (context == null ||
        navigator == null ||
        callId == null ||
        appointmentId == null) {
      return;
    }

    final container = ProviderScope.containerOf(context, listen: false);
    final user = container.read(authProvider).user;
    if (user == null) return;

    final vm = container.read(telemedicineViewModelProvider);
    if (vm.isInCall && vm.currentAppointmentId == appointmentId) return;

    vm.answerIncomingCall(callId, appointmentId);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ConnectedCallScreen(
          viewModel: vm,
          isVideo: call['callType'] == 'VIDEO',
          isDoctor: user.role.toUpperCase() == 'DOCTOR',
        ),
      ),
    );
  }

  // ===========================================================================
  // TAPPING A NOTIFICATION
  // ===========================================================================

  void _tapped(Map<String, dynamic> data) {
    if (_isHomeReady) {
      _openTap(data);
    } else {
      _waitingTap = data;
    }
  }

  Future<void> _openTap(Map<String, dynamic> data) async {
    final context = navigatorKey.currentContext;
    final navigator = navigatorKey.currentState;
    if (context == null || navigator == null) return;

    final container = ProviderScope.containerOf(context, listen: false);
    final user = container.read(authProvider).user;
    // Never leave a running call because of a notification.
    if (user == null || container.read(telemedicineViewModelProvider).isInCall) {
      return;
    }

    final isDoctor = user.role.toUpperCase() == 'DOCTOR';
    final appointmentId = data['appointmentId']?.toString();

    switch (data['type']) {
      case 'prescription_added' || 'prescription_cancelled'
          when appointmentId != null:
        await showEPrescriptions(context, appointmentId, isDoctor: isDoctor);

      case 'file_added' when appointmentId != null:
        await showConsultationFiles(context, appointmentId, isDoctor: isDoctor);

      case 'chat_message' when !isDoctor:
        final booking = container.read(telemedicineBookingViewModelProvider);
        await booking.fetchAppointments(isDoctor: false);
        final chats = booking.appointments.where(
          (a) => a.doctorId == data['doctorId'],
        );
        await navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => chats.isEmpty
                ? const TelemedicineHubScreen()
                : ChatScreen(appointment: chats.first, isDoctor: false),
          ),
        );

        case 'authorization_update' when !isDoctor:
  await navigator.push(
    MaterialPageRoute<void>(builder: (_) => const AuthorizationScreen()),
  );

      case 'chat_message' ||
          'missed_call' ||
          'appointment_booked' ||
          'appointment_approved' ||
          'appointment_cancelled' ||
          'appointment_reminder':
        if (isDoctor) {
          // The doctor's home screen is the list of appointments.
          navigator.popUntil((route) => route.isFirst);
        } else {
          await navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => const TelemedicineHubScreen(),
            ),
          );
        }
    }
  }

  // ===========================================================================
  // PERMISSION
  // ===========================================================================

  /// Newer Android versions may not let the app ring full screen until the
  /// person allows it. Asked once; without it, a call is a normal banner.
  Future<void> _askForFullScreenCalls() async {
    if (!_isAndroid) return;
    const askedKey = 'asked_full_screen_calls';

    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(askedKey) ?? false) return;

      final dynamic allowed =
          await FlutterCallkitIncoming.canUseFullScreenIntent();
      final context = navigatorKey.currentContext;
      if (allowed != false || context == null || !context.mounted) return;

      await prefs.setBool(askedKey, true);
      if (!context.mounted) return;

      final agreed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Show incoming calls full screen?'),
          content: const Text(
            'This lets a consultation call ring on your screen, even when '
            'your phone is locked. Turn on the switch on the next page.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (agreed == true) {
        await FlutterCallkitIncoming.requestFullIntentPermission();
      }
    } catch (error) {
      debugPrint('⚠️ Full-screen call permission: $error');
    }
  }
}
