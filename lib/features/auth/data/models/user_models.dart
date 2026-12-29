import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_config.dart';
import 'plan_model.dart';

class UserModel {
  final String id;
  final String role;
  final String? memberId;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String? phoneNumber;
  final String? profilePicture;
  final String? verifyUrl;
  final bool isDoctorUser;

  /// A doctor still using the temporary password from the admin dashboard.
  final bool mustChangePassword;
  final PlanModel? plan;

  // Doctor fields
  final String? doctorId;
  final String? fullName;
  final String? specialty;

  const UserModel({
    required this.id,
    required this.role,
    this.memberId,
    this.firstName,
    this.lastName,
    this.email,
    this.phoneNumber,
    this.profilePicture,
    this.verifyUrl,
    this.isDoctorUser = false,
    this.mustChangePassword = false,
    this.plan,
    this.doctorId,
    this.fullName,
    this.specialty,
  });

  bool get isDoctor => role.toLowerCase() == "doctor" || isDoctorUser;
  bool get isMember => !isDoctor;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Extract plan directly from json['plan']
    final planData = json['plan'];
    PlanModel? parsedPlan;
    if (planData is Map) {
      try {
        parsedPlan = PlanModel.fromJson(Map<String, dynamic>.from(planData));
      } catch (_) {}
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      role:
          json['role']?.toString() ??
          (json['isDoctor'] == true ? 'doctor' : 'member'),
      memberId: json['memberId']?.toString(),
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      email: json['email']?.toString(),
      phoneNumber: json['phoneNumber']?.toString(),
      profilePicture: json['profilePicture']?.toString(),
      verifyUrl:
          json['verifyUrl']?.toString() ?? json['verify_url']?.toString(),
      isDoctorUser: json['isDoctor'] == true,
      mustChangePassword: json['mustChangePassword'] == true,
      plan: parsedPlan,

      // Doctor fields (if present)
      doctorId: json['doctorId']?.toString() ?? json['doctor_id']?.toString(),
      fullName: json['fullName']?.toString(),
      specialty: json['specialty']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'role': role,
      'memberId': memberId,
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'phoneNumber': phoneNumber,
      'profilePicture': profilePicture,
      'verifyUrl': verifyUrl,
      'isDoctor': isDoctorUser,
      'mustChangePassword': mustChangePassword,
      'plan': plan?.toJson(),
      'doctorId': doctorId,
      'fullName': fullName,
      'specialty': specialty,
    };
  }

  /// ✅ Constructs the full loadable media URL from the relative profilePicture path
  String? get fullProfilePictureUrl {
    if (profilePicture == null || profilePicture!.trim().isEmpty) return null;
    final clean = profilePicture!.trim();

    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }

    final path = clean.startsWith('/') ? clean.substring(1) : clean;
    return '$mediaBaseUrl/$path';
  }

  String get displayName {
    if (isDoctor) return fullName ?? 'Doctor';
    final name = [
      firstName,
      lastName,
    ].whereType<String>().where((n) => n.trim().isNotEmpty).join(' ');
    return name.isNotEmpty ? name : 'Member';
  }

  String get planName => plan?.name ?? '';

  bool get hasProfilePicture => fullProfilePictureUrl != null;
}
