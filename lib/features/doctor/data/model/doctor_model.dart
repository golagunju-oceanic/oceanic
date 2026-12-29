import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';

// ============================================================================
// DOCTOR PROFILE MODEL (Matches GET /doctor/me)
// ============================================================================
class DoctorProfileModel {
  final String id;
  final String doctorId;
  final String fullName;
  final String email;
  final String? specialty;
  final bool isActive;
  final String telemedicineStatus; // "ONLINE" | "OFFLINE"
  final bool mustChangePassword;

  DoctorProfileModel({
    required this.id,
    required this.doctorId,
    required this.fullName,
    required this.email,
    this.specialty,
    required this.isActive,
    required this.telemedicineStatus,
    required this.mustChangePassword,
  });

  bool get isOnline => telemedicineStatus.toUpperCase() == 'ONLINE';

  factory DoctorProfileModel.fromJson(Map<String, dynamic> json) {
    return DoctorProfileModel(
      id: json['id']?.toString() ?? '',
      doctorId: json['doctor_id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? 'Doctor',
      email: json['email']?.toString() ?? '',
      specialty: json['specialty']?.toString() ?? 'General Practitioner',
      isActive: json['isActive'] == true,
      telemedicineStatus: (json['telemedicineStatus']?.toString() ?? 'OFFLINE')
          .toUpperCase(),
      mustChangePassword: json['must_change_password'] == true,
    );
  }
}

// ============================================================================
// DOCTOR DASHBOARD STATS MODEL
// ============================================================================
class DoctorStatsModel {
  final int totalAppointments;
  final int todayAppointments;
  final int upcomingAppointments;
  final int totalPatients;
  final int pendingAppointments;
  final int confirmedAppointments;
  final int inProgressAppointments;
  final int completedAppointments;
  final int cancelledAppointments;

  DoctorStatsModel({
    required this.totalAppointments,
    required this.todayAppointments,
    required this.upcomingAppointments,
    required this.totalPatients,
    required this.pendingAppointments,
    required this.confirmedAppointments,
    required this.inProgressAppointments,
    required this.completedAppointments,
    required this.cancelledAppointments,
  });

  factory DoctorStatsModel.fromJson(Map<String, dynamic> json) {
    int parse(dynamic val) =>
        val is int ? val : int.tryParse(val?.toString() ?? '0') ?? 0;
    return DoctorStatsModel(
      totalAppointments: parse(json['totalAppointments']),
      todayAppointments: parse(json['todayAppointments']),
      upcomingAppointments: parse(json['upcomingAppointments']),
      totalPatients: parse(json['totalPatients']),
      pendingAppointments: parse(json['pendingAppointments']),
      confirmedAppointments: parse(json['confirmedAppointments']),
      inProgressAppointments: parse(json['inProgressAppointments']),
      completedAppointments: parse(json['completedAppointments']),
      cancelledAppointments: parse(json['cancelledAppointments']),
    );
  }
}

// ============================================================================
// DOCTOR DASHBOARD COMPLETE MODEL (Matches GET /doctor/dashboard)
// ============================================================================
class DoctorDashboardModel {
  final DoctorProfileModel doctor;
  final DoctorStatsModel stats;
  final List<AppointmentModel> todayAppointments;
  final List<AppointmentModel> upcomingAppointments;

  DoctorDashboardModel({
    required this.doctor,
    required this.stats,
    required this.todayAppointments,
    required this.upcomingAppointments,
  });

  factory DoctorDashboardModel.fromJson(Map<String, dynamic> json) {
    final docMap = json['doctor'] as Map<String, dynamic>? ?? {};
    final statsMap = json['stats'] as Map<String, dynamic>? ?? {};
    final todayList = json['appointments'] as List<dynamic>? ?? [];
    final upcomingList = json['upcomingAppointments'] as List<dynamic>? ?? [];

    return DoctorDashboardModel(
      doctor: DoctorProfileModel.fromJson(docMap),
      stats: DoctorStatsModel.fromJson(statsMap),
      todayAppointments: todayList
          .whereType<Map<String, dynamic>>()
          .map((e) => AppointmentModel.fromJson(e))
          .toList(),
      upcomingAppointments: upcomingList
          .whereType<Map<String, dynamic>>()
          .map((e) => AppointmentModel.fromJson(e))
          .toList(),
    );
  }
}

// ============================================================================
// DOCTOR PATIENT MODEL (Matches GET /api/doctor/patients)
// ============================================================================
class DoctorPatientModel {
  final String id;
  final String memberId;
  final String firstName;
  final String? middleName;
  final String lastName;
  final String? gender;
  final String? email;
  final String? phone;
  final String? photo;
  final String? latestAppointmentId;
  final String? latestAppointmentDate;
  final String? latestAppointmentType;

  DoctorPatientModel({
    required this.id,
    required this.memberId,
    required this.firstName,
    this.middleName,
    required this.lastName,
    this.gender,
    this.email,
    this.phone,
    this.photo,
    this.latestAppointmentId,
    this.latestAppointmentDate,
    this.latestAppointmentType,
  });

  String get fullName {
    final parts = [firstName, middleName, lastName]
        .where((s) => s != null && s.trim().isNotEmpty)
        .map((s) => s!.trim());
    return parts.isEmpty ? 'Patient' : parts.join(' ');
  }

  factory DoctorPatientModel.fromJson(Map<String, dynamic> json) {
    final latestApt = json['latestAppointment'] as Map<String, dynamic>?;

    return DoctorPatientModel(
      id: json['id']?.toString() ?? '',
      memberId: json['member_id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      middleName: json['middle_name']?.toString(),
      lastName: json['last_name']?.toString() ?? '',
      gender: json['gender']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      photo: json['photo']?.toString(),
      latestAppointmentId: latestApt?['id']?.toString(),
      latestAppointmentDate: latestApt?['appointmentDate']?.toString(),
      latestAppointmentType: latestApt?['type']?.toString(),
    );
  }
}