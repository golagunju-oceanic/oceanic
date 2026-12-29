import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/doctor/data/datasource/doctor_remote_datasource.dart';
import 'package:oceanic/features/doctor/data/model/doctor_model.dart';
import 'package:oceanic/features/doctor/domain/repositories/doctor_repository.dart';


class DoctorRepositoryImpl implements DoctorRepository {
  final DoctorRemoteDataSource _remote;

  DoctorRepositoryImpl(this._remote);

  @override
  Future<DoctorProfileModel> getProfile() => _remote.getProfile();

  @override
  Future<List<DoctorPatientModel>> getPatients() => _remote.getPatients();

  @override
  Future<DoctorDashboardModel> getDashboard() => _remote.getDashboard();

  @override
  Future<List<AppointmentModel>> getTodayAppointments() => _remote.getTodayAppointments();

  @override
  Future<List<AppointmentModel>> getUpcomingAppointments() => _remote.getUpcomingAppointments();

  @override
  Future<void> updateTelemedicineStatus(String status) => _remote.updateTelemedicineStatus(status);

  @override
  Future<void> completeAppointment(String appointmentId) => _remote.completeAppointment(appointmentId);
}