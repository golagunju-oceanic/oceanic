import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../../presentation/provider/telemedicine_provider.dart';
import '../../presentation/screens/incoming_call_screen.dart';

class CallNotificationService {
  static IO.Socket? _socket;
  static IO.Socket? get socket => _socket;

  // Stream controllers for real-time events
  static final StreamController<Map<String, dynamic>> _callStatusController =
      StreamController<Map<String, dynamic>>.broadcast();
  static Stream<Map<String, dynamic>> get onCallStatusChanged =>
      _callStatusController.stream;

  static final StreamController<Map<String, dynamic>> _chatMessageController =
      StreamController<Map<String, dynamic>>.broadcast();
  static Stream<Map<String, dynamic>> get onNewChatMessage =>
      _chatMessageController.stream;

  static final StreamController<List<dynamic>> _chatHistoryController =
      StreamController<List<dynamic>>.broadcast();
  static Stream<List<dynamic>> get onChatHistory =>
      _chatHistoryController.stream;

  static final StreamController<void> _callEndedController =
      StreamController<void>.broadcast();
  static Stream<void> get onCallEnded => _callEndedController.stream;

  static final StreamController<void> _appointmentBookedController =
      StreamController<void>.broadcast();
  static Stream<void> get onAppointmentBooked =>
      _appointmentBookedController.stream;

  /// Call this when either a Doctor or an Enrollee logs in
  static void initSocket({
    required String baseUrl,
    required String userId, // Doctor UUID or Member ID
    required String role, // 'doctor' or 'member'
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    if (_socket != null && _socket!.connected) return;

    final cleanUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');

    _socket = IO.io(
      '$cleanUrl/telemedicine',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setQuery({'userId': userId, 'role': role.toLowerCase()})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('Telemedicine socket connected as $role ($userId)');
    });

    // 1. Listen for Incoming Calls (Doctor or Patient)
    _socket!.on('incoming_call', (data) {
      debugPrint('Incoming call received: $data');
      final context = navigatorKey.currentContext;
      if (context == null || data == null) return;

       final callerRole = data['callerRole']?.toString().toLowerCase();
      if (callerRole == role.toLowerCase()) {
        debugPrint("🛡️ [CallNotificationService] Ignored self-ring event.");
        return;
      }

      final callId = data['callId']?.toString();
      final appointmentId = data['appointmentId']?.toString();
      final callType = data['callType']?.toString().toUpperCase() ?? 'VIDEO';
      final callerName = data['callerName']?.toString() ?? 'Oceanic Health';

      if (callId != null && appointmentId != null) {
        final container = ProviderScope.containerOf(context);
        final viewModel = container.read(telemedicineViewModelProvider);

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => IncomingCallScreen(
              viewModel: viewModel,
              callId: callId,
              appointmentId: appointmentId,
              callerName: callerName,
              isVideo: callType == 'VIDEO',
            ),
          ),
        );
      }
    });

    // 2. Listen for Call Status Changes (ACCEPTED, DECLINED)
    _socket!.on('call_status_changed', (data) {
      if (data != null) {
        _callStatusController.add(Map<String, dynamic>.from(data));
      }
    });

    // 3. Listen for Live In-Call Chat Messages
    _socket!.on('new_chat_message', (data) {
      if (data != null) {
        _chatMessageController.add(Map<String, dynamic>.from(data));
      }
    });

    // 4. Listen for Chat History
    _socket!.on('chat_history', (data) {
      if (data != null && data is List) {
        _chatHistoryController.add(data);
      }
    });

    // 5. Listen for Remote Call End
    _socket!.on('call_ended', (_) {
      _callEndedController.add(null);
    });

    _socket!.onDisconnect((_) {
      debugPrint('Telemedicine socket disconnected');
    });

    _socket!.onError((err) {
      debugPrint('Telemedicine socket error: $err');
    });

    // In initSocket(), inside the connection listeners:
    _socket!.on('appointment_booked', (_) {
      debugPrint("🔔 [Socket] New appointment booked! Refreshing dashboard...");
      _appointmentBookedController.add(null);
    });
  }

  /// Backward-compatible method for Doctor login in HomeScreen
  static void initDoctorSocket({
    required String baseUrl,
    required dynamic doctorId,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    initSocket(
      baseUrl: baseUrl,
      userId: doctorId.toString(),
      role: 'doctor',
      navigatorKey: navigatorKey,
    );
  }

  // --- Socket Actions ---

  static void joinConsultationRoom(String appointmentId) {
    _socket?.emit('join_consultation', {'appointmentId': appointmentId});
    _socket?.emit('load_chat_history', {'appointmentId': appointmentId});
  }

  // Call this right after booking an appointment:
  static void notifyDoctorNewBooking(String doctorId) {
    _socket?.emit('notify_doctor_new_booking', {'doctorId': doctorId});
  }

  static void ringOtherParty(String appointmentId) {
    _socket?.emit('call_ring', {'appointmentId': appointmentId});
  }

  static void respondToCall({required String callId, required bool accept}) {
    _socket?.emit('call_response', {'callId': callId, 'accept': accept});
  }

  static void sendChatMessage({
    required String appointmentId,
    required String content,
  }) {
    _socket?.emit('chat_message', {
      'appointmentId': appointmentId,
      'content': content,
    });
  }

  static void endCall(String appointmentId) {
    _socket?.emit('call_end', {'appointmentId': appointmentId});
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}
