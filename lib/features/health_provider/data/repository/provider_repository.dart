import 'package:oceanic/features/health_provider/data/model/provider_filters.dart';
import 'package:oceanic/features/health_provider/data/model/provider_response.dart';

abstract class ProviderRepository {
  Future<ProviderResponse> getProviders({
    String search = '',
    ProviderFilters filters = const ProviderFilters(),
    int page = 1,
  });
}
