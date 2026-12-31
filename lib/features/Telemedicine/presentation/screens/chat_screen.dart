import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/chat_message_model.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/attachments.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/consultation_files.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/e_prescription_button.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/e_prescription_view.dart';

/// Messages between one doctor and one enrollee.
///
/// Writing is only possible during a booked chat consultation, for its 15
/// minutes, or during a call. The server decides. At any other time this
/// screen is a history to read.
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
  static const _green = Color(0xFF00A884);

  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessageModel> _messages = [];
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool _isLoading = true;
  bool _isBusy = false;

  /// The consultation that lets both people write now, or null.
  Map<String, dynamic>? _session;
  DateTime? _endsAt;
  Timer? _clock;
  int _ticks = 0;

  String get _doctorId => widget.doctorId ?? widget.appointment?.doctorId ?? '';

  String get _enrolleeId =>
      widget.enrolleeId ??
      widget.appointment?.patient?.memberId ??
      widget.appointment?.patientId ??
      '';

  /// The open consultation, or the one this screen was opened from.
  String get _appointmentId =>
      _session?['appointmentId']?.toString() ??
      widget.appointmentId ??
      widget.appointment?.id ??
      '';

  String get _peerName =>
      widget.peerName ??
      (widget.isDoctor
          ? (widget.appointment?.patient?.fullName ?? 'Patient')
          : (widget.appointment?.doctor?.fullName ?? 'Doctor'));

  bool get _canWrite => _session != null;
  bool get _isStarted => _session?['isStarted'] == true;
  bool get _isChatConsultation => _session?['type'] == 'CHAT';

  Duration? get _timeLeft {
    final endsAt = _endsAt;
    if (endsAt == null) return null;
    final left = endsAt.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void initState() {
    super.initState();
    _listen();
    _join();
    unawaited(_loadHistory());
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _clock?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ===========================================================================
  // OPEN OR CLOSED
  // ===========================================================================

  /// When a doctor joins an open chat consultation, its 15 minutes begin.
  void _join() {
    CallNotificationService.joinDirectChat(
      doctorId: _doctorId,
      enrolleeId: _enrolleeId,
    );
  }

  void _listen() {
    _subscriptions.addAll([
      CallNotificationService.onChatJoined.listen((event) {
        if (!_isThisChat(event)) return;
        final session = event['session'];
        _setSession(session is Map ? Map<String, dynamic>.from(session) : null);
      }),
      CallNotificationService.onChatStarted.listen((_) => _refresh()),
      CallNotificationService.onChatClosed.listen((event) {
        if (event['appointmentId']?.toString() == _appointmentId) {
          _setSession(null);
        }
      }),
      CallNotificationService.onChatEndingSoon.listen((event) {
        if (event['appointmentId']?.toString() != _appointmentId) return;
        _say(event['message']?.toString() ?? 'This chat will close soon');
      }),
      CallNotificationService.onNewChatMessage.listen((data) {
        // A phone can hear other chats too. Never show their messages here.
        if (_isThisChat(data)) _add(ChatMessageModel.fromJson(data));
      }),
      // Sent again after the connection drops, with anything that was missed.
      CallNotificationService.onChatHistory.listen((history) {
        for (final item in history) {
          final data = Map<String, dynamic>.from(item as Map);
          if (_isThisChat(data)) _add(ChatMessageModel.fromJson(data));
        }
      }),
    ]);
  }

  /// This person's own side is always themselves, so the other side decides.
  bool _isThisChat(Map<String, dynamic> event) => widget.isDoctor
      ? event['enrolleeId']?.toString() == _enrolleeId
      : event['doctorId']?.toString() == _doctorId;

  void _setSession(Map<String, dynamic>? session) {
    if (!mounted) return;
    final seconds = session?['remainingSeconds'];
    setState(() {
      _session = session;
      // Seconds left, not a time, because a phone's clock can be wrong.
      _endsAt = seconds is num
          ? DateTime.now().add(Duration(seconds: seconds.round()))
          : null;
    });
  }

  Future<void> _refresh() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(
            '/telemedicine/chat/session',
            queryParameters: {'doctorId': _doctorId, 'enrolleeId': _enrolleeId},
          );
      final session = response.data['data'];
      _setSession(session is Map ? Map<String, dynamic>.from(session) : null);

      // The booked time came while the doctor was already looking at this.
      if (mounted && widget.isDoctor && _isChatConsultation && !_isStarted) {
        _join();
      }
    } catch (error) {
      debugPrint('⚠️ Could not check the chat: $error');
    }
  }

  void _tick() {
    if (!mounted) return;
    _ticks++;
    if (_timeLeft == Duration.zero) {
      _setSession(null);
    } else if (!_isStarted && _ticks % 20 == 0) {
      unawaited(_refresh()); // Opens by itself when the booked time comes.
    } else if (_endsAt != null) {
      setState(() {}); // Moves the countdown.
    }
  }

  // ===========================================================================
  // MESSAGES
  // ===========================================================================

  Future<void> _loadHistory() async {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(
            '/telemedicine/chat/history',
            queryParameters: {'doctorId': _doctorId, 'enrolleeId': _enrolleeId},
          );
      for (final item in response.data['data'] as List<dynamic>? ?? []) {
        _add(ChatMessageModel.fromJson(Map<String, dynamic>.from(item as Map)));
      }
    } catch (error) {
      if (mounted) _say('Could not load the messages. ${messageOf(error)}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    unawaited(_refresh());
  }

  void _add(ChatMessageModel message) {
    if (!mounted) return;
    if (message.id.isNotEmpty && _messages.any((m) => m.id == message.id)) {
      return;
    }
    setState(() {
      _messages
        ..add(message)
        ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send({String? fileId}) async {
    final text = fileId == null ? _text.text.trim() : '';
    if (text.isEmpty && fileId == null) return;
    if (fileId == null) _text.clear();

    final error = await CallNotificationService.sendChat(
      doctorId: _doctorId,
      enrolleeId: _enrolleeId,
      content: text,
      fileId: fileId,
    );
    if (error == null || !mounted) return;

    // Gives the text back, so nothing typed is lost.
    if (text.isNotEmpty && _text.text.isEmpty) _text.text = text;
    _say(error);
    unawaited(_refresh());
  }

  Future<void> _attach() async {
    final file = await pickAttachment(context);
    if (file == null || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final saved = await uploadAttachment(
        ref.read(apiClientProvider),
        '/telemedicine/chat/upload',
        file,
        fields: {'doctorId': _doctorId, 'enrolleeId': _enrolleeId},
      );
      await _send(fileId: saved['id']?.toString());
    } catch (error) {
      if (mounted) _say(messageOf(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _endChat() async {
    final end = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('End this chat?'),
        content: const Text(
          'The consultation will be finished and the patient will not be able '
          'to write any more.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep chatting'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('End chat'),
          ),
        ],
      ),
    );
    if (end != true) return;
    final error = await CallNotificationService.endChat(_appointmentId);
    if (error != null && mounted) _say(error);
  }

  // ===========================================================================
  // SCREEN
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF0B141B)
          : const Color(0xFFECE5DD),
      appBar: AppBar(
        backgroundColor: isDark
            ? const Color(0xFF1F2C34)
            : theme.colorScheme.primary,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _peerName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            Text(
              _subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [if (_appointmentId.isNotEmpty) _menu()],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_isBusy) const LinearProgressIndicator(color: _green),
            Expanded(child: _list(isDark)),
            if (_canWrite) _input(isDark) else _closedNote(theme),
          ],
        ),
      ),
    );
  }

  String get _subtitle {
    if (!_canWrite) return 'Message history';
    final left = _timeLeft;
    if (left != null) {
      final minutes = left.inMinutes.toString().padLeft(2, '0');
      final seconds = (left.inSeconds % 60).toString().padLeft(2, '0');
      return '$minutes:$seconds left';
    }
    return widget.isDoctor ? 'Joining...' : 'Waiting for the doctor to join';
  }

  Widget _menu() {
    return PopupMenuButton<String>(
      tooltip: 'More',
      onSelected: (choice) {
        final id = _appointmentId;
        switch (choice) {
          case 'write':
            showEPrescriptionForm(context, id);
          case 'prescriptions':
            showEPrescriptions(context, id, isDoctor: widget.isDoctor);
          case 'files':
            showConsultationFiles(context, id, isDoctor: widget.isDoctor);
          case 'end':
            _endChat();
        }
      },
      itemBuilder: (_) => [
        if (widget.isDoctor)
          const PopupMenuItem(
            value: 'write',
            child: Text('Write prescription or lab test'),
          ),
        const PopupMenuItem(
          value: 'prescriptions',
          child: Text('Prescriptions and lab tests'),
        ),
        const PopupMenuItem(
          value: 'files',
          child: Text('Lab results and documents'),
        ),
        if (widget.isDoctor && _isChatConsultation && _isStarted)
          const PopupMenuItem(value: 'end', child: Text('End chat')),
      ],
    );
  }

  Widget _closedNote(ThemeData theme) {
    return Container(
      width: double.infinity,
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.all(16),
      child: Text(
        widget.isDoctor
            ? 'This chat is closed. It opens when the patient has a booked '
                  'chat consultation, or during a call.'
            : 'This chat is closed. To write to the doctor, book a chat '
                  'consultation.',
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _list(bool isDark) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_messages.isEmpty) {
      return Center(
        child: Text(
          _canWrite ? 'Say hello to start' : 'No messages yet',
          style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
        ),
      );
    }

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount: _messages.length,
      itemBuilder: (_, index) {
        final message = _messages[index];
        final at = message.sentAt.toLocal();
        final before = index == 0
            ? null
            : _messages[index - 1].sentAt.toLocal();
        final isNewDay =
            before == null || before.day != at.day || before.month != at.month;

        return Column(
          children: [
            if (isNewDay)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '${at.day}/${at.month}/${at.year}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white60 : Colors.black54,
                  ),
                ),
              ),
            _bubble(message, isDark),
          ],
        );
      },
    );
  }

  Widget _bubble(ChatMessageModel message, bool isDark) {
    final isMe = widget.isDoctor ? message.isDoctor : message.isEnrollee;
    final textColor = isDark ? Colors.white : Colors.black87;
    final at = message.sentAt.toLocal();
    final url = message.fileUrl;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isMe
              ? (isDark ? const Color(0xFF005C4B) : const Color(0xFFE7FFDB))
              : (isDark ? const Color(0xFF1F2C34) : Colors.white),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (url != null)
              AttachmentPreview(
                url: url,
                isImage: message.isImage,
                name: message.fileName,
                color: textColor,
              ),
            if (message.content.isNotEmpty)
              Text(
                message.content,
                style: TextStyle(color: textColor, fontSize: 15),
              ),
            const SizedBox(height: 2),
            Text(
              '${at.hour.toString().padLeft(2, '0')}:'
              '${at.minute.toString().padLeft(2, '0')}',
              style: TextStyle(
                color: textColor.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _input(bool isDark) {
    final fill = isDark ? const Color(0xFF1F2C34) : Colors.white;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          IconButton.filled(
            tooltip: 'Add a photo or document',
            style: IconButton.styleFrom(
              backgroundColor: fill,
              foregroundColor: _green,
            ),
            icon: const Icon(Icons.attach_file),
            onPressed: _isBusy ? null : _attach,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: _text,
              minLines: 1,
              maxLines: 5,
              maxLength: 5000,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                hintText: 'Type a message',
                counterText: '',
                filled: true,
                fillColor: fill,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            tooltip: 'Send',
            style: IconButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.send),
            onPressed: () => _send(),
          ),
        ],
      ),
    );
  }
}
