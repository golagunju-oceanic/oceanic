import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/core/network/network_exception.dart';
import 'package:oceanic/core/provider/core_provider.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.read(apiClientProvider)),
);

/// Changes to the signed-in person's own account.
class AccountRepository {
  const AccountRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Returns a new login for this phone. Every other phone is signed out.
  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _post('/auth/change-password', {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
    return response.data['data']['token'] as String;
  }

  Future<void> deleteAccount({
    required String password,
    required String reason,
  }) => _post('/account/delete', {'password': password, 'reason': reason});

  Future<Response<dynamic>> _post(String path, Map<String, dynamic> body) async {
    try {
      return await _apiClient.post(path, body: body);
    } on DioException catch (error) {
      throw NetworkException.fromDio(error);
    }
  }
}
