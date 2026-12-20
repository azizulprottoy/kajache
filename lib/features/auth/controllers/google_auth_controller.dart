import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/error/api_error.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../repository/auth_repository.dart';
import 'login_controller.dart';

/// "Continue with Google", matching the web app's flow:
/// 1. GET /auth/google/config for the server's Google web client ID.
/// 2. Get a Google ID token issued for that client ID (serverClientId), so
///    the server's audience check accepts it.
/// 3. POST /auth/google { idToken, roleTitle } and store the session exactly
///    like a password login.
class GoogleAuthController extends GetxController {
  final _authRepository = Get.find<AuthRepository>();

  final RxBool isLoading = false.obs;

  /// GoogleSignIn.initialize may only run once per app process.
  static Future<void>? _initialization;

  /// [roleTitle] ('customer' or 'technician') only applies when the server
  /// creates a new account; existing accounts keep their role.
  Future<void> signIn({required String roleTitle}) async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final config = await _authRepository.getGoogleConfig();
      if (!config.enabled || config.clientId.isEmpty) {
        AppServices.showWarning(TKeys.googleSignInUnavailable.tr);
        return;
      }

      _initialization ??= GoogleSignIn.instance.initialize(
        serverClientId: config.clientId,
      );
      await _initialization;

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        AppServices.showError(TKeys.googleSignInFailed.tr);
        return;
      }

      final response = await _authRepository.googleLogin(
        idToken: idToken,
        roleTitle: roleTitle,
      );
      if (!response.success || response.token.isEmpty) {
        AppServices.showError(
          response.message.isNotEmpty
              ? response.message
              : TKeys.googleSignInFailed.tr,
        );
        return;
      }

      // The server issues Google sessions for 24h and the web keeps them, so
      // treat Google sign-in as "remember me".
      final signedIn = await completeSignIn(response, rememberMe: true);
      if (!signedIn) {
        // Staff account: forget the Google account so the picker shows again.
        await GoogleSignIn.instance.signOut().catchError((_) {});
      }
    } on GoogleSignInException catch (e) {
      // The user closed the account picker: nothing to report.
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return;
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError ||
          e.code == GoogleSignInExceptionCode.providerConfigurationError) {
        // Usually: the app's package name + SHA-1 isn't registered as an
        // Android OAuth client in the same Google Cloud project.
        _initialization = null;
        AppServices.showError(TKeys.googleSignInUnavailable.tr);
        return;
      }
      AppServices.showError(TKeys.googleSignInFailed.tr);
    } catch (e) {
      AppServices.showError(
        apiErrorMessage(e, fallback: TKeys.googleSignInFailed.tr),
      );
    } finally {
      isLoading.value = false;
    }
  }
}
