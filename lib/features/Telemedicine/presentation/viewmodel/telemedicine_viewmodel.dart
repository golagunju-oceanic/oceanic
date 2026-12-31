import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_ringer.dart';
import 'package:oceanic/features/Telemedicine/data/models/agora_token_response.dart';
import 'package:oceanic/features/Telemedicine/data/models/chat_message_model.dart';
import 'package:oceanic/features/Telemedicine/domain/usecase/telemidicine_usecase.dart';
import 'package:permission_handler/permission_handler.dart';

enum ConsultationStatus { idle, ringing, connecting, connected, ended, error }

/// Runs one call at a time.
///
/// Every call gets its own session number. Anything slow (token, permissions,
/// engine start) checks that number before it continues, so work left over
/// from a finished call can never touch the next one or leave the mic on.
class TelemedicineViewModel extends ChangeNotifier {
  TelemedicineViewModel(this._useCase);

  final TelemedicineUseCase _useCase;

  int _session = 0;
  bool _disposed = false;

  RtcEngine? _engine;

  /// The current engine start-up, and the last engine shutdown. Agora has only
  /// one engine, so a new call waits until the old one is fully released.
  Future<void> _setup = Future<void>.value();
  Future<void> _releasing = Future<void>.value();

  /// Token fetched while the phone is still ringing.
  String? _preparedFor;
  Future<AgoraTokenResponse?>? _preparedToken;

  ConsultationStatus _status = ConsultationStatus.idle;
  ConsultationStatus get status => _status;

  String _statusMessage = '';
  String get statusMessage => _statusMessage;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _currentAppointmentId;
  String? get currentAppointmentId => _currentAppointmentId;

  bool get isInCall =>
      _status == ConsultationStatus.ringing ||
      _status == ConsultationStatus.connecting ||
      _status == ConsultationStatus.connected;

  int? _remoteUid;
  int? get remoteUid => _remoteUid;

  // Created once per call. Making new ones on every rebuild is what makes
  // video flicker and freeze.
  VideoViewController? _localVideo;
  VideoViewController? get localVideo => _localVideo;

  VideoViewController? _remoteVideo;
  VideoViewController? get remoteVideo => _remoteVideo;

  bool _remoteVideoOn = false;
  bool get isRemoteVideoOn => _remoteVideoOn;

  bool _isMuted = false;
  bool get isMuted => _isMuted;

  bool _isVideoDisabled = false;
  bool get isVideoDisabled => _isVideoDisabled;

  /// Calls start with sound only. This is true once both people agreed to
  /// video.
  bool _isVideoOn = false;
  bool get isVideoOn => _isVideoOn;

  /// This person asked for video and is waiting for the answer.
  bool _isAskingForVideo = false;
  bool get isAskingForVideo => _isAskingForVideo;

  /// The other person asked for video and is waiting for an answer.
  bool _isAskedForVideo = false;
  bool get isAskedForVideo => _isAskedForVideo;
  Timer? _videoAskTimer;

  bool _isSpeakerOn = false;
  bool get isSpeakerOn => _isSpeakerOn;

  bool _isReconnecting = false;
  bool _isWeakNetwork = false;
  bool _isAudioOnlyFallback = false;

  /// A short line about the network, or null when all is well.
  String? get networkMessage {
    if (_isReconnecting) return 'Reconnecting...';
    if (_isAudioOnlyFallback) return 'Weak network. Audio only for now';
    if (_isWeakNetwork) return 'Weak network';
    return null;
  }

  /// "This call will end in 5 minutes". Clears itself.
  String? _notice;
  String? get notice => _notice;
  Timer? _noticeTimer;

  /// Time left. Separate from notifyListeners so that the ticking clock does
  /// not rebuild the video every second.
  final ValueNotifier<Duration?> timeLeft = ValueNotifier<Duration?>(null);
  DateTime? _endsAt;
  Timer? _clock;

  final List<ChatMessageModel> _chatMessages = [];
  List<ChatMessageModel> get chatMessages => List.unmodifiable(_chatMessages);

  /// Set when the doctor has sent a prescription during this call.
  bool _hasPrescription = false;
  bool get hasPrescription => _hasPrescription;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _active(int session) => !_disposed && session == _session;

  bool _isThisCall(Map<String, dynamic> event) =>
      isInCall && event['appointmentId']?.toString() == _currentAppointmentId;

  // ===========================================================================
  // SOCKET EVENTS
  // ===========================================================================

  void initSocketListeners() {
    if (_subscriptions.isNotEmpty) return;

    _subscriptions.addAll([
      CallNotificationService.onCallStatusChanged.listen((event) {
        if (!_isThisCall(event)) return;
        switch (event['status']?.toString()) {
          case 'ACCEPTED':
            _startClock(event['remainingSeconds']);
            if (_status == ConsultationStatus.ringing) {
              _setStatus(ConsultationStatus.connecting, 'Connecting...');
            }
          case 'DECLINED':
            _finish('Call declined');
          case 'MISSED':
            _finish('No answer');
        }
      }),
      CallNotificationService.onCallEnded.listen((event) {
        if (!_isThisCall(event)) return;
        _finish(
          event['endedBy'] == 'time_limit'
              ? 'The 15 minutes are up'
              : 'Call ended',
        );
      }),
      CallNotificationService.onCallEndingSoon.listen((event) {
        if (!_isThisCall(event)) return;
        final minutes = event['minutesLeft'];
        if (minutes is num) _startClock(minutes * 60);
        _showNotice(event['message']?.toString() ?? 'This call will end soon');
      }),
      CallNotificationService.onPrescriptionAdded.listen((event) {
        if (!_isThisCall(event)) return;
        _hasPrescription = true;
        _showNotice(
          event['status'] == 'PENDING'
              ? 'A prescription was sent for approval'
              : 'The doctor sent a lab investigation',
        );
      }),
      CallNotificationService.onPrescriptionUpdated.listen((event) {
        if (!_isThisCall(event)) return;
        _showNotice(
          event['status'] == 'APPROVED'
              ? 'The prescription was approved'
              : 'The prescription was not approved',
        );
      }),
      CallNotificationService.onVideoRequested.listen((event) {
        if (_isThisCall(event)) _videoWasRequested();
      }),
      CallNotificationService.onVideoAnswered.listen((event) {
        if (_isThisCall(event)) _videoWasAnswered(event['accepted'] == true);
      }),
      CallNotificationService.onNewChatMessage.listen((data) {
        _chatMessages.add(ChatMessageModel.fromJson(data));
        notifyListeners();
      }),
      CallNotificationService.onChatHistory.listen((history) {
        _chatMessages.clear();
        for (final item in history) {
          _chatMessages.add(
            ChatMessageModel.fromJson(Map<String, dynamic>.from(item as Map)),
          );
        }
        notifyListeners();
      }),
    ]);
  }

  // ===========================================================================
  // STARTING AND ANSWERING
  // ===========================================================================

  /// Rings the other person. If they are already in this call (for example
  /// after this app crashed), the server lets this phone straight back in.
  Future<void> startCallRing(String appointmentId) async {
    if (isInCall && _currentAppointmentId == appointmentId) return;

    final session = _begin(
      appointmentId,
      ConsultationStatus.ringing,
      'Calling...',
    );

    if (!await _askForMicrophone()) {
      if (_active(session)) {
        _finish('Allow microphone access to make calls', failed: true);
      }
      return;
    }
    if (!_active(session)) return;

    final error = await CallNotificationService.ringOtherParty(appointmentId);

    if (!_active(session)) {
      // Hung up before the server had finished starting the ring.
      if (error == null && !isInCall) {
        CallNotificationService.endCall(appointmentId);
      }
      return;
    }
    if (error != null) {
      _finish(error, failed: true);
      return;
    }

    // Connects while the other phone rings, so talking starts right away.
    await _connect(session, appointmentId);
  }

  /// Kept for screens that open a consultation directly.
  Future<void> joinAgoraConsultation(String appointmentId) =>
      startCallRing(appointmentId);

  /// Call this when the incoming call screen opens, so that the token is
  /// ready before the person taps Accept.
  void prepareIncomingCall(String appointmentId) {
    _preparedFor = appointmentId;
    _preparedToken = _useCase
        .getAgoraToken(appointmentId)
        .then<AgoraTokenResponse?>((token) => token, onError: (_) => null);
  }

  Future<void> answerIncomingCall(String callId, String appointmentId) async {
    final session = _begin(
      appointmentId,
      ConsultationStatus.connecting,
      'Connecting...',
    );

    if (!await _askForMicrophone()) {
      await CallNotificationService.respondToCall(
        callId: callId,
        accept: false,
      );
      _stopRinger(callId);
      if (_active(session)) {
        _finish('Allow microphone access to answer calls', failed: true);
      }
      return;
    }
    if (!_active(session)) return;

    final connecting = _connect(session, appointmentId);
    final error = await CallNotificationService.respondToCall(
      callId: callId,
      accept: true,
    );
    // Only now, when the server knows the answer. See CallRinger.stop.
    _stopRinger(callId);
    if (error != null && _active(session)) _finish(error, failed: true);

    await connecting;
  }

  void _stopRinger(String callId) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      unawaited(CallRinger.stop(callId));
    }
  }

  /// Everything here runs at once, before any waiting, so that the call screen
  /// never sees the "ended" state of the previous call.
  int _begin(String appointmentId, ConsultationStatus status, String message) {
    if (isInCall) _finish('Call ended', tellServer: true);

    final session = ++_session;
    _currentAppointmentId = appointmentId;
    _isMuted = false;
    _isVideoDisabled = false;
    _isVideoOn = false;
    _isAskingForVideo = false;
    _isAskedForVideo = false;
    _isSpeakerOn = false;
    _hasPrescription = false;
    _chatMessages.clear();

    initSocketListeners();
    _setStatus(status, message);
    CallNotificationService.joinConsultationRoom(appointmentId);
    return session;
  }

  Future<bool> _askForMicrophone() async {
    final results = await [
      Permission.microphone,
      // Lets a Bluetooth headset work on Android 12 and newer. Optional.
      if (defaultTargetPlatform == TargetPlatform.android)
        Permission.bluetoothConnect,
    ].request();
    return results[Permission.microphone]?.isGranted ?? false;
  }

  // ===========================================================================
  // AGORA
  // ===========================================================================

  Future<void> _connect(int session, String appointmentId) {
    final setup = _joinChannel(session, appointmentId);
    _setup = setup;
    return setup;
  }

  Future<AgoraTokenResponse> _getToken(String appointmentId) async {
    final prepared = _preparedFor == appointmentId ? _preparedToken : null;
    _preparedFor = null;
    _preparedToken = null;
    return await prepared ?? await _useCase.getAgoraToken(appointmentId);
  }

  Future<void> _joinChannel(int session, String appointmentId) async {
    try {
      final creds = await _getToken(appointmentId);
      if (!_active(session)) return;

      final isVideo = creds.callType == 'VIDEO';

      // Without the camera, the call still works with sound.
      final hasCamera =
          isVideo && (await Permission.camera.request()).isGranted;
      if (!_active(session)) return;

      await _releasing;
      if (!_active(session)) return;

      final engine = createAgoraRtcEngine();
      _engine = engine;

      await engine.initialize(
        RtcEngineContext(
          appId: creds.appId,
          // Made for one-to-one calls. Echo cancelling, noise reduction and
          // automatic volume are already on.
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
      if (!_active(session)) return;

      engine.registerEventHandler(_events(session, appointmentId, engine));

      if (isVideo) {
        await engine.enableVideo();
        await _setVideoQuality(engine);
        if (hasCamera) {
          await engine.startPreview();
        } else {
          await engine.enableLocalVideo(false);
        }
      }
      if (!_active(session)) return;

      // Video on the loudspeaker, audio calls at the ear.
      await _optional(
        'speaker',
        () => engine.setDefaultAudioRouteToSpeakerphone(isVideo),
      );

      await engine.joinChannel(
        token: creds.token,
        channelId: creds.channel,
        uid: creds.uid,
        options: ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishCameraTrack: hasCamera,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: isVideo,
        ),
      );
      if (!_active(session)) return;

      _isSpeakerOn = isVideo;
      _isVideoOn = isVideo;
      _isVideoDisabled = isVideo && !hasCamera;
      if (isVideo) {
        _localVideo = _createLocalVideo(engine);
      }
      notifyListeners();
    } catch (error) {
      debugPrint('❌ Could not join the call: $error');
      if (_active(session)) {
        _finish(
          'Could not connect the call. Please try again',
          failed: true,
          tellServer: true,
        );
      }
    }
  }

  /// A quality setting that fails must not stop the call.
  Future<void> _optional(String name, Future<void> Function() run) async {
    try {
      await run();
    } catch (error) {
      debugPrint('⚠️ Call setting "$name" was not applied: $error');
    }
  }

  RtcEngineEventHandler _events(
    int session,
    String appointmentId,
    RtcEngine engine,
  ) {
    return RtcEngineEventHandler(
      onUserJoined: (connection, remoteUid, elapsed) {
        if (!_active(session)) return;
        _remoteUid = remoteUid;
        _remoteVideo = VideoViewController.remote(
          rtcEngine: engine,
          canvas: VideoCanvas(
            uid: remoteUid,
            renderMode: RenderModeType.renderModeHidden,
          ),
          connection: RtcConnection(channelId: connection.channelId),
        );
        _setStatus(ConsultationStatus.connected, 'In consultation');
      },
      onUserOffline: (connection, remoteUid, reason) {
        if (!_active(session)) return;
        _remoteUid = null;
        _remoteVideo = null;
        _remoteVideoOn = false;
        _isAudioOnlyFallback = false;
        // The call stays open, so a dropped connection can come back.
        _statusMessage = 'The other person lost connection. Waiting...';
        notifyListeners();
      },
      onRemoteVideoStateChanged:
          (connection, remoteUid, state, reason, elapsed) {
            if (!_active(session)) return;
            final isOn =
                state == RemoteVideoState.remoteVideoStateDecoding ||
                state == RemoteVideoState.remoteVideoStateFrozen;
            if (isOn == _remoteVideoOn) return;
            _remoteVideoOn = isOn;
            notifyListeners();
          },
      onRemoteSubscribeFallbackToAudioOnly: (uid, isFallback) {
        if (!_active(session) || isFallback == _isAudioOnlyFallback) return;
        _isAudioOnlyFallback = isFallback;
        notifyListeners();
      },
      onNetworkQuality: (connection, remoteUid, txQuality, rxQuality) {
        // 0 is this phone.
        if (!_active(session) || remoteUid != 0) return;
        const weak = {
          QualityType.qualityBad,
          QualityType.qualityVbad,
          QualityType.qualityDown,
        };
        final isWeak = weak.contains(txQuality) || weak.contains(rxQuality);
        if (isWeak == _isWeakNetwork) return;
        _isWeakNetwork = isWeak;
        notifyListeners();
      },
      onConnectionStateChanged: (connection, state, reason) {
        if (!_active(session)) return;
        if (state == ConnectionStateType.connectionStateFailed) {
          _finish('The connection was lost', failed: true, tellServer: true);
          return;
        }
        final isReconnecting =
            state == ConnectionStateType.connectionStateReconnecting;
        if (isReconnecting == _isReconnecting) return;
        _isReconnecting = isReconnecting;
        notifyListeners();
      },
      onTokenPrivilegeWillExpire: (connection, token) =>
          _renewToken(session, appointmentId, engine),
      onError: (error, message) {
        debugPrint('Agora error: $error $message');
      },
    );
  }

  Future<void> _renewToken(
    int session,
    String appointmentId,
    RtcEngine engine,
  ) async {
    // Near the end, the token is meant to run out.
    final endsAt = _endsAt;
    if (endsAt != null &&
        endsAt.difference(DateTime.now()) < const Duration(minutes: 1)) {
      return;
    }
    try {
      final creds = await _useCase.getAgoraToken(appointmentId);
      if (_active(session)) await engine.renewToken(creds.token);
    } catch (error) {
      debugPrint('⚠️ Could not renew the call token: $error');
    }
  }

  // ===========================================================================
  // CONTROLS
  // ===========================================================================

  Future<void> toggleMute() async {
    _isMuted = !_isMuted;
    notifyListeners();
    await _engine?.muteLocalAudioStream(_isMuted);
  }

  /// Really switches the camera off, not just the picture being sent.
  Future<void> toggleVideo() async {
    final engine = _engine;
    if (engine == null) return;

    if (_isVideoDisabled && !(await Permission.camera.request()).isGranted) {
      _showNotice('Allow camera access to turn on video');
      return;
    }
    if (_engine != engine) return;

    _isVideoDisabled = !_isVideoDisabled;
    notifyListeners();

    await engine.enableLocalVideo(!_isVideoDisabled);
    if (!_isVideoDisabled) {
      await engine.startPreview();
      // Agora stops sending after enableLocalVideo(false) until told again.
      await engine.updateChannelMediaOptions(
        const ChannelMediaOptions(publishCameraTrack: true),
      );
    }
  }

  // ===========================================================================
  // AUDIO TO VIDEO
  // ===========================================================================

  Future<bool> _hasCamera() async {
    if ((await Permission.camera.request()).isGranted) return true;
    _showNotice('Allow camera access to use video');
    return false;
  }

  void _stopAsking() {
    _videoAskTimer?.cancel();
    _isAskingForVideo = false;
    _isAskedForVideo = false;
  }

  /// Asks the other person to turn this call into a video call.
  Future<void> askForVideo() async {
    final session = _session;
    final appointmentId = _currentAppointmentId;
    if (appointmentId == null ||
        _status != ConsultationStatus.connected ||
        _isVideoOn ||
        _isAskingForVideo) {
      return;
    }
    if (_isAskedForVideo) return answerVideo(true);
    if (!await _hasCamera() || !_active(session)) return;

    _isAskingForVideo = true;
    notifyListeners();
    final error = await CallNotificationService.requestVideo(appointmentId);
    if (!_active(session) || !_isAskingForVideo) return;
    if (error != null) {
      _stopAsking();
      _showNotice(error);
      return;
    }
    _videoAskTimer?.cancel();
    _videoAskTimer = Timer(const Duration(seconds: 30), () {
      if (!_active(session) || !_isAskingForVideo) return;
      _stopAsking();
      _showNotice('No answer. The call stays on audio');
    });
  }

  void _videoWasRequested() {
    // Both asked at once, or the other phone rejoined a video call.
    if (_isVideoOn || _isAskingForVideo) {
      unawaited(answerVideo(true));
      return;
    }
    _isAskedForVideo = true;
    _videoAskTimer?.cancel();
    _videoAskTimer = Timer(const Duration(seconds: 30), () {
      if (_disposed) return;
      _isAskedForVideo = false;
      notifyListeners();
    });
    notifyListeners();
  }

  /// Answers the other person's request.
  Future<void> answerVideo(bool accept) async {
    final session = _session;
    final appointmentId = _currentAppointmentId;
    if (appointmentId == null) return;

    final agreed = accept && await _hasCamera();
    if (!_active(session)) return;
    _videoAskTimer?.cancel();
    _isAskedForVideo = false;
    notifyListeners();

    // The server then tells both phones, which is when the cameras turn on.
    final error = await CallNotificationService.answerVideo(
      appointmentId,
      agreed,
    );
    if (error != null && _active(session)) _showNotice(error);
  }

  void _videoWasAnswered(bool accepted) {
    final wasAsking = _isAskingForVideo;
    _stopAsking();
    if (accepted) {
      unawaited(_startVideo());
    } else {
      if (wasAsking) _showNotice('The other person prefers audio for now');
      notifyListeners();
    }
  }

  Future<void> _startVideo() async {
    final session = _session;
    final engine = _engine;
    if (engine == null || _isVideoOn) return;
    _isVideoOn = true;

    try {
      await engine.enableVideo();
      await _setVideoQuality(engine);
      if (!_active(session)) return;
      await engine.startPreview();
      await engine.updateChannelMediaOptions(
        const ChannelMediaOptions(
          publishCameraTrack: true,
          autoSubscribeVideo: true,
        ),
      );
      if (!_active(session)) return;

      _isVideoDisabled = false;
      _localVideo = _createLocalVideo(engine);
      // People hold a video call away from the ear.
      _isSpeakerOn = true;
      notifyListeners();
      await _optional('speaker', () => engine.setEnableSpeakerphone(true));
    } catch (error) {
      debugPrint('❌ Could not start video: $error');
      if (!_active(session)) return;
      _isVideoOn = false;
      _showNotice('Video could not start. The call stays on audio');
    }
  }

  Future<void> _setVideoQuality(RtcEngine engine) async {
    await _optional(
      'video size',
      () => engine.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          // Clear enough for a consultation and light on mobile data.
          dimensions: VideoDimensions(width: 640, height: 360),
          frameRate: 15,
          // On a weak network, lowers sharpness and motion together
          // instead of freezing.
          degradationPreference: DegradationPreference.maintainBalanced,
        ),
      ),
    );
    await _optional(
      'audio fallback',
      () => engine.setRemoteSubscribeFallbackOption(
        StreamFallbackOptions.streamFallbackOptionAudioOnly,
      ),
    );
  }

  VideoViewController _createLocalVideo(RtcEngine engine) =>
      VideoViewController(
        rtcEngine: engine,
        canvas: const VideoCanvas(
          uid: 0,
          renderMode: RenderModeType.renderModeHidden,
        ),
      );

  Future<void> toggleSpeaker() async {
    _isSpeakerOn = !_isSpeakerOn;
    notifyListeners();
    await _engine?.setEnableSpeakerphone(_isSpeakerOn);
  }

  Future<void> switchCamera() async => _engine?.switchCamera();

  /// Sends text, or a file already uploaded to this consultation. Returns
  /// null when it was saved, or the reason it was not.
  Future<String?> sendLiveChatMessage(String text, {String? fileId}) async {
    final appointmentId = _currentAppointmentId;
    if (appointmentId == null) return 'The call has ended';
    return CallNotificationService.sendChat(
      appointmentId: appointmentId,
      content: text,
      fileId: fileId,
    );
  }

  // ===========================================================================
  // CLOCK AND NOTICES
  // ===========================================================================

  void _startClock(dynamic seconds) {
    if (seconds is! num) return;
    // The server sends seconds left, so a wrong phone clock does not matter.
    _endsAt = DateTime.now().add(Duration(seconds: seconds.round()));
    _clock?.cancel();
    _tick();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final endsAt = _endsAt;
    if (endsAt == null) return;
    final left = endsAt.difference(DateTime.now());
    timeLeft.value = left.isNegative ? Duration.zero : left;

    // The server ends the call. This is only for a phone that lost contact.
    if (left < const Duration(seconds: -5)) _finish('The 15 minutes are up');
  }

  void _showNotice(String message) {
    _notice = message;
    notifyListeners();
    _noticeTimer?.cancel();
    _noticeTimer = Timer(const Duration(seconds: 8), () {
      _notice = null;
      if (!_disposed) notifyListeners();
    });
  }

  // ===========================================================================
  // ENDING
  // ===========================================================================

  /// Hangs up, or cancels a call that is still ringing.
  Future<void> endConsultation() async {
    _finish('Call ended', tellServer: true);
    await _releasing;
  }

  void _finish(String message, {bool failed = false, bool tellServer = false}) {
    if (!isInCall) return;

    if (tellServer) {
      CallNotificationService.endCall(_currentAppointmentId!);
    }

    _session++; // Stops anything still starting up.
    _stopTimers();

    final engine = _engine;
    final setup = _setup;
    _engine = null;
    _localVideo = null;
    _remoteVideo = null;
    _remoteUid = null;
    _remoteVideoOn = false;
    _isVideoOn = false;
    _isAskingForVideo = false;
    _isAskedForVideo = false;
    _isReconnecting = false;
    _isWeakNetwork = false;
    _isAudioOnlyFallback = false;

    _status = ConsultationStatus.ended;
    _statusMessage = message;
    _errorMessage = failed ? message : null;
    if (!_disposed) notifyListeners();

    if (engine != null) _releasing = _release(engine, setup);
  }

  Future<void> _release(RtcEngine engine, Future<void> setup) async {
    await setup;
    // Lets the video views leave the screen first.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    try {
      await engine.leaveChannel();
    } catch (error) {
      debugPrint('⚠️ leaveChannel: $error');
    }
    try {
      await engine.release();
    } catch (error) {
      debugPrint('⚠️ release: $error');
    }
  }

  void _stopTimers() {
    _clock?.cancel();
    _noticeTimer?.cancel();
    _videoAskTimer?.cancel();
    _endsAt = null;
    _notice = null;
    if (!_disposed) timeLeft.value = null;
  }

  void _setStatus(ConsultationStatus status, String message) {
    _status = status;
    _statusMessage = message;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _finish('Call ended', tellServer: true);
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    timeLeft.dispose();
    super.dispose();
  }
}
