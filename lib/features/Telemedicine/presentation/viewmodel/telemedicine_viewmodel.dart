import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/agora_token_response.dart';
import 'package:oceanic/features/Telemedicine/data/models/chat_message_model.dart';
import 'package:oceanic/features/Telemedicine/data/models/prescription_model.dart';
import 'package:oceanic/features/Telemedicine/domain/usecase/telemidicine_usecase.dart';

enum ConsultationStatus { idle, ringing, connecting, connected, ended, error }

class TelemedicineViewModel extends ChangeNotifier {
  final TelemedicineUseCase _useCase;

  TelemedicineViewModel(this._useCase);

  RtcEngine? _engine;
  RtcEngine? get engine => _engine;

  ConsultationStatus _status = ConsultationStatus.idle;
  ConsultationStatus get status => _status;

  String _statusMessage = '';
  String get statusMessage => _statusMessage;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int? _remoteUid;
  int? get remoteUid => _remoteUid;

  bool _isMuted = false;
  bool get isMuted => _isMuted;

  bool _isVideoDisabled = false;
  bool get isVideoDisabled => _isVideoDisabled;

  bool _isJoined = false;
  bool get isJoined => _isJoined;

  String? _currentAppointmentId;
  String? get currentAppointmentId => _currentAppointmentId;

  String? _currentChannel;
  String? get currentChannel => _currentChannel;

  final List<ChatMessageModel> _chatMessages = [];
  List<ChatMessageModel> get chatMessages => List.unmodifiable(_chatMessages);

  StreamSubscription? _callStatusSub;
  StreamSubscription? _chatMessageSub;
  StreamSubscription? _chatHistorySub;
  StreamSubscription? _callEndedSub;

  void initSocketListeners() {
    _callStatusSub?.cancel();
    _callStatusSub = CallNotificationService.onCallStatusChanged.listen((
      event,
    ) {
      final callStatus = event['status']?.toString();
      if (callStatus == 'ACCEPTED') {
        if (_currentAppointmentId != null && !_isJoined) {
          joinAgoraConsultation(_currentAppointmentId!);
        }
      } else if (callStatus == 'DECLINED' || callStatus == 'MISSED') {
        _setError('Call was declined or missed.');
      }
    });

    _chatMessageSub?.cancel();
    _chatMessageSub = CallNotificationService.onNewChatMessage.listen((data) {
      _chatMessages.add(ChatMessageModel.fromJson(data));
      notifyListeners();
    });

    _chatHistorySub?.cancel();
    _chatHistorySub = CallNotificationService.onChatHistory.listen((history) {
      _chatMessages.clear();
      for (var item in history) {
        _chatMessages.add(ChatMessageModel.fromJson(item));
      }
      notifyListeners();
    });

    _callEndedSub?.cancel();
    _callEndedSub = CallNotificationService.onCallEnded.listen((_) {
      endConsultation(remoteInitiated: true);
    });
  }

  void startCallRing(String appointmentId) {
    _currentAppointmentId = appointmentId;
    _chatMessages.clear();
    _setStatus(ConsultationStatus.ringing, 'Ringing...');
    initSocketListeners();
    CallNotificationService.ringOtherParty(appointmentId);
    joinAgoraConsultation(appointmentId);
  }

  void answerIncomingCall(String callId, String appointmentId) {
    _currentAppointmentId = appointmentId;
    _chatMessages.clear();
    initSocketListeners();
    CallNotificationService.respondToCall(callId: callId, accept: true);
    joinAgoraConsultation(appointmentId);
  }

  Future<void> joinAgoraConsultation(String appointmentId) async {
    if (_isJoined &&
        _currentAppointmentId == appointmentId &&
        _engine != null) {
      debugPrint(
        "ℹ️ [TelemedicineViewModel] Already in channel, skipping duplicate join",
      );
      return;
    }

    _currentAppointmentId = appointmentId;
    _setStatus(ConsultationStatus.connecting, 'Connecting to consultation...');
    CallNotificationService.joinConsultationRoom(appointmentId);

    try {
      final AgoraTokenResponse creds = await _useCase.getAgoraToken(
        appointmentId,
      );

      // ✅ FIX: Save the exact channel name so the VideoViewController can bind to it
      _currentChannel = creds.channel;
      debugPrint(
        "📡 [TelemedicineViewModel] Channel: $_currentChannel | UID: ${creds.uid}",
      );

      final isVideo = creds.callType == 'VIDEO';

      await [Permission.microphone, if (isVideo) Permission.camera].request();

      _engine = createAgoraRtcEngine();
      await _engine!.initialize(
        RtcEngineContext(
          appId: creds.appId,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );

      _setupAgoraEventHandlers();

      if (isVideo) {
        await _engine!.enableVideo();
        await _engine!.startPreview();
      } else {
        await _engine!.enableAudio();
      }

      await _engine!.joinChannel(
        token: creds.token,
        channelId: creds.channel,
        uid: creds.uid,
        options: ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishCameraTrack: isVideo,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: isVideo,
        ),
      );
    } catch (e) {
      _setError('Failed to enter consultation: $e');
    }
  }

  void _setupAgoraEventHandlers() {
    _engine?.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          _isJoined = true;
          if (connection.channelId != null &&
              connection.channelId!.isNotEmpty) {
            _currentChannel = connection.channelId;
          }
          _setStatus(
            ConsultationStatus.connected,
            _remoteUid != null
                ? 'In consultation'
                : 'Waiting for other party...',
          );
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          debugPrint(
            "🎉 [Agora] Remote user joined: $remoteUid in channel: ${connection.channelId}",
          );
          _remoteUid = remoteUid;
          if (connection.channelId != null &&
              connection.channelId!.isNotEmpty) {
            _currentChannel = connection.channelId;
          }
          _statusMessage = 'In consultation';
          notifyListeners();
        },
        onUserOffline:
            (
              RtcConnection connection,
              int remoteUid,
              UserOfflineReasonType reason,
            ) {
              debugPrint("👋 [Agora] Remote user disconnected: $remoteUid");
              _remoteUid = null;
              _statusMessage = 'The other party disconnected';
              notifyListeners();
            },
        onError: (ErrorCodeType err, String msg) {
          debugPrint('Agora Error: $err - $msg');
          if (err == ErrorCodeType.errInvalidToken ||
              err == ErrorCodeType.errTokenExpired) {
            _setError('Session token invalid or expired.');
          }
        },
      ),
    );
  }

  void switchCamera() {
    _engine?.switchCamera();
  }

  void sendLiveChatMessage(String text) {
    if (text.trim().isEmpty || _currentAppointmentId == null) return;
    CallNotificationService.sendChatMessage(
      appointmentId: _currentAppointmentId!,
      content: text.trim(),
    );
  }

  void toggleMute() {
    _isMuted = !_isMuted;
    _engine?.muteLocalAudioStream(_isMuted);
    notifyListeners();
  }

  void toggleVideo() {
    _isVideoDisabled = !_isVideoDisabled;
    _engine?.muteLocalVideoStream(_isVideoDisabled);
    notifyListeners();
  }

  Future<void> submitPrescription({
    required String diagnosis,
    String? clinicalNotes,
    required List<PrescriptionItemModel> items,
  }) async {
    if (_currentAppointmentId == null) return;
    try {
      await _useCase.submitPrescription(
        appointmentId: _currentAppointmentId!,
        diagnosis: diagnosis,
        clinicalNotes: clinicalNotes,
        items: items,
      );
      await endConsultation();
    } catch (e) {
      _setError('Failed to save prescription: $e');
    }
  }

  Future<void> endConsultation({bool remoteInitiated = false}) async {
    if (!remoteInitiated && _currentAppointmentId != null) {
      CallNotificationService.endCall(_currentAppointmentId!);
    }
    await _disposeAgora();
    _setStatus(ConsultationStatus.ended, 'Call ended');
  }

  Future<void> _disposeAgora() async {
    try {
      await _engine?.leaveChannel();
      await _engine?.release();
    } catch (_) {}
    _engine = null;
    _isJoined = false;
    _remoteUid = null;
    _currentChannel = null;
  }

  void _setStatus(ConsultationStatus s, String msg) {
    _status = s;
    _statusMessage = msg;
    _errorMessage = null;
    notifyListeners();
  }

  void _setError(String msg) {
    _status = ConsultationStatus.error;
    _errorMessage = msg;
    _statusMessage = msg;
    notifyListeners();
  }

  @override
  void dispose() {
    _callStatusSub?.cancel();
    _chatMessageSub?.cancel();
    _chatHistorySub?.cancel();
    _callEndedSub?.cancel();
    _disposeAgora();
    super.dispose();
  }
}
