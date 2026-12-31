import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../viewmodel/telemedicine_viewmodel.dart';
import '../widgets/attachments.dart';
import '../widgets/consultation_files.dart';
import '../widgets/e_prescription_button.dart';
import '../widgets/e_prescription_view.dart';

class ConnectedCallScreen extends StatefulWidget {
  final TelemedicineViewModel viewModel;

  /// Not used any more: every call starts with sound, and the view model
  /// says when video is on. Kept so older callers still work.
  final bool isVideo;
  final bool isDoctor;

  const ConnectedCallScreen({
    super.key,
    required this.viewModel,
    this.isVideo = false,
    this.isDoctor = false,
  });

  @override
  State<ConnectedCallScreen> createState() => _ConnectedCallScreenState();
}

class _ConnectedCallScreenState extends State<ConnectedCallScreen> {
  static const _panel = Color(0xFF1E1E38);
  static const _green = Color(0xFF00A884);

  final _chatController = TextEditingController();
  final _chatScroll = ScrollController();

  late final String? _appointmentId;

  /// A chat, dialog or prescription sheet opened from this screen.
  bool _sheetOpen = false;

  /// While a prescription is being written or read, the end of the call must
  /// not close it.
  bool _prescriptionOpen = false;

  bool _leaving = false;
  bool _isUploading = false;

  TelemedicineViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _appointmentId = _vm.currentAppointmentId;
    _vm.addListener(_leaveWhenEnded);
    // In case the call failed before this screen opened.
    WidgetsBinding.instance.addPostFrameCallback((_) => _leaveWhenEnded());
    // A phone that goes to sleep stops the camera.
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    _vm.removeListener(_leaveWhenEnded);
    WakelockPlus.disable();
    _chatController.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  // ===========================================================================
  // LEAVING
  // ===========================================================================

  Future<void> _leaveWhenEnded() async {
    if (_vm.status != ConsultationStatus.ended) return;
    if (_leaving || _prescriptionOpen) return;
    _leaving = true;

    // Long enough to read why the call ended.
    await Future<void>.delayed(
      Duration(milliseconds: _vm.errorMessage == null ? 1500 : 3000),
    );
    if (!mounted) return;

    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    if (route == null) return;

    if (_sheetOpen) navigator.popUntil((r) => r == route);
    if (route.isCurrent) {
      navigator.pop();
    } else {
      // Another screen, such as a new incoming call, is on top. Leave it.
      navigator.removeRoute(route);
    }
  }

  Future<void> _confirmEndCall() async {
    if (!_vm.isInCall || _sheetOpen) return;

    // Nothing to confirm while it is still ringing.
    if (_vm.status == ConsultationStatus.ringing) {
      _vm.endConsultation();
      return;
    }

    _sheetOpen = true;
    final end = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text(
          'End Consultation?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'You can call again only if there is time left.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Continue Call'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'End Session',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    _sheetOpen = false;
    if (end == true) _vm.endConsultation();
  }

  // ===========================================================================
  // PRESCRIPTION
  // ===========================================================================

  Future<void> _openPrescription() async {
    final appointmentId = _appointmentId;
    if (appointmentId == null || _prescriptionOpen) return;

    _prescriptionOpen = true;
    if (widget.isDoctor) {
      await showEPrescriptionForm(context, appointmentId);
    } else {
      await showEPrescriptions(context, appointmentId);
    }
    _prescriptionOpen = false;

    if (mounted) _leaveWhenEnded();
  }

  // ===========================================================================
  // CHAT
  // ===========================================================================

  Future<void> _openFiles() async {
    final appointmentId = _appointmentId;
    if (appointmentId == null || _prescriptionOpen) return;

    _prescriptionOpen = true;
    await showConsultationFiles(
      context,
      appointmentId,
      isDoctor: widget.isDoctor,
    );
    _prescriptionOpen = false;
    if (mounted) _leaveWhenEnded();
  }

  /// [update] rebuilds the chat sheet, which is not part of this screen.
  Future<void> _attach(StateSetter update) async {
    final appointmentId = _appointmentId;
    if (appointmentId == null || _isUploading) return;

    // The phone has one camera, and a video call is using it.
    final file = await pickAttachment(
      context,
      allowCamera: !_vm.isVideoOn || _vm.isVideoDisabled,
    );
    if (file == null || !mounted) return;

    void setUploading(bool value) {
      _isUploading = value;
      // The sheet may have closed with the call.
      if (_sheetOpen && mounted) update(() {});
    }

    setUploading(true);
    String? error;
    try {
      final client = ProviderScope.containerOf(
        context,
        listen: false,
      ).read(apiClientProvider);
      final saved = await uploadAttachment(
        client,
        '/telemedicine/chat/upload',
        file,
        fields: {'appointmentId': appointmentId},
      );
      error = await _vm.sendLiveChatMessage(
        '',
        fileId: saved['id']?.toString(),
      );
    } catch (problem) {
      error = messageOf(problem);
    }
    if (!mounted) return;
    setUploading(false);
    if (error == null) {
      _scrollToBottom();
    } else {
      _showError(error);
    }
  }

  /// A dialog, because a SnackBar would be hidden behind the chat.
  void _showError(String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScroll.hasClients) return;
      _chatScroll.animateTo(
        _chatScroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendChatMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;

    _chatController.clear();
    final error = await _vm.sendLiveChatMessage(text);
    if (!mounted) return;

    if (error == null) {
      _scrollToBottom();
      return;
    }
    // Give the text back so nothing typed is lost.
    if (_chatController.text.isEmpty) _chatController.text = text;
    _showError(error);
  }

  Future<void> _showChat() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    _scrollToBottom();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B141B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SizedBox(
          height: 420,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                child: Row(
                  children: [
                    const Text(
                      'Consultation Chat',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close chat',
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: _vm,
                  builder: (context, _) => _chatList(context),
                ),
              ),
              StatefulBuilder(
                builder: (_, update) => _chatInput(update),
              ),
            ],
          ),
        ),
      ),
    );

    _sheetOpen = false;
  }

  Widget _chatList(BuildContext context) {
    final messages = _vm.chatMessages;
    if (messages.isEmpty) {
      return const Center(
        child: Text('No messages yet', style: TextStyle(color: Colors.white54)),
      );
    }

    return ListView.builder(
      controller: _chatScroll,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount: messages.length,
      itemBuilder: (context, i) {
        final message = messages[i];
        final isMe = widget.isDoctor ? message.isDoctor : message.isEnrollee;
        final at = message.sentAt.toLocal();
        final time =
            '${at.hour.toString().padLeft(2, '0')}:'
            '${at.minute.toString().padLeft(2, '0')}';

        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.75,
            ),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFF005C4B) : const Color(0xFF1F2C34),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                if (message.fileUrl != null)
                  AttachmentPreview(
                    url: message.fileUrl!,
                    isImage: message.isImage,
                    name: message.fileName,
                    color: Colors.white,
                  ),
                if (message.content.isNotEmpty)
                  Text(
                    message.content,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                Text(
                  time,
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _chatInput(StateSetter update) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      color: const Color(0xFF1F2C34),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Add a photo or document',
            icon: _isUploading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.attach_file, color: Colors.white70),
            onPressed: _isUploading ? null : () => _attach(update),
          ),
          Expanded(
            child: TextField(
              controller: _chatController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
                filled: true,
                fillColor: const Color(0xFF2A3942),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => _sendChatMessage(),
            ),
          ),
          const SizedBox(width: 6),
          CircleAvatar(
            radius: 20,
            backgroundColor: _green,
            child: IconButton(
              tooltip: 'Send',
              iconSize: 18,
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: _sendChatMessage,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // CALL VIEW
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmEndCall();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F1A),
        // The keyboard must not squash the video.
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) => Stack(
              children: [
                Positioned.fill(child: _mainView()),
                if (_vm.isVideoOn && _vm.localVideo != null) _localPreview(),
                Positioned(top: 16, left: 16, child: _topLeft()),
                Positioned(bottom: 24, left: 16, right: 16, child: _bottom()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mainView() {
    final remote = _vm.remoteVideo;
    final showVideo = _vm.isVideoOn && remote != null;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (showVideo)
          AgoraVideoView(key: ObjectKey(remote), controller: remote),
        // Covers the video instead of removing it, so it returns at once.
        if (!showVideo || !_vm.isRemoteVideoOn)
          ColoredBox(color: const Color(0xFF0F0F1A), child: _placeholder()),
      ],
    );
  }

  Widget _placeholder() {
    final isConnected = _vm.remoteUid != null;
    final text = isConnected && _vm.isVideoOn
        ? 'The other camera is off'
        : _vm.statusMessage;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 55,
          backgroundColor: Colors.blueAccent.withValues(alpha: 0.15),
          child: const Icon(Icons.person, size: 60, color: Colors.blueAccent),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _localPreview() {
    return Positioned(
      top: 16,
      right: 16,
      width: 110,
      height: 155,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AgoraVideoView(
              key: ObjectKey(_vm.localVideo),
              controller: _vm.localVideo!,
            ),
            if (_vm.isVideoDisabled)
              const ColoredBox(
                color: _panel,
                child: Icon(Icons.videocam_off, color: Colors.white54),
              ),
          ],
        ),
      ),
    );
  }

  Widget _topLeft() {
    final showPrescription = widget.isDoctor
        ? _vm.status == ConsultationStatus.connected
        : _vm.hasPrescription;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<Duration?>(
          valueListenable: _vm.timeLeft,
          builder: (context, left, _) {
            if (left == null) return const SizedBox.shrink();
            final minutes = left.inMinutes.toString().padLeft(2, '0');
            final seconds = (left.inSeconds % 60).toString().padLeft(2, '0');
            return _pill(
              '$minutes:$seconds left',
              color: left.inSeconds <= 120 ? Colors.redAccent : _panel,
            );
          },
        ),
        if (showPrescription) ...[
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'prescription_$_appointmentId',
            backgroundColor: _green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.medication_outlined, size: 18),
            label: Text(widget.isDoctor ? 'Prescribe' : 'View prescription'),
            onPressed: _openPrescription,
          ),
        ],
        if (_vm.status == ConsultationStatus.connected) ...[
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'files_$_appointmentId',
            backgroundColor: _panel,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.science_outlined, size: 18),
            label: const Text('Lab results'),
            onPressed: _openFiles,
          ),
        ],
      ],
    );
  }

  Widget _pill(String text, {required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _bottom() {
    final notice = _vm.notice;
    final network = _vm.networkMessage;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (notice != null) ...[
          _pill(notice, color: Colors.orange.shade800),
          const SizedBox(height: 8),
        ],
        if (_vm.isAskedForVideo) ...[
          _videoRequest(),
          const SizedBox(height: 8),
        ] else if (_vm.isAskingForVideo) ...[
          _pill('Waiting for the other person to accept video', color: _panel),
          const SizedBox(height: 8),
        ],
        if (network != null) ...[
          _pill(network, color: Colors.black87),
          const SizedBox(height: 8),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: _panel.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _control(
                _vm.isMuted ? Icons.mic_off : Icons.mic,
                _vm.isMuted ? 'Unmute' : 'Mute',
                _vm.toggleMute,
              ),
              _control(
                _vm.isSpeakerOn ? Icons.volume_up : Icons.hearing,
                _vm.isSpeakerOn ? 'Speaker off' : 'Speaker on',
                _vm.toggleSpeaker,
              ),
              if (!_vm.isVideoOn)
                _control(
                  Icons.videocam_outlined,
                  _vm.isAskingForVideo ? 'Asking...' : 'Turn on video',
                  _vm.askForVideo,
                )
              else ...[
                _control(
                  _vm.isVideoDisabled ? Icons.videocam_off : Icons.videocam,
                  _vm.isVideoDisabled ? 'Turn camera on' : 'Turn camera off',
                  _vm.toggleVideo,
                ),
                _control(
                  Icons.cameraswitch_outlined,
                  'Switch camera',
                  _vm.switchCamera,
                ),
              ],
              _control(Icons.chat_bubble_outline, 'Chat', _showChat),
              FloatingActionButton.small(
                heroTag: 'end_call_$_appointmentId',
                tooltip: 'End call',
                backgroundColor: Colors.redAccent,
                onPressed: _confirmEndCall,
                child: const Icon(
                  Icons.call_end,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Like WhatsApp: video starts only when both people agree.
  Widget _videoRequest() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.isDoctor
                ? 'The patient wants to turn on video'
                : 'The doctor wants to turn on video',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => _vm.answerVideo(false),
                child: const Text(
                  'Stay on audio',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _vm.answerVideo(true),
                icon: const Icon(Icons.videocam),
                label: const Text('Turn on video'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _control(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      iconSize: 24,
      color: Colors.white,
      icon: Icon(icon),
      onPressed: _vm.isInCall ? onPressed : null,
    );
  }
}
