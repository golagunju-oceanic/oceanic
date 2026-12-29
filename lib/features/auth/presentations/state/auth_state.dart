import '../../data/models/user_models.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final UserModel? user;
  final String? token;
  final String? error;
  final bool obscureLoginPassword;
  final String verificationMethod; // 'email' | 'sms'
  final String? maskedEmail;
  final String? resetToken;
  final String? maskedPhone;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.token,
    this.error,
    this.obscureLoginPassword = true,
    this.verificationMethod = 'email',
    this.maskedEmail,
    this.resetToken,
    this.maskedPhone,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    UserModel? user,
    String? token,
    String? error,
    bool? obscureLoginPassword,
    String? verificationMethod,
    String? maskedEmail,
    String? resetToken,
    String? maskedPhone,
    bool clearOtpData = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      token: token ?? this.token,
      error: error,
      obscureLoginPassword: obscureLoginPassword ?? this.obscureLoginPassword,
      verificationMethod: verificationMethod ?? this.verificationMethod,
      maskedEmail:
          clearOtpData ? maskedEmail : (maskedEmail ?? this.maskedEmail),
      resetToken:
          clearOtpData ? resetToken : (resetToken ?? this.resetToken),
      maskedPhone:
          clearOtpData ? maskedPhone : (maskedPhone ?? this.maskedPhone),
    );
  }
}