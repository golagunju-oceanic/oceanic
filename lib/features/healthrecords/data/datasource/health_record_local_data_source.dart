import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/healthrecords/data/models/health_record_model.dart';

class HealthRecordLocalDatasource {
  HealthRecordLocalDatasource(this._cacheService);

  final HiveCacheService _cacheService;
  static const String _cacheKey = 'health_records_cache';

  /// Returns cached records from Hive, or null if never cached yet.
  /// (Note: an empty list [] means the API returned 0 records and was cached.)
  List<HealthRecordModel>? getCachedHealthRecords() {
    final json = _cacheService.getJson(_cacheKey);
    if (json == null) return null;

    final list = json as List;
    return list
        .whereType<Map>()
        .map(
          (item) => HealthRecordModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<void> cacheHealthRecords(List<Map<String, dynamic>> rawRecords) {
    return _cacheService.save(_cacheKey, rawRecords);
  }

  Future<void> clearCache() {
    return _cacheService.delete(_cacheKey);
  }
}
