import 'package:oceanic/features/auth/data/models/login_request.dart';
import 'package:oceanic/features/auth/data/models/login_response.dart';
import 'package:oceanic/features/auth/data/models/otp_request_result.dart';

import 'package:oceanic/features/auth/data/models/user_models.dart';

abstract class AuthRepository {
  // Future<LoginResponse> register(RegisterRequest request);

  Future<LoginResponse> login(LoginRequest request);

  Future<UserModel> me();

 Future<OtpRequestResult> requestPasswordResetOtp(
    String identifier, {
    String via = 'both',
  });
  Future<String> verifyPasswordResetOtp({
    required String identifier,
    required String otp,
  });
  Future<void> completePasswordReset({
    required String newPassword,
    String? resetToken,
    String? identifier,
    String? otp,
  });

  // Future<void> forgotPassword(String memberId);

  // Future<void> resetPassword({
  //   required String token,
  //   required String password,
  // });
}
