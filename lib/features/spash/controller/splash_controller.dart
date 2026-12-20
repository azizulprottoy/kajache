import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../auth/controllers/login_controller.dart';
import '../../auth/controllers/register_controller.dart';

class SplashController extends GetxController {
  final _secureStorage = Get.find<SecureStorageService>();
  final _localStorage = Get.find<LocalStorageService>();

  Future<void> checkAuthState() async {
    var token = await _secureStorage.getToken();
    // Sessions saved before the checkbox existed have no flag; keep them
    if (token != null && _localStorage.read<bool>(rememberMeKey) == false) {
      await _secureStorage.deleteToken();
      token = null;
    }
    if (token != null && token.isNotEmpty && await _isStaffSession()) {
      // Staff accounts use the admin dashboard; drop sessions saved before
      // the app refused them at login
      await AppServices.clearSession(unregisterPush: false);
      token = null;
    }
    if (token != null && token.isNotEmpty) {
      AuthSession.signedIn.value = true;
      final userType = _localStorage.read<String>('user_type');
      Get.offAllNamed(AppRoutes.main, arguments: userType != null
          ? (userType == 'serviceProvider' ? UserType.serviceProvider : UserType.buyer)
          : UserType.buyer);
      PushNotificationService.to.onSignedIn();
    } else {
      // Guests browse the customer home; login is in the app bar
      AuthSession.signedIn.value = false;
      Get.offAllNamed(AppRoutes.main, arguments: UserType.buyer);
    }
  }

  /// True only when the server says the account is not a customer or
  /// technician. Offline / errors keep the session (checked again at login).
  Future<bool> _isStaffSession() async {
    try {
      final res = await ApiClient.instance
          .get('/profile/me')
          .timeout(const Duration(seconds: 5));
      final data = res.data is Map ? res.data['data'] : null;
      final model = data is Map ? data['roleModelName']?.toString() : null;
      return model != null &&
          model.isNotEmpty &&
          model != 'CustomerProfile' &&
          model != 'TechnicianProfile';
    } catch (_) {
      return false;
    }
  }
}