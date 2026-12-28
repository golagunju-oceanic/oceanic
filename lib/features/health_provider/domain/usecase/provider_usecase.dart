import 'package:oceanic/features/health_provider/data/model/provider_filters.dart';
import 'package:oceanic/features/health_provider/data/model/provider_response.dart';
import 'package:oceanic/features/health_provider/data/repository/provider_repository.dart';

class GetProvidersUseCase {
  const GetProvidersUseCase(this._repository);

  final ProviderRepository _repository;

  Future<ProviderResponse> call({
    String search = '',
    ProviderFilters filters = const ProviderFilters(),
    int page = 1,
  }) {
    return _repository.getProviders(
      search: search,
      filters: filters,
      page: page,
    );
  }
}
