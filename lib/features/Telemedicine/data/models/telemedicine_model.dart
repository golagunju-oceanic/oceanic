import 'dart:convert';
import 'prescription_model.dart';

// ============================================================================
// DOCTOR MODEL (Matches GET /api/telemedicine/doctors)
// ============================================================================
class DoctorModel {
  final String id;
  final String doctorId; // Public doctor code e.g. DOC-001
  final String fullName;
  // final String? specialty;
  final String telemedicineStatus; // "ONLINE" | "OFFLINE"
  final bool isOnline;

  DoctorModel({
    required this.id,
    required this.doctorId,
    required this.fullName,
    // this.specialty,
    required this.telemedicineStatus,
    required this.isOnline,
  });

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    final status = (json['telemedicineStatus']?.toString() ?? 'OFFLINE')
        .toUpperCase();
    final online = json['isOnline'] == true || status == 'ONLINE';

    return DoctorModel(
      id: json['id']?.toString() ?? '',
      doctorId:
          json['doctor_id']?.toString() ?? json['doctorId']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? 'Doctor',
      // specialty: json['specialty']?.toString() ?? 'General Physician',
      telemedicineStatus: status,
      isOnline: online,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'doctor_id': doctorId,
      'fullName': fullName,
      'telemedicineStatus': telemedicineStatus,
      'isOnline': isOnline,
    };
  }
}

// ============================================================================
// 24/7 DOCTOR SLOT MODEL (Matches GET /api/telemedicine/doctors/:id/slots)
// ============================================================================
class DoctorSlotModel {
  final String startAt; // ISO-8601 UTC
  final String endAt; // ISO-8601 UTC
  final int durationMinutes;
  final String lagosTime; // e.g. "10:00"

  DoctorSlotModel({
    required this.startAt,
    required this.endAt,
    required this.durationMinutes,
    required this.lagosTime,
  });

  DateTime get startDateTime => DateTime.tryParse(startAt) ?? DateTime.now();
  DateTime get endDateTime => DateTime.tryParse(endAt) ?? DateTime.now();

  factory DoctorSlotModel.fromJson(Map<String, dynamic> json) {
    return DoctorSlotModel(
      startAt: json['startAt']?.toString() ?? '',
      endAt: json['endAt']?.toString() ?? '',
      durationMinutes: json['durationMinutes'] is int
          ? json['durationMinutes'] as int
          : int.tryParse(json['durationMinutes']?.toString() ?? '30') ?? 30,
      lagosTime: json['lagosTime']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'startAt': startAt,
      'endAt': endAt,
      'durationMinutes': durationMinutes,
      'lagosTime': lagosTime,
    };
  }
}

// ============================================================================
// DOCTOR SUMMARY
// ============================================================================
class DoctorSummary {
  final String id;
  final String? doctorCode;
  final String fullName;
  final String? specialty;

  DoctorSummary({
    required this.id,
    this.doctorCode,
    required this.fullName,
    this.specialty,
  });

  factory DoctorSummary.fromJson(Map<String, dynamic> json) {
    return DoctorSummary(
      id: json['id']?.toString() ?? '',
      doctorCode:
          json['doctor_id']?.toString() ?? json['doctorCode']?.toString(),
      fullName: json['fullName']?.toString() ?? 'Doctor',
      specialty: json['specialty']?.toString() ?? 'General Practitioner',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'doctor_id': doctorCode,
      'fullName': fullName,
      'specialty': specialty,
    };
  }
}

// ============================================================================
// PATIENT SUMMARY
// ============================================================================
class PatientSummary {
  final String id;
  final String? memberId;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String? email;
  final String? phone;
  final String? gender;
  final String? photo;

  PatientSummary({
    required this.id,
    this.memberId,
    required this.firstName,
    this.middleName,
    required this.lastName,
    this.email,
    this.phone,
    this.gender,
    this.photo,
  });

  String get fullName {
    final parts = [
      firstName,
      middleName,
      lastName,
    ].where((s) => s != null && s.trim().isNotEmpty).map((s) => s!.trim());
    return parts.isEmpty ? 'Patient' : parts.join(' ');
  }

  factory PatientSummary.fromJson(Map<String, dynamic> json) {
    return PatientSummary(
      id: json['id']?.toString() ?? '',
      memberId: json['member_id']?.toString(),
      firstName: json['first_name']?.toString() ?? '',
      middleName: json['middle_name']?.toString(),
      lastName: json['last_name']?.toString() ?? '',
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      gender: json['gender']?.toString(),
      photo: json['photo']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'member_id': memberId,
      'first_name': firstName,
      'middle_name': middleName,
      'last_name': lastName,
      'email': email,
      'phone': phone,
      'gender': gender,
      'photo': photo,
    };
  }
}

// ============================================================================
// APPOINTMENT MODEL (Matches /appointments/me and /appointments/doctor)
// ============================================================================
class AppointmentModel {
  final String id;
  final String doctorId;
  final String patientId;
  final DateTime appointmentDate;
  final int durationMinutes;
  final String type; // "AUDIO" | "CHAT". Old ones can be "VIDEO"
  final String
  status; // "PENDING" | "CONFIRMED" | "IN_PROGRESS" | "COMPLETED" | "CANCELLED" | "MISSED"
  final String? reason;
  final String? notes;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final DoctorSummary? doctor;
  final PatientSummary? patient;

  AppointmentModel({
    required this.id,
    required this.doctorId,
    required this.patientId,
    required this.appointmentDate,
    required this.durationMinutes,
    required this.type,
    required this.status,
    this.reason,
    this.notes,
    this.startedAt,
    this.completedAt,
    this.cancelledAt,
    this.doctor,
    this.patient,
  });

  bool get isVideo => type.toUpperCase() == 'VIDEO';
  bool get isAudio => type.toUpperCase() == 'AUDIO';
  bool get isChat => type.toUpperCase() == 'CHAT';

  String get typeLabel => isChat
      ? 'Chat'
      : isVideo
      ? 'Video call'
      : 'Audio call';
  bool get isConfirmed => status == 'CONFIRMED';
  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isCompleted => status == 'COMPLETED';
  bool get isCancelled => status == 'CANCELLED';

  /// Parses clinical notes JSON string if prescription was attached
  PrescriptionModel? get parsedPrescription {
    if (notes == null || notes!.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(notes!);
      if (decoded is Map<String, dynamic>) {
        return PrescriptionModel.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['appointmentDate']?.toString() ?? '');
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return AppointmentModel(
      id: json['id']?.toString() ?? '',
      doctorId: json['doctorId']?.toString() ?? '',
      patientId: json['patientId']?.toString() ?? '',
      appointmentDate: parsedDate,
      durationMinutes: json['durationMinutes'] is int
          ? json['durationMinutes'] as int
          : int.tryParse(json['durationMinutes']?.toString() ?? '30') ?? 30,
      type: (json['type']?.toString() ?? 'AUDIO').toUpperCase(),
      status: (json['status']?.toString() ?? 'CONFIRMED').toUpperCase(),
      reason: json['reason']?.toString(),
      notes: json['notes']?.toString(),
      startedAt: json['startedAt'] != null
          ? DateTime.tryParse(json['startedAt'].toString())
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(json['cancelledAt'].toString())
          : null,
      doctor: json['doctor'] != null && json['doctor'] is Map<String, dynamic>
          ? DoctorSummary.fromJson(json['doctor'] as Map<String, dynamic>)
          : null,
      patient:
          json['patient'] != null && json['patient'] is Map<String, dynamic>
          ? PatientSummary.fromJson(json['patient'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'doctorId': doctorId,
      'patientId': patientId,
      'appointmentDate': appointmentDate.toIso8601String(),
      'durationMinutes': durationMinutes,
      'type': type,
      'status': status,
      'reason': reason,
      'notes': notes,
      'startedAt': startedAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'cancelledAt': cancelledAt?.toIso8601String(),
      'doctor': doctor?.toJson(),
      'patient': patient?.toJson(),
    };
  }

  AppointmentModel copyWith({
    String? id,
    String? doctorId,
    String? patientId,
    DateTime? appointmentDate,
    int? durationMinutes,
    String? type,
    String? status,
    String? reason,
    String? notes,
    DateTime? startedAt,
    DateTime? completedAt,
    DateTime? cancelledAt,
    DoctorSummary? doctor,
    PatientSummary? patient,
  }) {
    return AppointmentModel(
      id: id ?? this.id,
      doctorId: doctorId ?? this.doctorId,
      patientId: patientId ?? this.patientId,
      appointmentDate: appointmentDate ?? this.appointmentDate,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      type: type ?? this.type,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      doctor: doctor ?? this.doctor,
      patient: patient ?? this.patient,
    );
  }
}
