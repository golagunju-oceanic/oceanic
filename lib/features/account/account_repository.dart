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

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _post('/auth/change-password', {
    'currentPassword': currentPassword,
    'newPassword': newPassword,
  });

  Future<void> deleteAccount({
    required String password,
    required String reason,
  }) => _post('/account/delete', {'password': password, 'reason': reason});

  Future<void> _post(String path, Map<String, dynamic> body) async {
    try {
      await _apiClient.post(path, body: body);
    } on DioException catch (error) {
      throw NetworkException.fromDio(error);
    }
  }
}
