import 'package:oceanic/features/health_provider/data/model/provider_filters.dart';
import 'package:oceanic/features/health_provider/data/model/provider_response.dart';
import 'package:oceanic/features/health_provider/data/repository/provider_repository.dart';

import '../../data/datasource/provider_remote_datasource.dart';

class ProviderRepositoryImpl implements ProviderRepository {
  const ProviderRepositoryImpl(this._remoteDatasource);

  final ProviderRemoteDatasource _remoteDatasource;

  @override
  Future<ProviderResponse> getProviders({
    String search = '',
    ProviderFilters filters = const ProviderFilters(),
    int page = 1,
  }) {
    return _remoteDatasource.getProviders(
      search: search,
      filters: filters,
      page: page,
    );
  }
}
