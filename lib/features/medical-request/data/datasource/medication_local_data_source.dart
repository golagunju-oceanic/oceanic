import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/medical-request/data/models/beneficiary_model.dart';
import 'package:oceanic/features/medical-request/data/models/chorinc_medication_model.dart';

class MedicationLocalDataSource {
  MedicationLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;

  static const String _beneficiariesKey = 'medication_beneficiaries_cache';
  String _chronicMedsKey(int beneficiaryId) =>
      'medication_chronic_meds_$beneficiaryId';

  List<BeneficiaryModel>? getCachedBeneficiaries() {
    final json = _cacheService.getJson(_beneficiariesKey);
    if (json == null) return null;

    final list = json as List;
    return list
        .whereType<Map>()
        .map(
          (item) => BeneficiaryModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<void> cacheBeneficiaries(List<dynamic> data) {
    return _cacheService.save(_beneficiariesKey, data);
  }

  List<ChronicMedicationModel>? getCachedChronicMedications(int beneficiaryId) {
    final json = _cacheService.getJson(_chronicMedsKey(beneficiaryId));
    if (json == null) return null;

    final list = json as List;
    return list
        .whereType<Map>()
        .map(
          (item) =>
              ChronicMedicationModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<void> cacheChronicMedications(int beneficiaryId, List<dynamic> data) {
    return _cacheService.save(_chronicMedsKey(beneficiaryId), data);
  }
}
