import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import '../../presentation/provider/telemedicine_provider.dart';
import '../../presentation/screens/incoming_call_screen.dart';

class CallNotificationService {
  static IO.Socket? _socket;
  static IO.Socket? get socket => _socket;
  static bool get isConnected => _socket?.connected ?? false;

  static bool _isInBackground = false;

  /// Tells the server whether anyone is looking at the app, so that new
  /// messages arrive as notifications when nobody is.
  static void setInBackground(bool value) {
    _isInBackground = value;
    if (isConnected) {
      _socket!.emit('app_state', {'isInBackground': value});
    }
  }

  /// The login token the current socket was opened with.
  static String? _socketToken;

  /// The chat that is currently open. Rejoined after every reconnect.
  static Map<String, String>? _activeChat;

  // ============================================================
  // STREAM CONTROLLERS
  // ============================================================

  static final StreamController<Map<String, dynamic>> _callStatusController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// status can be ACCEPTED, DECLINED or MISSED (nobody answered).
  static Stream<Map<String, dynamic>> get onCallStatusChanged =>
      _callStatusController.stream;

  static final StreamController<Map<String, dynamic>> _chatMessageController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Stream<Map<String, dynamic>> get onNewChatMessage =>
      _chatMessageController.stream;

  static final StreamController<Map<String, dynamic>>
      _chatNotificationController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// A message for a chat that is not open. Use it for a badge or banner.
  static Stream<Map<String, dynamic>> get onChatNotification =>
      _chatNotificationController.stream;

  static final StreamController<List<dynamic>> _chatHistoryController =
      StreamController<List<dynamic>>.broadcast();

  static Stream<List<dynamic>> get onChatHistory =>
      _chatHistoryController.stream;

  static final StreamController<Map<String, dynamic>> _callEndedController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// Contains appointmentId and endedBy. Check appointmentId before closing
  /// a call screen.
  static Stream<Map<String, dynamic>> get onCallEnded =>
      _callEndedController.stream;

  static final StreamController<void> _appointmentBookedController =
      StreamController<void>.broadcast();

  static Stream<void> get onAppointmentBooked =>
      _appointmentBookedController.stream;

  static final StreamController<Map<String, dynamic>> _callEndingSoonController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// appointmentId, minutesLeft (5 or 2), endsAt and message.
  static Stream<Map<String, dynamic>> get onCallEndingSoon =>
      _callEndingSoonController.stream;

  static final StreamController<Map<String, dynamic>> _appointmentReminderController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// appointmentId, stage (SOON or NOW), startsAt, callType and otherName.
  static Stream<Map<String, dynamic>> get onAppointmentReminder =>
      _appointmentReminderController.stream;

  static final StreamController<Map<String, dynamic>> _appointmentStatusController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// appointmentId and status (CONFIRMED or CANCELLED).
  static Stream<Map<String, dynamic>> get onAppointmentStatusChanged =>
      _appointmentStatusController.stream;

  static final StreamController<Map<String, dynamic>> _prescriptionAddedController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// The new prescription, with its items.
  static Stream<Map<String, dynamic>> get onPrescriptionAdded =>
      _prescriptionAddedController.stream;

  static final StreamController<Map<String, dynamic>> _prescriptionCancelledController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// appointmentId and prescriptionId.
  static Stream<Map<String, dynamic>> get onPrescriptionCancelled =>
      _prescriptionCancelledController.stream;

  static final StreamController<Map<String, dynamic>> _prescriptionUpdatedController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// An admin approved or refused a prescription. Has its new status.
  static Stream<Map<String, dynamic>> get onPrescriptionUpdated =>
      _prescriptionUpdatedController.stream;

  static final StreamController<Map<String, dynamic>> _chatJoinedController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// doctorId, enrolleeId and session. session is null when nobody may write.
  static Stream<Map<String, dynamic>> get onChatJoined =>
      _chatJoinedController.stream;

  static final StreamController<Map<String, dynamic>> _chatStartedController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// The doctor joined a chat consultation, so its 15 minutes have begun.
  static Stream<Map<String, dynamic>> get onChatStarted =>
      _chatStartedController.stream;

  static final StreamController<Map<String, dynamic>> _chatEndingSoonController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Stream<Map<String, dynamic>> get onChatEndingSoon =>
      _chatEndingSoonController.stream;

  static final StreamController<Map<String, dynamic>> _chatClosedController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Stream<Map<String, dynamic>> get onChatClosed =>
      _chatClosedController.stream;

  static final StreamController<Map<String, dynamic>> _videoRequestedController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// The other person asks to turn this call into a video call.
  static Stream<Map<String, dynamic>> get onVideoRequested =>
      _videoRequestedController.stream;

  static final StreamController<Map<String, dynamic>> _videoAnsweredController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// appointmentId, accepted and by (doctor or member).
  static Stream<Map<String, dynamic>> get onVideoAnswered =>
      _videoAnsweredController.stream;

  static final StreamController<String> _errorController =
      StreamController<String>.broadcast();

  /// Messages that are safe to show to the user, for example in a SnackBar.
  static Stream<String> get onSocketError => _errorController.stream;

  // ============================================================
  // INITIALIZE SOCKET
  // ============================================================

  /// Call this when either a Doctor or an Enrollee logs in, and when the app
  /// starts with a saved login. [token] is the token returned by login.
  static void initSocket({
    required String baseUrl,
    required String token,
    required String role,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    if (token.isEmpty) {
      debugPrint('❌ Telemedicine socket not started: token is empty');
      return;
    }

    // Already connected as this same login.
    if (_socket != null && _socket!.connected && _socketToken == token) {
      debugPrint('⚠️ Telemedicine socket already connected');
      return;
    }

    // Disconnected, or connected as a previous login: start again.
    _closeSocket();

    final cleanUrl = baseUrl.replaceAll(RegExp(r'/+$'), '');
    debugPrint('🚀 Connecting to $cleanUrl/telemedicine as $role');

    final newSocket = IO.io(
      '$cleanUrl/telemedicine',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          // The server works out who this is from the token.
          .setAuth({'token': token})
          // Without this, a new login can reuse the previous user's connection.
          .enableForceNew()
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket = newSocket;
    _socketToken = token;

    // ==========================================================
    // CONNECTION
    // ==========================================================

    newSocket.onConnect((_) {
      debugPrint('✅ Telemedicine socket connected as $role');
      setInBackground(_isInBackground);
      // Rejoins the open chat and loads anything missed while offline.
      _joinActiveChat();
    });

    newSocket.onConnectError((error) {
      debugPrint('❌ Telemedicine connection refused or failed: $error');
    });

    newSocket.onDisconnect((reason) {
      debugPrint('🔌 Telemedicine socket disconnected: $reason');
    });

    newSocket.onError((error) {
      debugPrint('❌ Telemedicine socket error: $error');
    });

    newSocket.on('chat_error', _handleServerError);
    newSocket.on('call_error', _handleServerError);

    // ==========================================================
    // INCOMING CALL
    // ==========================================================

    newSocket.on('incoming_call', (data) {
      debugPrint('📞 Incoming call received');

      final context = navigatorKey.currentContext;

      if (context == null || data == null) {
        return;
      }

      final callerRole = data['callerRole']?.toString().toLowerCase();

      if (callerRole == role.toLowerCase()) {
        debugPrint('🛡️ Ignored self-ring event.');
        return;
      }

      final callId = data['callId']?.toString();

      final appointmentId = data['appointmentId']?.toString();

      final callType = data['callType']?.toString().toUpperCase() ?? 'AUDIO';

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

    // ==========================================================
    // CALL STATUS
    // ==========================================================

    newSocket.on('call_status_changed', (data) {
      if (data is Map) {
        _callStatusController.add(Map<String, dynamic>.from(data));
      }
    });

    newSocket.on('call_ended', (data) {
      debugPrint('📴 Remote call ended');
      _callEndedController.add(
        data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
      );
    });

    // ==========================================================
    // CHAT
    // ==========================================================

    newSocket.on('new_chat_message', (data) {
      debugPrint('💬 New chat message received');
      if (data is Map) {
        _chatMessageController.add(Map<String, dynamic>.from(data));
      }
    });

    newSocket.on('chat_notification', (data) {
      if (data is Map) {
        _chatNotificationController.add(Map<String, dynamic>.from(data));
      }
    });

    newSocket.on('chat_history', (data) {
      if (data is List) {
        debugPrint('📚 Chat history received: ${data.length} messages');
        _chatHistoryController.add(data);
      }
    });

    // ==========================================================
    // APPOINTMENT BOOKED
    // ==========================================================

    newSocket.on('appointment_booked', (_) {
      debugPrint('🔔 New appointment booked! Refreshing dashboard...');
      _appointmentBookedController.add(null);
    });

    // ==========================================================
    // BOOKING, TIME LIMIT AND PRESCRIPTIONS
    // ==========================================================

    _forward(newSocket, 'call_ending_soon', _callEndingSoonController);
    _forward(newSocket, 'appointment_reminder', _appointmentReminderController);
    _forward(newSocket, 'appointment_status_updated', _appointmentStatusController);
    _forward(newSocket, 'prescription_added', _prescriptionAddedController);
    _forward(newSocket, 'prescription_cancelled', _prescriptionCancelledController);
    _forward(newSocket, 'prescription_updated', _prescriptionUpdatedController);

    // ==========================================================
    // CHAT CONSULTATIONS AND VIDEO
    // ==========================================================

    _forward(newSocket, 'chat_joined', _chatJoinedController);
    _forward(newSocket, 'chat_started', _chatStartedController);
    _forward(newSocket, 'chat_ending_soon', _chatEndingSoonController);
    _forward(newSocket, 'chat_closed', _chatClosedController);
    _forward(newSocket, 'video_requested', _videoRequestedController);
    _forward(newSocket, 'video_answered', _videoAnsweredController);

    // Connect only after every listener above is ready.
    newSocket.connect();
  }

  static void _forward(
    IO.Socket socket,
    String event,
    StreamController<Map<String, dynamic>> controller,
  ) {
    socket.on(event, (data) {
      if (data is Map) controller.add(Map<String, dynamic>.from(data));
    });
  }

  static void _handleServerError(dynamic data) {
    final message = data is Map
        ? data['message']?.toString() ?? 'Something went wrong'
        : 'Something went wrong';
    final event = data is Map ? data['event'] : null;
    debugPrint('❌ Telemedicine $event: $message');
    _errorController.add(message);
  }

  // ============================================================
  // DOCTOR SOCKET
  // ============================================================

  static void initDoctorSocket({
    required String baseUrl,
    required String token,
    required GlobalKey<NavigatorState> navigatorKey,
  }) {
    initSocket(
      baseUrl: baseUrl,
      token: token,
      role: 'doctor',
      navigatorKey: navigatorKey,
    );
  }

  // ============================================================
  // JOIN CHAT
  // ============================================================

  /// Opens the consultation and its chat from an appointment.
  static void joinConsultationRoom(String appointmentId) {
    if (appointmentId.isEmpty) {
      debugPrint('⚠️ Cannot join chat: appointmentId is empty');
      return;
    }
    _activeChat = {'appointmentId': appointmentId};
    _joinActiveChat();
  }

  /// Opens a chat without an appointment ID, for example from the patient
  /// list. The doctor app passes enrolleeId, the enrollee app passes doctorId.
  static void joinDirectChat({String? doctorId, String? enrolleeId}) {
    final target = _chatTarget(doctorId: doctorId, enrolleeId: enrolleeId);
    if (target == null) {
      debugPrint('⚠️ Cannot join chat: no doctorId or enrolleeId');
      return;
    }
    _activeChat = target;
    _joinActiveChat();
  }

  static Map<String, String>? _chatTarget({
    String? appointmentId,
    String? doctorId,
    String? enrolleeId,
  }) {
    if (appointmentId != null && appointmentId.isNotEmpty) {
      return {'appointmentId': appointmentId};
    }
    final target = <String, String>{
      if (doctorId != null && doctorId.isNotEmpty) 'doctorId': doctorId,
      if (enrolleeId != null && enrolleeId.isNotEmpty) 'enrolleeId': enrolleeId,
    };
    return target.isEmpty ? null : target;
  }

  static void _joinActiveChat() {
    final chat = _activeChat;
    if (chat == null) return;

    if (_socket == null || !_socket!.connected) {
      debugPrint('⏳ Chat will be joined when the socket connects');
      return;
    }

    if (chat.containsKey('appointmentId')) {
      _socket!.emit('join_consultation', chat);
    }
    _socket!.emit('join_direct_chat', chat);
    _socket!.emit('load_chat_history', chat);
  }

  // ============================================================
  // SEND CHAT MESSAGE
  // ============================================================

  /// Sends text, or a file already uploaded to this chat. Returns null when
  /// the server has saved it, or the reason it was not sent.
  static Future<String?> sendChat({
    String appointmentId = '',
    String? doctorId,
    String? enrolleeId,
    String content = '',
    String? fileId,
  }) async {
    final target = _chatTarget(
      appointmentId: appointmentId,
      doctorId: doctorId,
      enrolleeId: enrolleeId,
    );
    if (target == null) return 'This chat could not be opened';
    return _request('chat_message', {
      ...target,
      'content': content.trim(),
      'fileId': ?fileId,
    });
  }

  /// The doctor finishes a chat consultation early.
  static Future<String?> endChat(String appointmentId) =>
      _request('chat_end', {'appointmentId': appointmentId});

  // ============================================================
  // BOOKING NOTIFICATION
  // ============================================================

  static void notifyDoctorNewBooking(String doctorId) {
    if (_socket == null || !_socket!.connected) {
      debugPrint('⚠️ Cannot notify doctor - socket not connected');
      return;
    }

    _socket!.emit('notify_doctor_new_booking', {'doctorId': doctorId});
  }

  // ============================================================
  // CALLS
  // ============================================================

  /// Sends an event and waits for the server's answer.
  /// Returns null when it worked, or a message to show the user.
  static Future<String?> _request(
    String event,
    Map<String, dynamic> data,
  ) async {
    // Answering from a closed app gets here before the socket has connected.
    for (var i = 0; i < 40 && _socket != null && !isConnected; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    if (!isConnected) {
      return 'You are offline. Check your network and try again';
    }

    final result = Completer<String?>();
    _socket!.emitWithAck(
      event,
      data,
      ack: (dynamic response) {
        if (result.isCompleted) return;
        final ok = response is Map && response['ok'] == true;
        result.complete(
          ok
              ? null
              : (response is Map ? response['message']?.toString() : null) ??
                    'Something went wrong',
        );
      },
    );

    return result.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => 'The server did not answer. Please try again',
    );
  }

  /// Returns null when the other phone is ringing, or the reason it is not.
  static Future<String?> ringOtherParty(String appointmentId) =>
      _request('call_ring', {'appointmentId': appointmentId});

  /// Returns null when the answer was saved, or the reason it was not.
  static Future<String?> respondToCall({
    required String callId,
    required bool accept,
  }) => _request('call_response', {'callId': callId, 'accept': accept});

  /// Asks the other person to turn this call into a video call.
  static Future<String?> requestVideo(String appointmentId) =>
      _request('video_request', {'appointmentId': appointmentId});

  static Future<String?> answerVideo(String appointmentId, bool accept) =>
      _request('video_answer', {
        'appointmentId': appointmentId,
        'accept': accept,
      });

  static void endCall(String appointmentId) {
    if (_socket == null || !_socket!.connected) {
      debugPrint('⚠️ Cannot end call - socket not connected');
      return;
    }

    _socket!.emit('call_end', {'appointmentId': appointmentId});
  }

  // ============================================================
  // DISCONNECT
  // ============================================================

  static void _closeSocket() {
    final old = _socket;
    if (old == null) return;
    // dispose() also removes every listener.
    old.disconnect();
    old.dispose();
    _socket = null;
    _socketToken = null;
  }

  /// Call this on logout.
  static void disconnect() {
    _closeSocket();
    _activeChat = null;
    debugPrint('✅ Telemedicine socket disconnected');
  }
}
