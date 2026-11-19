import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/chat_message_model.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'connected_call_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final AppointmentModel appointment;
  final bool isDoctor;

  const ChatScreen({
    super.key,
    required this.appointment,
    required this.isDoctor,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessageModel> _messages = [];
  bool _isComposing = false;
  bool _isUploading = false;
  bool _isLoading = true;

  String get _doctorId => widget.appointment.doctorId;
  String get _enrolleeId =>
      widget.appointment.patient?.memberId ?? widget.appointment.patientId;

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  Future<void> _initChat() async {
    // 1. Join consultation room and direct chat room
    CallNotificationService.joinConsultationRoom(widget.appointment.id);
    CallNotificationService.socket?.emit("join_direct_chat", {
      'doctorId': _doctorId,
      'enrolleeId': _enrolleeId,
    });

    // 2. Fetch persistent history (Outside and inside call)
    try {
      final client = ref.read(apiClientProvider);
      final res = await client.get(
        '/telemedicine/chat/history',
        queryParameters: {'doctorId': _doctorId, 'enrolleeId': _enrolleeId},
      );

      final list = (res.data['data'] as List<dynamic>? ?? [])
          .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
          .toList();

      if (mounted) {
        setState(() {
          _messages.clear();
          _messages.addAll(list);
          _isLoading = false;
        });
        _scrollToBottom();
      }
    } catch (_) {
      // Fallback: Request via Socket
      CallNotificationService.socket?.emit("load_chat_history", {
        'appointmentId': widget.appointment.id,
        'doctorId': _doctorId,
        'enrolleeId': _enrolleeId,
      });
      if (mounted) setState(() => _isLoading = false);
    }

    // 3. Listen for socket incoming messages
    CallNotificationService.onNewChatMessage.listen((data) {
      final msg = ChatMessageModel.fromJson(data);
      if (mounted) {
        setState(() => _messages.add(msg));
        _scrollToBottom();
      }
    });

    CallNotificationService.onChatHistory.listen((history) {
      if (mounted && _messages.isEmpty) {
        setState(() {
          _messages.clear();
          for (var item in history) {
            _messages.add(ChatMessageModel.fromJson(item));
          }
        });
        _scrollToBottom();
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage({String? fileUrl, String? fileType}) {
    final text = _textController.text.trim();
    if (text.isEmpty && fileUrl == null) return;

    CallNotificationService.socket?.emit("chat_message", {
      'doctorId': _doctorId,
      'enrolleeId': _enrolleeId,
      'appointmentId': widget.appointment.id,
      'content': text,
      'fileUrl': fileUrl,
      'fileType': fileType,
    });

    _textController.clear();
    setState(() => _isComposing = false);
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  Future<void> _pickAndUploadImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 75);
    if (picked == null) return;

    setState(() => _isUploading = true);
    try {
      final client = ref.read(apiClientProvider);
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          picked.path,
          filename: picked.name,
        ),
      });

      final res = await client.postFormData(
        '/telemedicine/chat/upload',
        body: formData,
      );
      final fileUrl = res.data['data']['fileUrl'] as String;

      _sendMessage(fileUrl: fileUrl, fileType: 'IMAGE');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload image. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showAttachmentPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1F2C34),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPickerAction(
                icon: Icons.camera_alt,
                label: 'Camera',
                color: Colors.pinkAccent,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(ImageSource.camera);
                },
              ),
              _buildPickerAction(
                icon: Icons.image,
                label: 'Gallery',
                color: Colors.purpleAccent,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(ImageSource.gallery);
                },
              ),
              _buildPickerAction(
                icon: Icons.note_alt,
                label: 'Prescription',
                color: Colors.tealAccent,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPickerAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withValues(alpha: 0.2),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _startCall({required bool isVideo}) {
    final vm = ref.read(telemedicineViewModelProvider);
    vm.startCallRing(widget.appointment.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConnectedCallScreen(
          viewModel: vm,
          isVideo: isVideo,
          isDoctor: widget.isDoctor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final peerName = widget.isDoctor
        ? (widget.appointment.patient?.fullName ?? 'Patient')
        : (widget.appointment.doctor?.fullName ?? 'Doctor');

    return Scaffold(
      backgroundColor: const Color(0xFF0B141B), // WhatsApp dark background
      appBar: AppBar(
        backgroundColor: const Color(0xFF1F2C34),
        elevation: 1,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: Colors.blueAccent.withValues(alpha: 0.3),
              child: const Icon(Icons.person, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const Text(
                    'online • consultation chat',
                    style: TextStyle(fontSize: 11, color: Color(0xFF25D366)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam, color: Colors.white),
            onPressed: () => _startCall(isVideo: true),
          ),
          IconButton(
            icon: const Icon(Icons.call, color: Colors.white),
            onPressed: () => _startCall(isVideo: false),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (_isUploading)
            const LinearProgressIndicator(
              color: Color(0xFF00A884),
              minHeight: 3,
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? Center(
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
                        '🔒 Messages and prescriptions are securely saved for your consultation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFFFD279),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMe = widget.isDoctor
                          ? msg.isDoctor
                          : msg.isEnrollee;

                      return _ChatBubble(message: msg, isMe: isMe);
                    },
                  ),
          ),

          // WhatsApp Bottom Input Bar
          Container(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
            color: Colors.transparent,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F2C34),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 12),
                        IconButton(
                          icon: const Icon(
                            Icons.camera_alt_outlined,
                            color: Colors.grey,
                            size: 22,
                          ),
                          onPressed: () =>
                              _pickAndUploadImage(ImageSource.camera),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Message or prescription...',
                              hintStyle: TextStyle(
                                color: Colors.grey,
                                fontSize: 15,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                            onChanged: (val) {
                              setState(
                                () => _isComposing = val.trim().isNotEmpty,
                              );
                            },
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.attach_file,
                            color: Colors.grey,
                            size: 22,
                          ),
                          onPressed: _showAttachmentPicker,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF00A884), // WhatsApp Green
                  child: IconButton(
                    icon: Icon(
                      _isComposing ? Icons.send : Icons.mic,
                      color: Colors.white,
                      size: 19,
                    ),
                    onPressed: () => _sendMessage(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isMe;

  const _ChatBubble({required this.message, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final timeStr =
        "${message.sentAt.hour.toString().padLeft(2, '0')}:${message.sentAt.minute.toString().padLeft(2, '0')}";

    // Handle JSON payload with image attachment
    String displayText = message.content;
    String? fileUrl = message.fileUrl;

    if (displayText.startsWith('{') && displayText.endsWith('}')) {
      try {
        final decoded = jsonDecode(displayText);
        if (decoded is Map<String, dynamic>) {
          displayText = decoded['text']?.toString() ?? '';
          fileUrl = decoded['fileUrl']?.toString() ?? fileUrl;
        }
      } catch (_) {}
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF005C4B) : const Color(0xFF1F2C34),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isMe ? 12 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 12),
          ),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 1)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fileUrl != null && fileUrl.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    fileUrl,
                    loadingBuilder: (_, child, prog) => prog == null
                        ? child
                        : const Center(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(),
                            ),
                          ),
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      size: 45,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
            if (displayText.isNotEmpty)
              Text(
                displayText,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  timeStr,
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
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
  }
}
