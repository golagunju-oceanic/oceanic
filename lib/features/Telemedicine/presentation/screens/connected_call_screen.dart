import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:oceanic/features/Telemedicine/data/models/prescription_model.dart';
import '../viewmodel/telemedicine_viewmodel.dart';

class ConnectedCallScreen extends StatefulWidget {
  final TelemedicineViewModel viewModel;
  final bool isVideo;
  final bool isDoctor;

  const ConnectedCallScreen({
    super.key,
    required this.viewModel,
    this.isVideo = true,
    this.isDoctor = false,
  });

  @override
  State<ConnectedCallScreen> createState() => _ConnectedCallScreenState();
}

class _ConnectedCallScreenState extends State<ConnectedCallScreen> {
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  bool _isComposing = false;

  void _scrollToBottom() {
    if (_chatScrollController.hasClients) {
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent + 60,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  // ===========================================================================
  // WHATSAPP-STYLE IN-CALL CHAT DRAWER
  // ===========================================================================
  void _showChatBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B141B), // WhatsApp dark background
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SizedBox(
            height: 480,
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1F2C34),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFF00A884),
                        child: Icon(Icons.chat, size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        "Consultation Chat",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),

                // Chat Messages List
                Expanded(
                  child: ListenableBuilder(
                    listenable: widget.viewModel,
                    builder: (context, _) {
                      final messages = widget.viewModel.chatMessages;

                      if (messages.isEmpty) {
                        return Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF182229),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              "🔒 Messages are encrypted for this consultation.",
                              style: TextStyle(
                                color: Color(0xFFFFD279),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _chatScrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, i) {
                          final msg = messages[i];
                          final isMe = widget.isDoctor
                              ? msg.isDoctor
                              : msg.isEnrollee;

                          final timeStr =
                              "${msg.sentAt.hour.toString().padLeft(2, '0')}:${msg.sentAt.minute.toString().padLeft(2, '0')}";

                          return Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.75,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? const Color(0xFF005C4B)
                                    : const Color(0xFF1F2C34),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(12),
                                  topRight: const Radius.circular(12),
                                  bottomLeft: Radius.circular(isMe ? 12 : 0),
                                  bottomRight: Radius.circular(isMe ? 0 : 12),
                                ),
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.end,
                                children: [
                                  Text(
                                    msg.content,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        timeStr,
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 10,
                                        ),
                                      ),
                                      if (isMe) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.done_all,
                                          color: Color(0xFF53BDEB),
                                          size: 14,
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                // WhatsApp Input Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                  color: const Color(0xFF1F2C34),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFF2A3942),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: TextField(
                            controller: _chatController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: "Type a message...",
                              hintStyle: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              isDense: true,
                            ),
                            onChanged: (val) {
                              setState(
                                () => _isComposing = val.trim().isNotEmpty,
                              );
                            },
                            onSubmitted: (_) => _sendChatMessage(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFF00A884),
                        child: IconButton(
                          iconSize: 18,
                          icon: const Icon(Icons.send, color: Colors.white),
                          onPressed: _sendChatMessage,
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
    );
  }

  void _sendChatMessage() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;

    widget.viewModel.sendLiveChatMessage(text);
    _chatController.clear();
    setState(() => _isComposing = false);

    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  // ===========================================================================
  // PRESCRIPTION DIALOG FOR DOCTORS
  // ===========================================================================
  void _showPrescriptionDialog() {
    final diagCtrl = TextEditingController();
    final items = <PrescriptionItemModel>[];
    final drugCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final freqCtrl = TextEditingController(text: 'Daily');
    final daysCtrl = TextEditingController(text: '5');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E1E38),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text(
              "Issue Medical Prescription",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: diagCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: "Clinical Diagnosis",
                      labelStyle: TextStyle(color: Colors.grey),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Medications",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Added Items List
                  if (items.isNotEmpty)
                    ...items.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A54),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                "${item.drugName} - ${item.dosage} (${item.frequency}, ${item.durationDays}d)",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 16,
                                color: Colors.redAccent,
                              ),
                              onPressed: () {
                                setDialogState(() => items.remove(item));
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Add Item Inputs
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: drugCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Drug Name",
                            labelStyle: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: doseCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Dosage (e.g. 500mg)",
                            labelStyle: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: freqCtrl,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Frequency",
                            labelStyle: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: daysCtrl,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "Days",
                            labelStyle: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text("Add Drug"),
                      onPressed: () {
                        if (drugCtrl.text.trim().isEmpty) return;
                        setDialogState(() {
                          items.add(
                            PrescriptionItemModel(
                              drugName: drugCtrl.text.trim(),
                              dosage: doseCtrl.text.trim().isEmpty
                                  ? '1 tab'
                                  : doseCtrl.text.trim(),
                              frequency: freqCtrl.text.trim().isEmpty
                                  ? 'Daily'
                                  : freqCtrl.text.trim(),
                              durationDays:
                                  int.tryParse(daysCtrl.text.trim()) ?? 5,
                            ),
                          );
                          drugCtrl.clear();
                          doseCtrl.clear();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: () {
                  if (diagCtrl.text.trim().isEmpty) return;
                  Navigator.pop(ctx);
                  widget.viewModel.submitPrescription(
                    diagnosis: diagCtrl.text.trim(),
                    items: items.isEmpty
                        ? [
                            PrescriptionItemModel(
                              drugName: 'Prescription as instructed',
                              dosage: 'As advised',
                              frequency: 'Daily',
                              durationDays: 5,
                            ),
                          ]
                        : items,
                  );
                },
                child: const Text(
                  "Complete & Sign",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmEndCall() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E38),
        title: const Text(
          "End Consultation?",
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          "Are you sure you want to end this consultation session?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Continue Call"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              Navigator.pop(ctx);
              widget.viewModel.endConsultation();
            },
            child: const Text(
              "End Session",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        if (vm.status == ConsultationStatus.ended) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.canPop(context)) Navigator.pop(context);
          });
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0F0F1A),
          body: SafeArea(
            child: Stack(
              children: [
                // =============================================================
                // 1. VIDEO CALL: REMOTE VIDEO STREAM (Aspect Fill Full Screen)
                // =============================================================
                if (widget.isVideo && vm.remoteUid != null && vm.engine != null)
                  AgoraVideoView(
                    controller: VideoViewController.remote(
                      rtcEngine: vm.engine!,
                      canvas: VideoCanvas(
                        uid: vm.remoteUid,
                        renderMode:
                            RenderModeType.renderModeHidden, // Aspect Fill
                      ),
                      connection: RtcConnection(channelId: vm.currentChannel),
                      // ⚠️ Default native TextureView on Android (fixes black screen)
                    ),
                  )
                // =============================================================
                // 2. AUDIO CALL OR CONNECTING PLACEHOLDER
                // =============================================================
                else
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 55,
                          backgroundColor: Colors.blueAccent.withValues(
                            alpha: 0.15,
                          ),
                          child: Icon(
                            widget.isVideo ? Icons.videocam : Icons.person,
                            size: 60,
                            color: Colors.blueAccent,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (vm.status == ConsultationStatus.connecting) ...[
                          const CircularProgressIndicator(
                            color: Colors.blueAccent,
                          ),
                          const SizedBox(height: 16),
                        ],
                        Text(
                          vm.remoteUid != null
                              ? "Consultation Active"
                              : vm.statusMessage.isNotEmpty
                              ? vm.statusMessage
                              : "Waiting for other party to connect...",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                // =============================================================
                // 3. LOCAL VIDEO PREVIEW (Top-Right Picture-in-Picture)
                // =============================================================
                if (widget.isVideo &&
                    vm.isJoined &&
                    !vm.isVideoDisabled &&
                    vm.engine != null)
                  Positioned(
                    top: 20,
                    right: 20,
                    width: 110,
                    height: 155,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white30),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: AgoraVideoView(
                          controller: VideoViewController(
                            rtcEngine: vm.engine!,
                            canvas: const VideoCanvas(
                              uid: 0,
                              renderMode: RenderModeType.renderModeHidden,
                            ),
                            // ⚠️ Default native TextureView on Android
                          ),
                        ),
                      ),
                    ),
                  ),

                // =============================================================
                // 4. TOP CONTROLS (Doctor Prescription Button)
                // =============================================================
                Positioned(
                  top: 16,
                  left: 16,
                  child: Row(
                    children: [
                      if (widget.isDoctor)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00A884),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.note_alt_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: const Text(
                            "Prescribe",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: _showPrescriptionDialog,
                        ),
                    ],
                  ),
                ),

                // =============================================================
                // 5. BOTTOM IN-CALL CONTROLS BAR
                // =============================================================
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E38).withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Mute Mic Toggle
                        IconButton(
                          iconSize: 26,
                          color: Colors.white,
                          icon: Icon(vm.isMuted ? Icons.mic_off : Icons.mic),
                          onPressed: vm.toggleMute,
                        ),

                        // Video Cam Toggle
                        if (widget.isVideo)
                          IconButton(
                            iconSize: 26,
                            color: Colors.white,
                            icon: Icon(
                              vm.isVideoDisabled
                                  ? Icons.videocam_off
                                  : Icons.videocam,
                            ),
                            onPressed: vm.toggleVideo,
                          ),

                        // Switch Camera (Flip)
                        if (widget.isVideo)
                          IconButton(
                            iconSize: 26,
                            color: Colors.white,
                            icon: const Icon(Icons.cameraswitch_outlined),
                            onPressed: () => vm.engine?.switchCamera(),
                          ),

                        // WhatsApp Chat Button
                        IconButton(
                          iconSize: 26,
                          color: Colors.white,
                          icon: const Icon(Icons.chat_bubble_outline),
                          onPressed: _showChatBottomSheet,
                        ),

                        // Hang Up Call Button
                        FloatingActionButton.small(
                          heroTag: "end_call_btn",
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
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
