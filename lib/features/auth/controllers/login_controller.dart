import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kaj_ache/features/auth/controllers/register_controller.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/error/api_error.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/utils/app_services.dart';
import '../../../core/utils/translation_keys.dart';
import '../models/register_request_model.dart';
import '../models/register_response_model.dart';
import '../repository/auth_repository.dart';



const rememberMeKey = 'remember_me';

/// Stores the session from a successful login response (password or Google)
/// and opens the main screen for the user's role.
///
/// Like the web (LoginView.jsx / accountRole.js), only customer and
/// technician accounts may use the app: any other role (admin, staff) is
/// refused with a message and nothing is stored. Returns false in that case.
Future<bool> completeSignIn(
  LoginResponseModel response, {
  required bool rememberMe,
}) async {
  final roleTitle = response.user.role?.title.isNotEmpty == true
      ? response.user.role!.title
      : response.user.roleModelName;

  final userType = _resolveUserType(response.user);
  if (userType == null) {
    AppServices.showError(TKeys.staffAccountNotAllowed.tr);
    return false;
  }

  final secureStorage = Get.find<SecureStorageService>();
  final localStorage = Get.find<LocalStorageService>();

  await secureStorage.saveToken(response.token);

  localStorage.write('user_id', response.user.id);
  localStorage.write('user_email', response.user.email);
  localStorage.write('username', response.user.username);
  localStorage.write('role_title', roleTitle);
  localStorage.write('user_type', userType.name);
  // Without "remember me" the session ends on the next app launch
  localStorage.write(rememberMeKey, rememberMe);

  Get.offAllNamed(
    AppRoutes.main,
    arguments: userType,
  );
  PushNotificationService.to.onSignedIn();
  return true;
}

class LoginController extends GetxController {
  final _authRepository = Get.find<AuthRepository>();

  final RxBool isLoading = false.obs;

  final inputController = TextEditingController();
  final passwordController = TextEditingController();

  final RxBool obscurePassword = true.obs;
  final RxBool rememberMe = false.obs;

  void toggleObscurePassword() {
    obscurePassword.value = !obscurePassword.value;
  }

  Future<void> login(GlobalKey<FormState> formKey) async {
    if (formKey.currentState?.validate() != true) return;

    FocusManager.instance.primaryFocus?.unfocus();

    try {
      isLoading.value = true;

      final request = LoginRequestModel(
        email: inputController.text.trim().toLowerCase(),
        password: passwordController.text,
        rememberMe: rememberMe.value,
      );

      final response = await _authRepository.login(request);

      if (!response.success) {
        AppServices.showError(
          response.message.isNotEmpty ? response.message : TKeys.loginFailed.tr,
        );
        return;
      }

      await completeSignIn(response, rememberMe: rememberMe.value);
    } catch (e) {
      AppServices.showError(apiErrorMessage(e, fallback: TKeys.loginFailed.tr));
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    inputController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
/// customer -> buyer, technician -> serviceProvider, anything else -> null
/// (same rule as the web's resolveAccountRole).
UserType? _resolveUserType(LoginUserModel user) {
  if (user.roleModelName == 'CustomerProfile') return UserType.buyer;
  if (user.roleModelName == 'TechnicianProfile') {
    return UserType.serviceProvider;
  }
  switch (user.role?.title.toLowerCase()) {
    case 'customer':
      return UserType.buyer;
    case 'technician':
      return UserType.serviceProvider;
    default:
      return null;
  }
}