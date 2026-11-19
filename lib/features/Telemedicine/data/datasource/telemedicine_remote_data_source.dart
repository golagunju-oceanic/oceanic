import 'package:flutter/foundation.dart';
import 'package:oceanic/core/network/api_client.dart';
import '../models/agora_token_response.dart';
import '../models/initiate_call_request.dart';
import '../models/prescription_model.dart';
import '../models/telemedicine_model.dart';

abstract class TelemedicineRemoteDataSource {
  Future<List<DoctorModel>> getAvailableDoctors();
  Future<List<DoctorSlotModel>> getDoctorSlots(String doctorId, String date);
  Future<AppointmentModel> bookAppointment(BookAppointmentRequest request);
  Future<List<AppointmentModel>> getMyAppointments();
  Future<List<AppointmentModel>> getDoctorAppointments();
  Future<AgoraTokenResponse> getAgoraToken(String appointmentId);
  Future<PrescriptionModel> savePrescription({
    required String appointmentId,
    required String diagnosis,
    String? clinicalNotes,
    required List<PrescriptionItemModel> items,
  });
  Future<PrescriptionModel> fetchPrescription(String appointmentId);
}

class TelemedicineRemoteDataSourceImpl implements TelemedicineRemoteDataSource {
  final ApiClient _client;

  TelemedicineRemoteDataSourceImpl(this._client);

  @override
  Future<List<DoctorModel>> getAvailableDoctors() async {
    try {
      debugPrint("📡 [TelemedicineRemoteDataSource] GET /telemedicine/doctors");
      // Changed from '/api/telemedicine/doctors' to '/telemedicine/doctors'
      final response = await _client.get('/telemedicine/doctors');

      debugPrint(
        "📥 [TelemedicineRemoteDataSource] Status: ${response.statusCode}",
      );
      debugPrint("📦 [TelemedicineRemoteDataSource] Data: ${response.data}");

      final dynamic raw = response.data;
      List<dynamic> list = [];

      if (raw is Map<String, dynamic> && raw['data'] is List) {
        list = raw['data'] as List<dynamic>;
      } else if (raw is List) {
        list = raw;
      }

      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => DoctorModel.fromJson(item))
          .toList();
    } catch (e, stack) {
      debugPrint("❌ [TelemedicineRemoteDataSource] Error: $e");
      debugPrint("Stack: $stack");
      rethrow;
    }
  }

  @override
  Future<List<DoctorSlotModel>> getDoctorSlots(
    String doctorId,
    String date,
  ) async {
    final response = await _client.get(
      '/telemedicine/doctors/$doctorId/slots',
      queryParameters: {'date': date},
    );
    final rawList = response.data['data'] as List<dynamic>? ?? [];
    return rawList
        .map((item) => DoctorSlotModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<AppointmentModel> bookAppointment(
    BookAppointmentRequest request,
  ) async {
    try {
      debugPrint(
        "📡 [TelemedicineRemoteDataSource] POST /telemedicine/appointments",
      );
      debugPrint("📦 Payload: ${request.toJson()}");

      final response = await _client.post(
        '/telemedicine/appointments',
        body: request.toJson(),
      );

      debugPrint(
        "📥 [TelemedicineRemoteDataSource] Booking Status: ${response.statusCode}",
      );
      debugPrint(
        "📥 [TelemedicineRemoteDataSource] Booking Data: ${response.data}",
      );

      return AppointmentModel.fromJson(
        response.data['data'] as Map<String, dynamic>,
      );
    } catch (e, stack) {
      debugPrint("❌ [TelemedicineRemoteDataSource] Booking Failed: $e");
      debugPrint("Stack: $stack");
      rethrow;
    }
  }

  @override
  Future<List<AppointmentModel>> getMyAppointments() async {
    final response = await _client.get('/telemedicine/appointments/me');
    final rawList = response.data['data'] as List<dynamic>? ?? [];
    return rawList
        .map((item) => AppointmentModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<AppointmentModel>> getDoctorAppointments() async {
    final response = await _client.get('/telemedicine/appointments/doctor');
    final rawList = response.data['data'] as List<dynamic>? ?? [];
    return rawList
        .map((item) => AppointmentModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<AgoraTokenResponse> getAgoraToken(String appointmentId) async {
    final response = await _client.get(
      '/telemedicine/appointments/$appointmentId/agora-token',
    );
    return AgoraTokenResponse.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<PrescriptionModel> savePrescription({
    required String appointmentId,
    required String diagnosis,
    String? clinicalNotes,
    required List<PrescriptionItemModel> items,
  }) async {
    final response = await _client.post(
      '/telemedicine/appointments/$appointmentId/prescription',
      body: {
        'diagnosis': diagnosis,
        'clinicalNotes': clinicalNotes,
        'prescriptions': items.map((e) => e.toJson()).toList(),
      },
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return PrescriptionModel.fromJson(data);
  }

  @override
  Future<PrescriptionModel> fetchPrescription(String appointmentId) async {
    final response = await _client.get(
      '/telemedicine/appointments/$appointmentId/prescription',
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return PrescriptionModel.fromJson(data['prescription'] ?? data);
  }
}
