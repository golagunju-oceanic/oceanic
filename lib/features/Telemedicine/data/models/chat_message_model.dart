import 'dart:convert';

class ChatMessageModel {
  final String id;
  final String? doctorId;
  final String? enrolleeId;
  final String senderType; // "DOCTOR" | "ENROLLEE"
  final String content;
  final String? fileUrl;
  final String? fileType; // "IMAGE" | "FILE"
  final DateTime sentAt;
  final DateTime? readAt;

  ChatMessageModel({
    required this.id,
    this.doctorId,
    this.enrolleeId,
    required this.senderType,
    required this.content,
    this.fileUrl,
    this.fileType,
    required this.sentAt,
    this.readAt,
  });

  bool get isDoctor => senderType.toUpperCase() == 'DOCTOR';
  bool get isEnrollee => senderType.toUpperCase() == 'ENROLLEE';
  bool get hasAttachment => fileUrl != null && fileUrl!.isNotEmpty;

  bool get isImage =>
      fileType?.toUpperCase() == 'IMAGE' ||
      (fileUrl != null && _isImageUrl(fileUrl!));

  static bool _isImageUrl(String url) {
    final lower = url.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
  }

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['sentAt']?.toString() ?? '');
    } catch (_) {
      parsedDate = DateTime.now();
    }

    String text = json['content']?.toString() ?? '';
    String? fUrl;
    String? fType;

    // Check if content is a JSON payload with an attachment
    if (text.startsWith('{') && text.endsWith('}')) {
      try {
        final decoded = jsonDecode(text) as Map<String, dynamic>;
        text = decoded['text']?.toString() ?? '';
        fUrl = decoded['fileUrl']?.toString();
        fType = decoded['fileType']?.toString();
      } catch (_) {}
    }

    return ChatMessageModel(
      id: json['id']?.toString() ?? '',
      doctorId: json['doctorId']?.toString(),
      enrolleeId: json['enrolleeId']?.toString(),
      senderType: (json['senderType']?.toString() ?? 'ENROLLEE').toUpperCase(),
      content: text,
      fileUrl: fUrl ?? json['fileUrl']?.toString(),
      fileType: fType ?? json['fileType']?.toString(),
      sentAt: parsedDate,
      readAt: json['readAt'] != null
          ? DateTime.tryParse(json['readAt'].toString())
          : null,
    );
  }
}
