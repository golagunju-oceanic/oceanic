import 'package:flutter/foundation.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/doctor/data/model/doctor_model.dart';

abstract class DoctorRemoteDataSource {
  Future<DoctorProfileModel> getProfile();
  Future<DoctorDashboardModel> getDashboard();
  Future<List<AppointmentModel>> getTodayAppointments();
  Future<List<AppointmentModel>> getUpcomingAppointments();
  Future<void> updateTelemedicineStatus(String status);
  Future<void> completeAppointment(String appointmentId);
  Future<List<DoctorPatientModel>> getPatients();
}

class DoctorRemoteDataSourceImpl implements DoctorRemoteDataSource {
  final ApiClient _client;

  DoctorRemoteDataSourceImpl(this._client);

  @override
  Future<DoctorProfileModel> getProfile() async {
    debugPrint("📡 [DoctorRemoteDataSource] GET /doctor/me");
    final response = await _client.get('/doctor/me');
    return DoctorProfileModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<DoctorDashboardModel> getDashboard() async {
    debugPrint("📡 [DoctorRemoteDataSource] GET /doctor/dashboard");
    final response = await _client.get('/doctor/dashboard');
    return DoctorDashboardModel.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<List<AppointmentModel>> getTodayAppointments() async {
    debugPrint("📡 [DoctorRemoteDataSource] GET /doctor/appointments/today");
    final response = await _client.get('/doctor/appointments/today');
    final rawList = response.data['data'] as List<dynamic>? ?? [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map((e) => AppointmentModel.fromJson(e))
        .toList();
  }

  @override
  Future<List<AppointmentModel>> getUpcomingAppointments() async {
    debugPrint("📡 [DoctorRemoteDataSource] GET /doctor/appointments/upcoming");
    final response = await _client.get('/doctor/appointments/upcoming');
    final rawList = response.data['data'] as List<dynamic>? ?? [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map((e) => AppointmentModel.fromJson(e))
        .toList();
  }

  @override
  Future<List<DoctorPatientModel>> getPatients() async {
    debugPrint("📡 [DoctorRemoteDataSource] GET /doctor/patients");
    final response = await _client.get('/doctor/patients');
    final rawList = response.data['data'] as List<dynamic>? ?? [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map((e) => DoctorPatientModel.fromJson(e))
        .toList();
  }

  @override
  Future<void> updateTelemedicineStatus(String status) async {
    debugPrint(
      "📡 [DoctorRemoteDataSource] PATCH /doctor/me/telemedicine-status -> $status",
    );
    await _client.patch(
      '/doctor/me/telemedicine-status',
      body: {'status': status},
    );
  }

  @override
  Future<void> completeAppointment(String appointmentId) async {
    debugPrint(
      "📡 [DoctorRemoteDataSource] PATCH /doctor/appointments/$appointmentId/complete",
    );
    await _client.patch('/doctor/appointments/$appointmentId/complete');
  }
}
