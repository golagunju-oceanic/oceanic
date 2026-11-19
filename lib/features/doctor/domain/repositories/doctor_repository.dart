import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/doctor/data/model/doctor_model.dart';

abstract class DoctorRepository {
  Future<DoctorProfileModel> getProfile();
  Future<DoctorDashboardModel> getDashboard();
  Future<List<AppointmentModel>> getTodayAppointments();
  Future<List<AppointmentModel>> getUpcomingAppointments();

  Future<List<DoctorPatientModel>> getPatients();
  Future<void> updateTelemedicineStatus(String status);
  Future<void> completeAppointment(String appointmentId);
}
