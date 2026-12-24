// import 'package:oceanic/features/Telemedicine/data/models/agora_token_response.dart';

// import '../../domain/repository/telemedicine_repository.dart';
// import '../datasource/telemedicine_remote_data_source.dart';
// import '../models/appointment_model.dart';

// class TelemedicineRepositoryImpl implements TelemedicineRepository {
//   final TelemedicineRemoteDataSource _remoteDataSource;

//   TelemedicineRepositoryImpl(this._remoteDataSource);

//   @override
//   Future<List<Map<String, dynamic>>> getDoctors() =>
//       _remoteDataSource.getAvailableDoctors();

//   @override
//   Future<List<Map<String, dynamic>>> getDoctorSlots(String doctorId, String date) =>
//       _remoteDataSource.getDoctorSlots(doctorId, date);

//   @override
//   Future<AppointmentModel> bookAppointment({
//     required String doctorId,
//     required String startAt,
//     required String type,
//     String? reason,
//   }) =>
//       _remoteDataSource.bookAppointment(
//         doctorId: doctorId,
//         startAt: startAt,
//         type: type,
//         reason: reason,
//       );

//   @override
//   Future<List<AppointmentModel>> getAppointments({required bool isDoctor}) {
//     return isDoctor
//         ? _remoteDataSource.getDoctorAppointments()
//         : _remoteDataSource.getMyAppointments();
//   }

//   @override
//   Future<AgoraTokenModel> getAgoraToken(String appointmentId) =>
//       _remoteDataSource.getAgoraToken(appointmentId);

//   @override
//   Future<void> submitPrescription({
//     required String appointmentId,
//     required String diagnosis,
//     String? clinicalNotes,
//     required List<Map<String, dynamic>> prescriptions,
//   }) =>
//       _remoteDataSource.savePrescription(
//         appointmentId: appointmentId,
//         diagnosis: diagnosis,
//         clinicalNotes: clinicalNotes,
//         prescriptions: prescriptions,
//       );
// }