import 'dart:convert';

import '../../presentation/widgets/attachments.dart' show fullFileUrl;

class ChatMessageModel {
  final String id;
  final String? doctorId;
  final String? enrolleeId;
  final String senderType; // "DOCTOR" | "ENROLLEE"
  final String content;
  final String? fileUrl;
  final String? fileType; // "IMAGE" | "FILE"
  final String? fileName;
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
    this.fileName,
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
    final lower = url.split('?').first.toLowerCase();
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
    String? fName;

    // Check if content is a JSON payload with an attachment
    if (text.startsWith('{') && text.endsWith('}')) {
      try {
        final decoded = jsonDecode(text) as Map<String, dynamic>;
        text = decoded['text']?.toString() ?? '';
        fUrl = decoded['fileUrl']?.toString();
        fType = decoded['fileType']?.toString();
        fName = decoded['fileName']?.toString();
      } catch (_) {}
    }

    return ChatMessageModel(
      id: json['id']?.toString() ?? '',
      doctorId: json['doctorId']?.toString(),
      enrolleeId: json['enrolleeId']?.toString(),
      senderType: (json['senderType']?.toString() ?? 'ENROLLEE').toUpperCase(),
      content: text,
      fileUrl: fullFileUrl(fUrl ?? json['fileUrl']?.toString()),
      fileType: fType ?? json['fileType']?.toString(),
      fileName: fName,
      sentAt: parsedDate,
      readAt: json['readAt'] != null
          ? DateTime.tryParse(json['readAt'].toString())
          : null,
    );
  }
}
