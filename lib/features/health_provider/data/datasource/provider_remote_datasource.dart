import 'package:oceanic/features/health_provider/data/model/provider_filters.dart';
import 'package:oceanic/features/health_provider/data/model/provider_response.dart';

import '../../../../core/network/api_client.dart';

class ProviderRemoteDatasource {
  const ProviderRemoteDatasource(this._apiClient);

  final ApiClient _apiClient;

  Future<ProviderResponse> getProviders({
    String search = '',
    ProviderFilters filters = const ProviderFilters(),
    int page = 1,
  }) async {
    final path = Uri(
      path: '/providers',
      queryParameters: {
        'page': '$page',
        if (search.isNotEmpty) 'search': search,
        if (filters.tier != null) 'tier': '${filters.tier}',
        if (filters.type != null) 'type': filters.type!,
        if (filters.state != null) 'state': filters.state!,
      },
    ).toString();

    final response = await _apiClient.get(path);
    return ProviderResponse.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
