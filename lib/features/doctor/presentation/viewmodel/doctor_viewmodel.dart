import 'package:flutter/foundation.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/doctor/data/model/doctor_model.dart';
import 'package:oceanic/features/doctor/domain/usecases/doctor_usecase.dart';

class DoctorViewModel extends ChangeNotifier {
  final DoctorUseCase _useCase;

  DoctorViewModel(this._useCase);

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  void setTabIndex(int index) {
    _currentTabIndex = index;
    notifyListeners();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  DoctorStatsModel? _stats;
  DoctorStatsModel? get stats => _stats;

  DoctorProfileModel? _profile;
  DoctorProfileModel? get profile => _profile;
  int _unreadMessageCount = 0;
  int get unreadMessageCount => _unreadMessageCount;



  List<AppointmentModel> _todayAppointments = [];
  List<AppointmentModel> get todayAppointments =>
      List.unmodifiable(_todayAppointments);

  List<AppointmentModel> _upcomingAppointments = [];
  List<AppointmentModel> get upcomingAppointments =>
      List.unmodifiable(_upcomingAppointments);

  List<DoctorPatientModel> _patients = [];
  List<DoctorPatientModel> get patients => List.unmodifiable(_patients);

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _useCase.getDashboard(),
        _useCase.getPatients(),
      ]);

      final dashboard = results[0] as DoctorDashboardModel;
      _patients = results[1] as List<DoctorPatientModel>;

      _profile = dashboard.doctor;
      _stats = dashboard.stats;
      _todayAppointments = dashboard.todayAppointments;
      _upcomingAppointments = dashboard.upcomingAppointments;
      _isOnline = dashboard.doctor.isOnline;
    } catch (e) {
      debugPrint("❌ [DoctorViewModel] Error loading dashboard: $e");
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleTelemedicineStatus(bool online) async {
    final previous = _isOnline;
    _isOnline = online;
    notifyListeners();

    try {
      final statusStr = online ? "ONLINE" : "OFFLINE";
      await _useCase.updateStatus(statusStr);
    } catch (e) {
      _isOnline = previous;
      _errorMessage = "Failed to update status: $e";
      notifyListeners();
    }
  }
    void incrementUnreadCount() {
    _unreadMessageCount++;
    notifyListeners();
  }

  void clearUnreadCount() {
    if (_unreadMessageCount > 0) {
      _unreadMessageCount = 0;
      notifyListeners();
    }
  }

  Future<void> completeConsultation(String appointmentId) async {
    try {
      await _useCase.completeAppointment(appointmentId);
      await loadDashboard();
    } catch (e) {
      debugPrint("❌ [DoctorViewModel] Error completing: $e");
    }
  }
}
