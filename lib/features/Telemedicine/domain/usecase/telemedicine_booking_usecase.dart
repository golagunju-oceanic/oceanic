import '../../data/models/initiate_call_request.dart';
import '../../data/models/telemedicine_model.dart';
import '../repository/telemedicine_booking_repository.dart';

class TelemedicineBookingUseCase {
  final TelemedicineBookingRepository _repository;

  TelemedicineBookingUseCase(this._repository);

  Future<List<DoctorModel>> getDoctors() {
    return _repository.getAvailableDoctors();
  }

  Future<List<DoctorSlotModel>> getSlots(String doctorId, String date) {
    return _repository.getDoctorSlots(doctorId, date);
  }

  Future<AppointmentModel> book(BookAppointmentRequest request) {
    return _repository.bookAppointment(request);
  }

  Future<List<AppointmentModel>> getAppointments({required bool isDoctor}) {
    return _repository.getAppointments(isDoctor: isDoctor);
  }
}
