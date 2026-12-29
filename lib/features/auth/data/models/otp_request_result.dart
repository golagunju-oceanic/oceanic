class OtpRequestResult {
  final String message;
  final String? maskedEmail;
  final String? maskedPhone;

  const OtpRequestResult({
    required this.message,
    this.maskedEmail,
    this.maskedPhone,
  });

  /// Convenience helper for displaying where the OTP was sent in the UI
  String? get formattedDestination {
    if (maskedPhone != null && maskedEmail != null) {
      return '$maskedPhone and $maskedEmail';
    }
    return maskedPhone ?? maskedEmail;
  }
}
