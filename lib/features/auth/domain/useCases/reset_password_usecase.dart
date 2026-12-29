import '../repositories/auth_repository.dart';

class ResetPasswordUseCase {
  final AuthRepository repository;

  ResetPasswordUseCase(this.repository);

  Future<void> call({
    required String newPassword,
    String? resetToken,
    String? identifier,
    String? otp,
  }) {
    return repository.completePasswordReset(
      newPassword: newPassword,
      resetToken: resetToken,
      identifier: identifier,
      otp: otp,
    );
  }
}
