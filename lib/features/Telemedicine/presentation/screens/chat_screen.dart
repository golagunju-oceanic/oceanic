import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/chat_message_model.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final AppointmentModel? appointment;
  final String? doctorId;
  final String? enrolleeId;
  final String? peerName;
  final String? appointmentId;
  final bool isDoctor;

  const ChatScreen({
    super.key,
    this.appointment,
    this.doctorId,
    this.enrolleeId,
    this.peerName,
    this.appointmentId,
    required this.isDoctor,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessageModel> _messages = [];

  StreamSubscription? _newMessageSub;
  StreamSubscription? _historySub;

  bool _isComposing = false;
  bool _isUploading = false;
  bool _isLoading = true;

  // Safe parameter resolution (works with AppointmentModel or standalone IDs)
  String get _doctorId => widget.doctorId ?? widget.appointment?.doctorId ?? '';

  String get _enrolleeId =>
      widget.enrolleeId ??
      widget.appointment?.patient?.memberId ??
      widget.appointment?.patientId ??
      '';

  String get _appointmentId =>
      widget.appointmentId ?? widget.appointment?.id ?? '';

  String get _peerName =>
      widget.peerName ??
      (widget.isDoctor
          ? (widget.appointment?.patient?.fullName ?? 'Patient')
          : (widget.appointment?.doctor?.fullName ?? 'Doctor'));

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  @override
  void dispose() {
    _newMessageSub?.cancel();
    _historySub?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    // 1. Join consultation room if tied to an appointment
    if (_appointmentId.isNotEmpty) {
      CallNotificationService.joinConsultationRoom(_appointmentId);
    }
    // 2. Join direct peer chat room (works without an active call)
    if (_doctorId.isNotEmpty && _enrolleeId.isNotEmpty) {
      CallNotificationService.socket?.emit("join_direct_chat", {
        'doctorId': _doctorId,
        'enrolleeId': _enrolleeId,
      });
    }

    // 3. Fetch persistent history via REST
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
      // Fallback: Request history via Socket
      CallNotificationService.socket?.emit("load_chat_history", {
        if (_appointmentId.isNotEmpty) 'appointmentId': _appointmentId,
        'doctorId': _doctorId,
        'enrolleeId': _enrolleeId,
      });
      if (mounted) setState(() => _isLoading = false);
    }

    // 4. Listen for real-time incoming messages (with duplicate prevention)
    _newMessageSub = CallNotificationService.onNewChatMessage.listen((data) {
      final msg = ChatMessageModel.fromJson(data);
      if (!mounted) return;

      final alreadyExists =
          msg.id.isNotEmpty && _messages.any((m) => m.id == msg.id);
      if (!alreadyExists) {
        setState(() => _messages.add(msg));
        _scrollToBottom();
      }
    });

    _historySub = CallNotificationService.onChatHistory.listen((history) {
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
    final senderRole = widget.isDoctor ? 'DOCTOR' : 'ENROLLEE';
    CallNotificationService.socket?.emit("chat_message", {
      'doctorId': _doctorId,
      'enrolleeId': _enrolleeId,
      if (_appointmentId.isNotEmpty) 'appointmentId': _appointmentId,
      'content': text,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'senderRole': senderRole,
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1F2C34) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 24.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildPickerAction(
                icon: Icons.camera_alt_rounded,
                label: 'Camera',
                color: Colors.pinkAccent,
                isDark: isDark,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(ImageSource.camera);
                },
              ),
              _buildPickerAction(
                icon: Icons.image_rounded,
                label: 'Gallery',
                color: Colors.purpleAccent,
                isDark: isDark,
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadImage(ImageSource.gallery);
                },
              ),
              _buildPickerAction(
                icon: Icons.note_alt_rounded,
                label: 'Prescription',
                color: const Color(0xFF00A884),
                isDark: isDark,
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
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.all(8.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 26.r,
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(icon, color: color, size: 26.r),
            ),
            SizedBox(height: 8.h),
            Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black87,
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // void _startCall({required bool isVideo}) {
  //   if (_appointmentId.isEmpty) {
  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text('Please schedule an appointment to start a call.'),
  //       ),
  //     );
  //     return;
  //   }

  //   final vm = ref.read(telemedicineViewModelProvider);
  //   vm.startCallRing(_appointmentId);

  //   Navigator.push(
  //     context,
  //     MaterialPageRoute(
  //       builder: (_) => ConnectedCallScreen(
  //         viewModel: vm,
  //         isVideo: isVideo,
  //         isDoctor: widget.isDoctor,
  //       ),
  //     ),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0B141B)
          : const Color(0xFFECE5DD),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1F2C34) : scheme.primary,
        elevation: 1,
        titleSpacing: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white, size: 22.r),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18.r,
              backgroundColor: Colors.white24,
              child: Icon(Icons.person, color: Colors.white, size: 20.r),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'online • consultation chat',
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: isDark
                          ? const Color(0xFF25D366)
                          : Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      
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
                ? Center(
                    child: CircularProgressIndicator(color: scheme.primary),
                  )
                : _messages.isEmpty
                ? Center(
                    child: Container(
                      margin: EdgeInsets.symmetric(horizontal: 24.w),
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF182229)
                            : Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12.r),
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 4),
                        ],
                      ),
                      child: Text(
                        '🔒 Messages and prescriptions are securely saved for your consultation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? const Color(0xFFFFD279)
                              : Colors.black87,
                          fontSize: 11.5.sp,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMe = widget.isDoctor
                          ? msg.isDoctor
                          : msg.isEnrollee;

                      return _ChatBubble(
                        message: msg,
                        isMe: isMe,
                        isDark: isDark,
                      );
                    },
                  ),
          ),

          // WhatsApp Bottom Input Bar
          SafeArea(
            top: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(8.w, 6.h, 8.w, 10.h),
              color: Colors.transparent,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1F2C34) : Colors.white,
                        borderRadius: BorderRadius.circular(25.r),
                        boxShadow: const [
                          BoxShadow(color: Colors.black12, blurRadius: 2),
                        ],
                      ),
                      child: Row(
                        children: [
                          SizedBox(width: 4.w),
                          IconButton(
                            icon: Icon(
                              Icons.camera_alt_outlined,
                              color: Colors.grey,
                              size: 21.r,
                            ),
                            onPressed: () =>
                                _pickAndUploadImage(ImageSource.camera),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: 14.sp,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Message or prescription...',
                                hintStyle: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13.5.sp,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10.h,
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
                            icon: Icon(
                              Icons.attach_file,
                              color: Colors.grey,
                              size: 21.r,
                            ),
                            onPressed: _showAttachmentPicker,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 6.w),
                  CircleAvatar(
                    radius: 21.r,
                    backgroundColor: const Color(0xFF00A884),
                    child: IconButton(
                      icon: Icon(
                        _isComposing ? Icons.send : Icons.mic,
                        color: Colors.white,
                        size: 18.r,
                      ),
                      onPressed: () => _sendMessage(),
                    ),
                  ),
                ],
              ),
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
  final bool isDark;

  const _ChatBubble({
    required this.message,
    required this.isMe,
    required this.isDark,
  });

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

    final bubbleColor = isMe
        ? (isDark ? const Color(0xFF005C4B) : const Color(0xFFE7FFDB))
        : (isDark ? const Color(0xFF1F2C34) : Colors.white);

    final textColor = isDark ? Colors.white : Colors.black87;
    final timeColor = isDark ? Colors.white54 : Colors.black45;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 3.h),
        padding: EdgeInsets.all(8.r),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(12.r),
            topRight: Radius.circular(12.r),
            bottomLeft: Radius.circular(isMe ? 12.r : 0),
            bottomRight: Radius.circular(isMe ? 0 : 12.r),
          ),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 1)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fileUrl != null && fileUrl.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: 6.h),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(
                    fileUrl,
                    loadingBuilder: (_, child, prog) => prog == null
                        ? child
                        : Center(
                            child: Padding(
                              padding: EdgeInsets.all(12.r),
                              child: const CircularProgressIndicator(),
                            ),
                          ),
                    errorBuilder: (_, __, ___) =>
                        Icon(Icons.broken_image, size: 42.r, color: timeColor),
                  ),
                ),
              ),
            if (displayText.isNotEmpty)
              Text(
                displayText,
                style: TextStyle(color: textColor, fontSize: 14.sp),
              ),
            SizedBox(height: 2.h),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  timeStr,
                  style: TextStyle(color: timeColor, fontSize: 10.sp),
                ),
                if (isMe) ...[
                  SizedBox(width: 4.w),
                  Icon(
                    Icons.done_all,
                    color: const Color(0xFF53BDEB),
                    size: 14.r,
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
