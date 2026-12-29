import '../../data/models/initiate_call_request.dart';
import '../../data/models/telemedicine_model.dart';

abstract class TelemedicineBookingRepository {
  Future<List<DoctorModel>> getAvailableDoctors();
  Future<List<DoctorSlotModel>> getDoctorSlots(String doctorId, String date);
  Future<AppointmentModel> bookAppointment(BookAppointmentRequest request);
  Future<List<AppointmentModel>> getAppointments({required bool isDoctor});
}
