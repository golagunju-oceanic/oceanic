import '../../domain/repository/authorization_repository.dart';
import '../datasource/authorization_local_datasource.dart';
import '../datasource/authorization_remote_datasource.dart';
import '../models/authorization_detail_model.dart';
import '../models/authorization_response_model.dart';

class AuthorizationRepositoryImpl implements AuthorizationRepository {
  final AuthorizationRemoteDataSource remoteDataSource;
  final AuthorizationLocalDataSource localDataSource;

  AuthorizationRepositoryImpl(this.remoteDataSource, this.localDataSource);

  @override
  Future<AuthorizationResponseModel> getAuthorizations({
    String? status,
    int limit = 20,
    int offset = 0,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = localDataSource.getCachedAuthorizations(
        status: status,
        limit: limit,
        offset: offset,
      );
      if (cached != null) return cached;
    }

    final raw = await remoteDataSource.getAuthorizationsRaw(
      status: status,
      limit: limit,
      offset: offset,
    );

    await localDataSource.cacheAuthorizations(
      raw,
      status: status,
      limit: limit,
      offset: offset,
    );

    return localDataSource.getCachedAuthorizations(
      status: status,
      limit: limit,
      offset: offset,
    )!;
  }

  @override
  Future<AuthorizationDetailModel> getAuthorizationDetail(
    int authorizationId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final cached = localDataSource.getCachedAuthorizationDetail(
        authorizationId,
      );
      if (cached != null) return cached;
    }

    final raw = await remoteDataSource.getAuthorizationDetailRaw(
      authorizationId,
    );

    await localDataSource.cacheAuthorizationDetail(authorizationId, raw);

    return localDataSource.getCachedAuthorizationDetail(authorizationId)!;
  }
}
