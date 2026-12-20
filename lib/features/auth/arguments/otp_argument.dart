class OtpArgument {
  bool? isReset;
  // Account email or mobile number for the password reset flow
  String? identifier;

  OtpArgument({this.isReset, this.identifier});
}

// Passed from the OTP page to the new-password page
class ResetPasswordArgument {
  // Account email or mobile number the code was sent for
  final String identifier;
  final String code;

  ResetPasswordArgument({required this.identifier, required this.code});
}
