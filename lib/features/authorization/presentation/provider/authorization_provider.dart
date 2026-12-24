import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';

import '../../data/datasource/authorization_local_datasource.dart';
import '../../data/datasource/authorization_remote_datasource.dart';
import '../../data/models/authorization_detail_model.dart';
import '../../data/models/authorization_response_model.dart';
import '../../data/repository/authorization_repository_impl.dart';
import '../../domain/repository/authorization_repository.dart';
import '../../domain/usecase/get_authorization.dart';
import '../../domain/usecase/get_authorization_details.dart';

final authorizationRemoteDataSourceProvider =
    Provider<AuthorizationRemoteDataSource>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return AuthorizationRemoteDataSource(apiClient);
    });

final authorizationLocalDataSourceProvider =
    Provider<AuthorizationLocalDataSource>((ref) {
      return AuthorizationLocalDataSource(ref.watch(hiveCacheServiceProvider));
    });

final authorizationRepositoryProvider = Provider<AuthorizationRepository>((
  ref,
) {
  return AuthorizationRepositoryImpl(
    ref.watch(authorizationRemoteDataSourceProvider),
    ref.watch(authorizationLocalDataSourceProvider),
  );
});

final getAuthorizationsProvider = Provider<GetAuthorizations>((ref) {
  return GetAuthorizations(ref.watch(authorizationRepositoryProvider));
});

final getAuthorizationDetailUseCaseProvider = Provider<GetAuthorizationDetail>((
  ref,
) {
  return GetAuthorizationDetail(ref.watch(authorizationRepositoryProvider));
});

class AuthorizationListNotifier
    extends AsyncNotifier<AuthorizationResponseModel> {
  @override
  Future<AuthorizationResponseModel> build() async {
    return ref.read(getAuthorizationsProvider)(forceRefresh: false);
  }

  Future<void> refresh() async {
    final hasExistingData = state.hasValue;
    if (!hasExistingData) {
      state = const AsyncLoading();
    }

    final result = await AsyncValue.guard(
      () => ref.read(getAuthorizationsProvider)(forceRefresh: true),
    );

    // Keep cached authorizations visible if user refreshes while offline
    if (result.hasError && hasExistingData) {
      return;
    }

    state = result;
  }
}

final authorizationListProvider =
    AsyncNotifierProvider<
      AuthorizationListNotifier,
      AuthorizationResponseModel
    >(AuthorizationListNotifier.new);

final authorizationDetailProvider =
    FutureProvider.family<AuthorizationDetailModel, int>((
      ref,
      authorizationId,
    ) {
      final getDetail = ref.watch(getAuthorizationDetailUseCaseProvider);
      return getDetail(authorizationId, forceRefresh: false);
    });
