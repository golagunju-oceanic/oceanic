import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/doctor/data/model/doctor_model.dart';
import 'package:oceanic/features/doctor/domain/repositories/doctor_repository.dart';

class DoctorUseCase {
  final DoctorRepository _repository;

  DoctorUseCase(this._repository);

  Future<List<DoctorPatientModel>> getPatients() => _repository.getPatients();
  Future<DoctorProfileModel> getProfile() => _repository.getProfile();
  Future<DoctorDashboardModel> getDashboard() => _repository.getDashboard();
  Future<List<AppointmentModel>> getTodayAppointments() =>
      _repository.getTodayAppointments();
  Future<List<AppointmentModel>> getUpcomingAppointments() =>
      _repository.getUpcomingAppointments();
  Future<void> updateStatus(String status) =>
      _repository.updateTelemedicineStatus(status);
  Future<void> completeAppointment(String appointmentId) =>
      _repository.completeAppointment(appointmentId);
}
