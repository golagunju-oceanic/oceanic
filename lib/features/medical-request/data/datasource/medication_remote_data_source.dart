import 'package:dio/dio.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/features/medical-request/data/models/chorinc_medication_model.dart';

import '../models/beneficiary_model.dart';
import '../models/prescription_response_model.dart';
import '../models/refill_request_model.dart';

class MedicationRemoteDataSource {
  final ApiClient apiClient;

  MedicationRemoteDataSource(this.apiClient);

  /// GET beneficiaries (raw JSON list for Hive caching)
  Future<List<dynamic>> getBeneficiariesRaw() async {
    final response = await apiClient.get('/medications/beneficiaries');
    return response.data as List<dynamic>;
  }

  /// GET beneficiaries
  Future<List<BeneficiaryModel>> getBeneficiaries() async {
    final data = await getBeneficiariesRaw();
    return data
        .map(
          (item) =>
              BeneficiaryModel.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  /// GET chronic medications (raw JSON list for Hive caching)
  Future<List<dynamic>> getChronicMedicationsRaw(int beneficiaryId) async {
    final response = await apiClient.get(
      '/medications/beneficiaries/$beneficiaryId/chronic-meds',
    );
    return response.data['data'] as List<dynamic>;
  }

  /// GET chronic medications
  Future<List<ChronicMedicationModel>> getChronicMedications(
    int beneficiaryId,
  ) async {
    final data = await getChronicMedicationsRaw(beneficiaryId);
    return data
        .map(
          (item) => ChronicMedicationModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  /// POST refill request (always online)
  Future<dynamic> submitRefill(RefillRequestModel request) async {
    final response = await apiClient.post(
      '/medications/requests/refill',
      body: request.toJson(),
    );
    return response.data;
  }

  /// POST new prescription (always online)
  Future<PrescriptionResponseModel> submitPrescription({
    required int beneficiaryId,
    required String state,
    required String city,
    required String conditionOrIllness,
    required String additionalComments,
    required String filePath,
    required String fileName,
  }) async {
    final formData = FormData.fromMap({
      'beneficiary_id': beneficiaryId.toString(),
      'state': state,
      'city': city,
      'condition_or_illness': conditionOrIllness,
      'additional_comments': additionalComments,
      'prescription_file': await MultipartFile.fromFile(
        filePath,
        filename: fileName,
      ),
    });

    final response = await apiClient.post(
      '/medications/requests/new-prescription',
      body: formData,
    );

    return PrescriptionResponseModel.fromJson(
      Map<String, dynamic>.from(response.data['data'] as Map),
    );
  }
}
