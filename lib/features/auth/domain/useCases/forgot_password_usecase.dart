import 'package:oceanic/features/auth/data/models/otp_request_result.dart';

import '../repositories/auth_repository.dart';

class ForgotPasswordUsecase {
  final AuthRepository repository;

  ForgotPasswordUsecase(this.repository);

    Future<OtpRequestResult> call(
    String identifier, {
    String via = 'both',
  }) {
    return repository.requestPasswordResetOtp(identifier, via: via);
  }
}
