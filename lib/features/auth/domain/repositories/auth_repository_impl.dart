
import 'package:oceanic/features/auth/data/data_source/auth_remote_datasource.dart';
import 'package:oceanic/features/auth/data/models/login_request.dart';
import 'package:oceanic/features/auth/data/models/login_response.dart';
import 'package:oceanic/features/auth/data/models/otp_request_result.dart';
import 'package:oceanic/features/auth/data/models/user_models.dart';
import 'package:oceanic/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;

  AuthRepositoryImpl(this.remote);

  @override
  Future<LoginResponse> login(
    LoginRequest request,
  ) {
    return remote.login(request);
  }

    @override
  Future<UserModel> me() {
    return remote.me();
  }

   @override
 Future<OtpRequestResult> requestPasswordResetOtp(
    String identifier, {
    String via = 'both',
  }) {
    return remote.requestPasswordResetOtp(identifier, via: via);
  }
  @override
  Future<String> verifyPasswordResetOtp({
    required String identifier,
    required String otp,
  }) {
    return remote.verifyPasswordResetOtp(identifier: identifier, otp: otp);
  }
  
   @override
  Future<void> completePasswordReset({
    required String newPassword,
    String? resetToken,
    String? identifier,
    String? otp,
  }) {
    return remote.completePasswordReset(
      newPassword: newPassword,
      resetToken: resetToken,
      identifier: identifier,
      otp: otp,
    );
  }
  }





