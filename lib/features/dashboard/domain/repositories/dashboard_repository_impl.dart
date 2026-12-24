import 'package:oceanic/features/dashboard/data/datasource/dashboard_local_datasource.dart';
import 'package:oceanic/features/dashboard/data/datasource/dashboard_remotea_datasorce.dart';
import 'package:oceanic/features/dashboard/data/models/dashboard_response.dart';
import 'package:oceanic/features/dashboard/data/repositories/dashboard_respiratory.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(
    this._remoteDatasource,
    this._localDatasource,
  );

  final DashboardRemoteDatasource _remoteDatasource;
  final DashboardLocalDatasource _localDatasource;

  @override
  Future<DashboardResponse> getDashboard({bool forceRefresh = false}) async {
    // 1. If NOT manually refreshing, return Hive cache immediately if it exists
    if (!forceRefresh) {
      final cached = _localDatasource.getCachedDashboard();
      if (cached != null) {
        return cached;
      }
    }

    // 2. First time load or manual refresh -> fetch from backend
    final rawJson = await _remoteDatasource.getDashboardRaw();

    // 3. Save into Hive before using it
    await _localDatasource.cacheDashboard(rawJson);

    // 4. Read and return from Hive
    return _localDatasource.getCachedDashboard()!;
  }
}