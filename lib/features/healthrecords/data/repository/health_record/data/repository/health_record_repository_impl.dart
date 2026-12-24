import 'package:oceanic/features/healthrecords/data/datasource/health_record_local_data_source.dart';
import 'package:oceanic/features/healthrecords/data/datasource/health_record_remote_data_source.dart';
import 'package:oceanic/features/healthrecords/data/models/health_record_model.dart';
import 'package:oceanic/features/healthrecords/domain/repository/health_record_repository.dart';

class HealthRecordRepositoryImpl implements HealthRecordRepository {
  final HealthRecordRemoteDatasource remoteDatasource;
  final HealthRecordLocalDatasource localDatasource;

  HealthRecordRepositoryImpl(this.remoteDatasource, this.localDatasource);

  @override
  Future<List<HealthRecordModel>> getHealthRecords({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = localDatasource.getCachedHealthRecords();
      if (cached != null) return cached;
    }

    final rawRecords = await remoteDatasource.getHealthRecordsRaw();
    await localDatasource.cacheHealthRecords(rawRecords);

    return localDatasource.getCachedHealthRecords() ?? [];
  }
}
