/// Bangladesh mobile numbers, using the same rule as the web app
/// (RegistrationView.jsx): 01XXXXXXXXX, optionally written as +8801… or
/// 8801…, with operator digit 3-9. The API rejects anything else at sign-up.
class BdPhone {
  BdPhone._();

  static final RegExp _pattern = RegExp(r'^(?:\+?880|0)1[3-9]\d{8}$');
  static const _banglaDigits = '০১২৩৪৫৬৭৮৯';

  /// Strips spaces, dashes and brackets and turns Bangla digits into ASCII.
  static String clean(String input) {
    final buffer = StringBuffer();
    for (final char in input.trim().split('')) {
      final bnIndex = _banglaDigits.indexOf(char);
      if (bnIndex >= 0) {
        buffer.write(bnIndex);
      } else if (!RegExp(r'[\s\-()]').hasMatch(char)) {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  static bool isValid(String input) => _pattern.hasMatch(clean(input));

  /// The 11-digit local form (01XXXXXXXXX), or null when [input] is not a
  /// valid Bangladesh mobile number.
  static String? normalize(String input) {
    final value = clean(input);
    if (!_pattern.hasMatch(value)) return null;
    return '0${value.substring(value.length - 10)}';
  }
}
