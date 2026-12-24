import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_remote_data_source.dart';
import 'package:oceanic/features/Telemedicine/data/models/agora_token_response.dart';
import 'package:oceanic/features/Telemedicine/data/models/initiate_call_request.dart';
import 'package:oceanic/features/Telemedicine/data/models/prescription_model.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/domain/repository/telemedicine_booking_repository.dart';
import 'package:oceanic/features/Telemedicine/domain/repository/telemedicine_repository.dart';

class TelemedicineRepositoryImpl
    implements TelemedicineRepository, TelemedicineBookingRepository {
  final TelemedicineRemoteDataSource _remoteDataSource;

  TelemedicineRepositoryImpl(this._remoteDataSource);

  // --- Booking Operations ---

  @override
  Future<List<DoctorModel>> getAvailableDoctors() {
    return _remoteDataSource.getAvailableDoctors();
  }

  @override
  Future<List<DoctorSlotModel>> getDoctorSlots(String doctorId, String date) {
    return _remoteDataSource.getDoctorSlots(doctorId, date);
  }

  @override
  Future<AppointmentModel> bookAppointment(BookAppointmentRequest request) {
    return _remoteDataSource.bookAppointment(request);
  }

  @override
  Future<List<AppointmentModel>> getAppointments({required bool isDoctor}) {
    return isDoctor
        ? _remoteDataSource.getDoctorAppointments()
        : _remoteDataSource.getMyAppointments();
  }

  // --- Consultation & Call Operations ---

  @override
  Future<AgoraTokenResponse> getAgoraToken(String appointmentId) {
    return _remoteDataSource.getAgoraToken(appointmentId);
  }

  @override
  Future<PrescriptionModel> savePrescription({
    required String appointmentId,
    required String diagnosis,
    String? clinicalNotes,
    required List<PrescriptionItemModel> items,
  }) {
    return _remoteDataSource.savePrescription(
      appointmentId: appointmentId,
      diagnosis: diagnosis,
      clinicalNotes: clinicalNotes,
      items: items,
    );
  }

  @override
  Future<PrescriptionModel> getPrescription(String appointmentId) {
    return _remoteDataSource.fetchPrescription(appointmentId);
  }
}
