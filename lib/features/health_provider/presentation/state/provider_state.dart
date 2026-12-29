import '../../data/model/provider_filters.dart';
import '../../data/model/provider_model.dart';
import '../../data/model/provider_response.dart';

class ProviderState {
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  final List<ProviderModel> providers;

  /// The last answer from the server: plan, totals and filter options.
  final ProviderResponse? response;

  final String searchQuery;
  final ProviderFilters filters;

  const ProviderState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.providers = const [],
    this.response,
    this.searchQuery = '',
    this.filters = const ProviderFilters(),
  });

  int get total => response?.total ?? 0;
  bool get hasMore => providers.length < total;

  ProviderState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    List<ProviderModel>? providers,
    ProviderResponse? response,
    String? searchQuery,
    ProviderFilters? filters,
  }) {
    return ProviderState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      providers: providers ?? this.providers,
      response: response ?? this.response,
      searchQuery: searchQuery ?? this.searchQuery,
      filters: filters ?? this.filters,
    );
  }
}
