import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'telemedicine_config.dart';

/// Runs in its own isolate when Decline is tapped while the app is closed.
/// An accepted call opens the app, which then finds it with
/// [CallRinger.acceptedCall].
@pragma('vm:entry-point')
Future<void> callRingerBackgroundHandler(CallEvent event) =>
    CallRinger.handleEvent(event);

/// The phone's full-screen ringing, for when the app is closed or hidden.
///
/// This also runs in Firebase's background isolate, where there are no
/// screens, providers or socket. Keep it free of all three.
class CallRinger {
  CallRinger._();

  static const _incoming = 'incoming_call';
  static const _stopped = 'call_stopped';

  /// Rings that were cancelled before they arrived. Pushes can swap order.
  static final Set<String> _stoppedRings = {};

  static bool _isListening = false;
  static void Function(Map<String, String> call)? _onAccept;

  static bool isCallPush(Map<String, dynamic> data) =>
      data['type'] == _incoming || data['type'] == _stopped;

  /// Redialling keeps the same callId, so expiresAt tells the rings apart.
  static String ringKey(Map<String, dynamic> call) =>
      '${call['callId']}|${call['expiresAt']}';

  // ===========================================================================
  // RINGING
  // ===========================================================================

  /// Must return quickly: Android delivers the next push, such as "caller hung
  /// up", only after this one has finished.
  static Future<void> handlePush(Map<String, dynamic> data) async {
    final callId = data['callId']?.toString();
    if (callId == null || callId.isEmpty) return;

    if (data['type'] == _stopped) {
      _stoppedRings.add(ringKey(data));
      await stop(callId);
      return;
    }

    if (_stoppedRings.contains(ringKey(data))) return;
    // Nobody is logged in on this phone any more.
    if (await _loginToken() == null) return;

    listen();
    await FlutterCallkitIncoming.showCallkitIncoming(
      CallKitParams(
        id: callId,
        nameCaller: data['callerName']?.toString() ?? 'Oceanic Health',
        appName: 'Oceanic Health',
        handle: data['callType'] == 'VIDEO'
            ? 'Video consultation'
            : 'Audio consultation',
        type: data['callType'] == 'VIDEO' ? 1 : 0,
        // The server gives up after 45 seconds too.
        duration: 45000,
        // The server sends its own "Missed call".
        missedCallNotification: const NotificationParams(
          showNotification: false,
          isShowCallback: false,
        ),
        extra: <String, dynamic>{
          for (final entry in data.entries) entry.key: entry.value.toString(),
        },
        android: const AndroidParams(
          isCustomNotification: true,
          isShowLogo: false,
          ringtonePath: 'system_ringtone_default',
          backgroundColor: '#263238',
          actionColor: '#4CAF50',
          incomingCallNotificationChannelName: 'Incoming calls',
          isShowFullLockedScreen: true,
          textAccept: 'Accept',
          textDecline: 'Decline',
        ),
      ),
    );
  }

  /// Stops ringing on this phone.
  ///
  /// The plugin reports this as a decline. So call it only after the server
  /// knows how the ring ended; its answer to that decline is then ignored.
  static Future<void> stop(String callId) async {
    try {
      await FlutterCallkitIncoming.endCall(callId);
    } catch (error) {
      debugPrint('⚠️ Could not stop ringing: $error');
    }
  }

  static Future<void> stopAll() async {
    try {
      await FlutterCallkitIncoming.endAllCalls();
    } catch (error) {
      debugPrint('⚠️ Could not stop ringing: $error');
    }
  }

  // ===========================================================================
  // ACCEPT AND DECLINE
  // ===========================================================================

  static void listen({void Function(Map<String, String> call)? onAccept}) {
    if (onAccept != null) {
      _onAccept = onAccept;
      // Lets Decline reach the server even when the app is closed.
      FlutterCallkitIncoming.onBackgroundMessage(
        callRingerBackgroundHandler,
      ).catchError((Object error) {
        debugPrint('⚠️ Background decline is not available: $error');
      });
    }

    if (_isListening) return;
    _isListening = true;

    FlutterCallkitIncoming.onEvent.listen(
      handleEvent,
      onError: (Object error) => debugPrint('⚠️ Ringing event: $error'),
    );
  }

  static Future<void> handleEvent(CallEvent? event) async {
    if (event is CallEventActionCallAccept) {
      final call = _callFrom(event.callKitParams);
      if (call != null) _onAccept?.call(call);
    } else if (event is CallEventActionCallDecline) {
      final call = _callFrom(event.callKitParams);
      if (call != null) await _sendDecline(call);
    }
  }

  /// The call that was accepted while the app was closed, if any.
  static Future<Map<String, String>?> acceptedCall() async {
    try {
      for (final params in await FlutterCallkitIncoming.activeCalls()) {
        if (!params.isAccepted) continue;

        final call = _callFrom(params);
        final expiresAt = DateTime.tryParse(call?['expiresAt'] ?? '');
        if (call == null || expiresAt == null) continue;

        // Left over from an old call. Generous, as phone clocks can be wrong.
        final age = DateTime.now().difference(expiresAt);
        if (age > const Duration(minutes: 10)) continue;
        return call;
      }
    } catch (error) {
      debugPrint('⚠️ Could not read accepted calls: $error');
    }
    return null;
  }

  static Map<String, String>? _callFrom(CallKitParams params) {
    final extra = params.extra;
    if (extra == null || extra['callId'] == null) return null;
    return {
      for (final entry in extra.entries) entry.key: entry.value.toString(),
    };
  }

  /// Over HTTP, because a closed app has no socket.
  static Future<void> _sendDecline(Map<String, String> call) async {
    try {
      final token = await _loginToken();
      if (token == null) return;

      await http
          .post(
            Uri.parse(
              '$telemedicineServerUrl/api/telemedicine/calls/'
              '${call['callId']}/decline',
            ),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'expiresAt': call['expiresAt']}),
          )
          .timeout(const Duration(seconds: 10));
    } catch (error) {
      // The caller then simply hears it ring out.
      debugPrint('⚠️ Decline was not sent: $error');
    }
  }

  static Future<String?> _loginToken() async {
    final token = await const FlutterSecureStorage().read(key: 'token');
    return token == null || token.isEmpty ? null : token;
  }
}
