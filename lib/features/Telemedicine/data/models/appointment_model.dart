class AppointmentModel {
  final String id;
  final String doctorId;
  final String patientId;
  final DateTime appointmentDate;
  final int durationMinutes;
  final String type; // "VIDEO" | "AUDIO"
  final String status; // "PENDING" | "CONFIRMED" | "IN_PROGRESS" | "COMPLETED"
  final String? doctorName;
  final String? specialty;
  final String? patientName;

  AppointmentModel({
    required this.id,
    required this.doctorId,
    required this.patientId,
    required this.appointmentDate,
    required this.durationMinutes,
    required this.type,
    required this.status,
    this.doctorName,
    this.specialty,
    this.patientName,
  });

  factory AppointmentModel.fromJson(Map<String, dynamic> json) {
    final doctor = json['doctor'] as Map<String, dynamic>?;
    final patient = json['patient'] as Map<String, dynamic>?;

    String? pName;
    if (patient != null) {
      final first = patient['first_name'] ?? '';
      final last = patient['last_name'] ?? '';
      pName = '$first $last'.trim();
    }

    return AppointmentModel(
      id: json['id'] as String,
      doctorId: json['doctorId'] as String,
      patientId: json['patientId']?.toString() ?? '',
      appointmentDate: DateTime.parse(json['appointmentDate'] as String),
      durationMinutes: json['durationMinutes'] as int? ?? 30,
      type: json['type'] as String? ?? 'VIDEO',
      status: json['status'] as String? ?? 'CONFIRMED',
      doctorName: doctor?['fullName'] as String?,
      specialty: doctor?['specialty'] as String?,
      patientName: pName,
    );
  }
}
