import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/cache/hive_cache_service.dart';

import 'package:oceanic/core/provider/core_provider.dart';
import 'package:oceanic/features/dashboard/data/datasource/dashboard_local_datasource.dart';
import 'package:oceanic/features/dashboard/data/datasource/dashboard_remotea_datasorce.dart';
import 'package:oceanic/features/dashboard/data/models/dashboard_response.dart';

import 'package:oceanic/features/dashboard/data/repositories/dashboard_respiratory.dart';
import 'package:oceanic/features/dashboard/domain/repositories/dashboard_repository_impl.dart';
import 'package:oceanic/features/dashboard/domain/usecase/get_dashboard_usecase.dart';

import 'package:oceanic/features/dashboard/presentation/viewmodel/dashboard_viewmodel.dart';

final hiveCacheServiceProvider = Provider<HiveCacheService>((ref) {
  return HiveCacheService.instance;
});

final dashboardRemoteDatasourceProvider = Provider<DashboardRemoteDatasource>((
  ref,
) {
  return DashboardRemoteDatasource(ref.read(apiClientProvider));
});

final dashboardLocalDatasourceProvider = Provider<DashboardLocalDatasource>((
  ref,
) {
  return DashboardLocalDatasource(ref.read(hiveCacheServiceProvider));
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepositoryImpl(
    ref.read(dashboardRemoteDatasourceProvider),
    ref.read(dashboardLocalDatasourceProvider),
  );
});

final getDashboardUseCaseProvider = Provider<GetDashboardUseCase>((ref) {
  return GetDashboardUseCase(ref.read(dashboardRepositoryProvider));
});

final dashboardViewModelProvider =
    AsyncNotifierProvider<DashboardViewModel, DashboardResponse>(
      DashboardViewModel.new,
    );
