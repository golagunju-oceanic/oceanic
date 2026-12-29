import 'package:oceanic/core/cache/hive_cache_service.dart';
import 'package:oceanic/features/authorization/data/models/authorization_detail_model.dart';
import 'package:oceanic/features/authorization/data/models/authorization_response_model.dart';

class AuthorizationLocalDataSource {
  AuthorizationLocalDataSource(this._cacheService);

  final HiveCacheService _cacheService;

  String _listKey({String? status, int limit = 20, int offset = 0}) {
    final normalizedStatus = (status == null || status.isEmpty)
        ? 'all'
        : status;
    return 'authorizations_list_${normalizedStatus}_${limit}_$offset';
  }

  String _detailKey(int authorizationId) =>
      'authorization_detail_$authorizationId';

  AuthorizationResponseModel? getCachedAuthorizations({
    String? status,
    int limit = 20,
    int offset = 0,
  }) {
    final json = _cacheService.getJson(
      _listKey(status: status, limit: limit, offset: offset),
    );
    if (json == null) return null;

    return AuthorizationResponseModel.fromJson(
      Map<String, dynamic>.from(json as Map),
    );
  }

  Future<void> cacheAuthorizations(
    Map<String, dynamic> data, {
    String? status,
    int limit = 20,
    int offset = 0,
  }) {
    return _cacheService.save(
      _listKey(status: status, limit: limit, offset: offset),
      data,
    );
  }

  AuthorizationDetailModel? getCachedAuthorizationDetail(int authorizationId) {
    final json = _cacheService.getJson(_detailKey(authorizationId));
    if (json == null) return null;

    return AuthorizationDetailModel.fromJson(
      Map<String, dynamic>.from(json as Map),
    );
  }

  Future<void> cacheAuthorizationDetail(
    int authorizationId,
    Map<String, dynamic> data,
  ) {
    return _cacheService.save(_detailKey(authorizationId), data);
  }
}
