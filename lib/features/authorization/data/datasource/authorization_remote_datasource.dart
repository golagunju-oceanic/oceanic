import '../../../../core/network/api_client.dart';
import '../models/authorization_detail_model.dart';
import '../models/authorization_response_model.dart';

class AuthorizationRemoteDataSource {
  final ApiClient apiClient;

  AuthorizationRemoteDataSource(this.apiClient);

  Future<Map<String, dynamic>> getAuthorizationsRaw({
    String? status,
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await apiClient.get(
      '/authorization',
      queryParameters: {
        'limit': limit,
        'offset': offset,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<AuthorizationResponseModel> getAuthorizations({
    String? status,
    int limit = 20,
    int offset = 0,
  }) async {
    final raw = await getAuthorizationsRaw(
      status: status,
      limit: limit,
      offset: offset,
    );
    return AuthorizationResponseModel.fromJson(raw);
  }

  Future<Map<String, dynamic>> getAuthorizationDetailRaw(
    int authorizationId,
  ) async {
    final response = await apiClient.get('/authorization/$authorizationId');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<AuthorizationDetailModel> getAuthorizationDetail(
    int authorizationId,
  ) async {
    final raw = await getAuthorizationDetailRaw(authorizationId);
    return AuthorizationDetailModel.fromJson(raw);
  }
}
