import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/health_provider/data/model/provider_filters.dart';
import 'package:oceanic/features/health_provider/presentation/provider/provider_provider.dart';

import 'package:oceanic/features/health_provider/presentation/state/provider_state.dart';
import 'package:oceanic/features/policy/presentation/provider/policy_provider.dart'
    show policyOwnerIdProvider;

class ProviderViewModel extends Notifier<ProviderState> {
  Timer? _searchTimer;
  bool _disposed = false;

  /// Goes up with every new list, so a slow old answer can't replace a new one.
  int _request = 0;

  @override
  ProviderState build() {
    // Runs again when a different person logs in, because their plan may
    // cover other providers.
    final ownerId = ref.watch(policyOwnerIdProvider);
    _disposed = false;
    _request++;

    ref.onDispose(() {
      _disposed = true;
      _searchTimer?.cancel();
    });

    if (ownerId == null) return const ProviderState();

    Future.microtask(loadProviders);
    return const ProviderState(isLoading: true);
  }

  Future<void> loadProviders() async {
    if (_disposed) return;
    final request = ++_request;
    state = state.copyWith(isLoading: true, isLoadingMore: false);

    try {
      final response = await ref.read(getProvidersUseCaseProvider)(
        search: state.searchQuery,
        filters: state.filters,
      );
      if (_disposed || request != _request) return;

      state = state.copyWith(
        isLoading: false,
        providers: response.providers,
        response: response,
      );
    } catch (error) {
      if (_disposed || request != _request) return;
      state = state.copyWith(isLoading: false, error: error.toString());
    }
  }

  Future<void> loadMore() async {
    if (_disposed || state.isLoading || state.isLoadingMore) return;
    if (!state.hasMore) return;

    final request = _request;
    state = state.copyWith(isLoadingMore: true);

    try {
      final response = await ref.read(getProvidersUseCaseProvider)(
        search: state.searchQuery,
        filters: state.filters,
        page: (state.response?.page ?? 1) + 1,
      );
      if (_disposed || request != _request) return;

      state = state.copyWith(
        isLoadingMore: false,
        providers: [...state.providers, ...response.providers],
        response: response,
      );
    } catch (_) {
      if (_disposed || request != _request) return;
      // The button stays, so the enrollee can try again.
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> refresh() => loadProviders();

  /// Waits until typing stops, then searches on the server.
  void search(String value) {
    _searchTimer?.cancel();
    final query = value.trim();
    if (query == state.searchQuery) return;

    _searchTimer = Timer(const Duration(milliseconds: 400), () {
      if (_disposed) return;
      state = state.copyWith(searchQuery: query);
      loadProviders();
    });
  }

  void applyFilters(ProviderFilters filters) {
    state = state.copyWith(filters: filters);
    loadProviders();
  }

  /// Clears the search and every filter, with a single request.
  void clearAll() {
    _searchTimer?.cancel();
    state = state.copyWith(searchQuery: '', filters: const ProviderFilters());
    loadProviders();
  }
}
