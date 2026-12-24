import 'package:oceanic/features/medical-request/data/datasource/medication_local_data_source.dart';
import 'package:oceanic/features/medical-request/data/datasource/medication_remote_data_source.dart';
import 'package:oceanic/features/medical-request/data/models/chorinc_medication_model.dart';
import 'package:oceanic/features/medical-request/domain/repository/medication_repository.dart';

import '../models/beneficiary_model.dart';
import '../models/prescription_response_model.dart';
import '../models/refill_request_model.dart';

class MedicationRepositoryImpl implements MedicationRepository {
  final MedicationRemoteDataSource remoteDataSource;
  final MedicationLocalDataSource localDataSource;

  MedicationRepositoryImpl(this.remoteDataSource, this.localDataSource);

  @override
  Future<List<BeneficiaryModel>> getBeneficiaries({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = localDataSource.getCachedBeneficiaries();
      if (cached != null) return cached;
    }

    final raw = await remoteDataSource.getBeneficiariesRaw();
    await localDataSource.cacheBeneficiaries(raw);
    return localDataSource.getCachedBeneficiaries() ?? [];
  }

  @override
  Future<List<ChronicMedicationModel>> getChronicMedications(
    int beneficiaryId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = localDataSource.getCachedChronicMedications(beneficiaryId);
      if (cached != null) return cached;
    }

    final raw = await remoteDataSource.getChronicMedicationsRaw(beneficiaryId);
    await localDataSource.cacheChronicMedications(beneficiaryId, raw);
    return localDataSource.getCachedChronicMedications(beneficiaryId) ?? [];
  }

  @override
  Future<dynamic> submitRefill(RefillRequestModel request) {
    return remoteDataSource.submitRefill(request);
  }

  @override
  Future<PrescriptionResponseModel> submitPrescription({
    required int beneficiaryId,
    required String state,
    required String city,
    required String conditionOrIllness,
    String additionalComments = '',
    required String filePath,
    required String fileName,
  }) {
    return remoteDataSource.submitPrescription(
      beneficiaryId: beneficiaryId,
      state: state,
      city: city,
      conditionOrIllness: conditionOrIllness,
      additionalComments: additionalComments,
      fileName: fileName,
      filePath: filePath,
    );
  }
}
