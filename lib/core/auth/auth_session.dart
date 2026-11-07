import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';

/// Whether a user is signed in. Guests can browse the home page, service
/// lists and details; anything tied to an account sends them to login.
///
/// Kept in sync with the stored token by SecureStorageService and set on
/// startup by SplashController.
class AuthSession {
  AuthSession._();

  static final RxBool signedIn = false.obs;

  static bool get isGuest => !signedIn.value;

  /// Returns true when signed in. For guests opens the login page (with a
  /// back button to where they were) and returns false.
  static bool requireLogin() {
    if (signedIn.value) return true;
    Get.toNamed(AppRoutes.login);
    return false;
  }
}
