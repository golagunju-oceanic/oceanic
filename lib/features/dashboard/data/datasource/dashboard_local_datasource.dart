import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/dashboard/data/models/dashboard_response.dart';

class DashboardLocalDatasource {
  DashboardLocalDatasource(this._cacheService);

  final HiveCacheService _cacheService;
  static const String _cacheKey = 'dashboard_cache';

  /// Reads cached dashboard from Hive. Returns null if never saved yet.
  DashboardResponse? getCachedDashboard() {
    final json = _cacheService.getJson(_cacheKey);
    if (json == null) return null;

    return DashboardResponse.fromJson(Map<String, dynamic>.from(json));
  }

  /// Saves raw backend response map into Hive
  Future<void> cacheDashboard(Map<String, dynamic> rawJson) async {
    await _cacheService.save(_cacheKey, rawJson);
  }

  Future<void> clearCache() async {
    await _cacheService.delete(_cacheKey);
  }
}
