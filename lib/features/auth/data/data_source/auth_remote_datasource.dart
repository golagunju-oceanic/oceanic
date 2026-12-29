import 'package:dio/dio.dart';
import 'package:oceanic/core/network/network_exception.dart';
import 'package:oceanic/features/auth/data/models/login_request.dart';
import 'package:oceanic/features/auth/data/models/login_response.dart';
import 'package:oceanic/features/auth/data/models/user_models.dart';

import '../../../../core/network/api_client.dart';
import 'package:oceanic/features/auth/data/models/otp_request_result.dart';

class AuthRemoteDataSource {
  final ApiClient apiClient;

  AuthRemoteDataSource(this.apiClient);

  // Future<LoginResponse> register(RegisterRequest request) async {
  //   final response = await apiClient.post(
  //     '/auth/register',
  //     body: request.toJson(),
  //   );

  //   return LoginResponse.fromJson(response.data);
  // }

  Future<LoginResponse> login(LoginRequest request) async {
    try {
      final response = await apiClient.post(
        // '/auth/login',
        '/auth/login',
        body: request.toJson(),
      );

      return LoginResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw NetworkException.fromDio(e);
    }
  }

  Future<UserModel> me() async {
    try {
      final response = await apiClient.get('/auth/me');

      final data = Map<String, dynamic>.from(response.data['data'] as Map);

      return UserModel.fromJson(data);
    } on DioException catch (e) {
      throw NetworkException.fromDio(e);
    }
  }

  Future<OtpRequestResult> requestPasswordResetOtp(
    String identifier, {
    String via = 'both', // 'sms' | 'email' | 'both'
  }) async {
    try {
      final response = await apiClient.post(
        '/auth/forgot-password',
        body: {'identifier': identifier, 'via': via},
      );

      final rawData = response.data['data'];
      final data = rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      return OtpRequestResult(
        message:
            response.data['message'] as String? ?? 'OTP sent successfully.',
        maskedEmail: data['maskedEmail'] as String?,
        maskedPhone: data['maskedPhone'] as String?,
      );
    } on DioException catch (e) {
      throw NetworkException.fromDio(e);
    }
  }

  /// Step 2: Verify 6-digit OTP code
  Future<String> verifyPasswordResetOtp({
    required String identifier,
    required String otp,
  }) async {
    try {
      final response = await apiClient.post(
        '/auth/verify-otp',
        body: {'identifier': identifier, 'otp': otp},
      );
      // Returns temporary signed resetToken
      return response.data['data']['resetToken'] as String;
    } on DioException catch (e) {
      throw NetworkException.fromDio(e);
    }
  }

  /// Step 3: Set New Password
  Future<void> completePasswordReset({
    required String newPassword,
    String? resetToken,
    String? identifier,
    String? otp,
  }) async {
    try {
      await apiClient.post(
        '/auth/reset-password',
        body: {
          'newPassword': newPassword,
          if (resetToken != null) 'resetToken': resetToken,
          if (identifier != null) 'identifier': identifier,
          if (otp != null) 'otp': otp,
        },
      );
    } on DioException catch (e) {
      throw NetworkException.fromDio(e);
    }
  }
}
