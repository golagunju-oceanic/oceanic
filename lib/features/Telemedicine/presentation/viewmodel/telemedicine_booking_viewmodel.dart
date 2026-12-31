import 'package:flutter/foundation.dart';
import 'package:oceanic/features/Telemedicine/data/models/initiate_call_request.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/domain/usecase/telemedicine_booking_usecase.dart';

class TelemedicineBookingViewModel extends ChangeNotifier {
  final TelemedicineBookingUseCase _bookingUseCase;

  TelemedicineBookingViewModel(this._bookingUseCase);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingSlots = false;
  bool get isLoadingSlots => _isLoadingSlots;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<DoctorModel> _doctors = [];
  List<DoctorModel> get doctors => List.unmodifiable(_doctors);

  DoctorModel? _selectedDoctor;
  DoctorModel? get selectedDoctor => _selectedDoctor;

  DateTime _selectedDate = DateTime.now();
  DateTime get selectedDate => _selectedDate;

  List<DoctorSlotModel> _slots = [];
  List<DoctorSlotModel> get slots => List.unmodifiable(_slots);

  DoctorSlotModel? _selectedSlot;
  DoctorSlotModel? get selectedSlot => _selectedSlot;

  String _consultationType = 'AUDIO';
  String get consultationType => _consultationType;

  List<AppointmentModel> _appointments = [];
  List<AppointmentModel> get appointments => List.unmodifiable(_appointments);

  // 1. Load Online Doctors
  Future<void> fetchDoctors() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _doctors = await _bookingUseCase.getDoctors();
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 2. Select a Doctor & automatically load today's 24/7 slots
  void selectDoctor(DoctorModel doctor) {
    _selectedDoctor = doctor;
    _selectedSlot = null;
    _selectedDate = DateTime.now();
    notifyListeners();
    fetchSlotsForDate(_selectedDate);
  }

  // 3. Fetch 24/7 Available 15-minute Slots for Selected Date
  Future<void> fetchSlotsForDate(DateTime date) async {
    if (_selectedDoctor == null) return;

    _selectedDate = date;
    _selectedSlot = null;
    _isLoadingSlots = true;
    notifyListeners();

    final dateKey =
        "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

    try {
      _slots = await _bookingUseCase.getSlots(_selectedDoctor!.id, dateKey);
    } catch (e) {
      _slots = [];
      _errorMessage = e.toString();
    } finally {
      _isLoadingSlots = false;
      notifyListeners();
    }
  }

  void selectSlot(DoctorSlotModel slot) {
    _selectedSlot = slot;
    notifyListeners();
  }

  void setConsultationType(String type) {
    _consultationType = type.toUpperCase();
    notifyListeners();
  }

  /// Where to deliver medicine. Null until the form is complete.
  Map<String, String>? _address;
  Map<String, String>? get address => _address;

  void setAddress(Map<String, String>? address) {
    _address = address;
    notifyListeners();
  }

  // 4. Book Selected Appointment
  Future<AppointmentModel?> confirmBooking({String? reason}) async {
    if (_selectedDoctor == null || _selectedSlot == null) {
      _errorMessage = 'Please select a doctor and a time slot';
      notifyListeners();
      return null;
    }

    final address = _address;
    if (address == null) {
      _errorMessage = 'Enter your delivery address';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final request = BookAppointmentRequest(
        doctorId: _selectedDoctor!.id,
        startAt: _selectedSlot!.startAt,
        type: _consultationType,
        reason: reason,
        address: address,
      );

      final booked = await _bookingUseCase.book(request);
      return booked;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 5. Load Appointments (Enrollee or Doctor)
  Future<void> fetchAppointments({required bool isDoctor}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _appointments = await _bookingUseCase.getAppointments(isDoctor: isDoctor);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
