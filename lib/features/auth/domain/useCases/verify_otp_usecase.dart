import '../repositories/auth_repository.dart';

class VerifyOtpUseCase {
  final AuthRepository repository;

  VerifyOtpUseCase(this.repository);

  Future<String> call({required String identifier, required String otp}) {
    return repository.verifyPasswordResetOtp(identifier: identifier, otp: otp);
  }
}
