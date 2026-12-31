// Request to book a 15-minute slot
class BookAppointmentRequest {
  final String doctorId;
  final String startAt; // ISO-8601 UTC
  final String type; // "AUDIO" | "CHAT"
  final String? reason;
  final Map<String, String> address;

  BookAppointmentRequest({
    required this.doctorId,
    required this.startAt,
    required this.type,
    required this.address,
    this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      'address': address,
      'doctorId': doctorId,
      'startAt': startAt,
      'type': type,
      if (reason != null && reason!.trim().isNotEmpty) 'reason': reason!.trim(),
    };
  }
}

// Model for TelemedicineCall database record
class CallSessionModel {
  final String id;
  final String appointmentId;
  final String doctorId;
  final String patientId;
  final String status; // "RINGING" | "ACCEPTED" | "DECLINED" | "MISSED" | "ENDED"
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? acceptedAt;
  final DateTime? endedAt;

  CallSessionModel({
    required this.id,
    required this.appointmentId,
    required this.doctorId,
    required this.patientId,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.acceptedAt,
    this.endedAt,
  });

  bool get isRinging => status == 'RINGING';
  bool get isAccepted => status == 'ACCEPTED';
  bool get isEnded => status == 'ENDED' || status == 'DECLINED' || status == 'MISSED';

  factory CallSessionModel.fromJson(Map<String, dynamic> json) {
    return CallSessionModel(
      id: json['id']?.toString() ?? '',
      appointmentId: json['appointmentId']?.toString() ?? '',
      doctorId: json['doctorId']?.toString() ?? '',
      patientId: json['patientId']?.toString() ?? '',
      status: (json['status']?.toString() ?? 'RINGING').toUpperCase(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ?? DateTime.now(),
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'].toString())
          : null,
      endedAt: json['endedAt'] != null
          ? DateTime.tryParse(json['endedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'appointmentId': appointmentId,
      'doctorId': doctorId,
      'patientId': patientId,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'acceptedAt': acceptedAt?.toIso8601String(),
      'endedAt': endedAt?.toIso8601String(),
    };
  }
}
