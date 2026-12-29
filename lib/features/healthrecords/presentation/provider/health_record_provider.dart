import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/healthrecords/data/datasource/health_record_local_data_source.dart';
import 'package:oceanic/features/healthrecords/data/datasource/health_record_remote_data_source.dart';
import 'package:oceanic/features/healthrecords/data/models/health_record_model.dart';
import 'package:oceanic/features/healthrecords/data/repository/health_record/data/repository/health_record_repository_impl.dart';
import 'package:oceanic/features/healthrecords/domain/repository/health_record_repository.dart';
import 'package:oceanic/features/healthrecords/domain/usecase/get_health_records_usecase.dart';

final healthRecordRemoteDatasourceProvider =
    Provider<HealthRecordRemoteDatasource>((ref) {
      final apiClient = ref.read(apiClientProvider);
      return HealthRecordRemoteDatasource(apiClient);
    });

final healthRecordLocalDatasourceProvider =
    Provider<HealthRecordLocalDatasource>((ref) {
      return HealthRecordLocalDatasource(ref.read(hiveCacheServiceProvider));
    });

final healthRecordRepositoryProvider = Provider<HealthRecordRepository>((ref) {
  return HealthRecordRepositoryImpl(
    ref.read(healthRecordRemoteDatasourceProvider),
    ref.read(healthRecordLocalDatasourceProvider),
  );
});

final getHealthRecordsUseCaseProvider = Provider<GetHealthRecordsUseCase>((
  ref,
) {
  return GetHealthRecordsUseCase(ref.read(healthRecordRepositoryProvider));
});

class HealthRecordsNotifier extends AsyncNotifier<List<HealthRecordModel>> {
  @override
  Future<List<HealthRecordModel>> build() {
    return ref.read(getHealthRecordsUseCaseProvider)(forceRefresh: false);
  }

  Future<bool> refresh() async {
    final hasExistingData = state.hasValue;
    if (!hasExistingData) {
      state = const AsyncLoading();
    }

    final result = await AsyncValue.guard(
      () => ref.read(getHealthRecordsUseCaseProvider)(forceRefresh: true),
    );

    // Keep cached health records visible if pull-to-refresh fails offline
    if (result.hasError && hasExistingData) {
      return false;
    }

    state = result;
    return !result.hasError;
  }
}

final healthRecordsProvider =
    AsyncNotifierProvider<HealthRecordsNotifier, List<HealthRecordModel>>(
      HealthRecordsNotifier.new,
    );
