import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/update/app_update_service.dart';
import '../../auth/controllers/login_controller.dart';
import '../../auth/controllers/register_controller.dart';

class MainController extends GetxController with WidgetsBindingObserver {
  final _localStorage = Get.find<LocalStorageService>();

  final RxInt currentIndex = 1.obs;
  final Rx<UserType> userType = UserType.buyer.obs;

  bool get isBuyer => userType.value == UserType.buyer;
  bool get isServiceProvider => userType.value == UserType.serviceProvider;

  @override
  void onInit() {
    super.onInit();

    if (AuthSession.isGuest) {
      userType.value = UserType.buyer;
      return;
    }

    final arg = Get.arguments;
    if (arg is UserType) {
      userType.value = arg;
      _localStorage.write('user_type', arg.name);
      return;
    }

    final storedType = _localStorage.read<String>('user_type');
    if (storedType == UserType.serviceProvider.name) {
      userType.value = UserType.serviceProvider;
    } else {
      userType.value = UserType.buyer;
    }

    _cacheUserAvatar();
  }

  @override
  void onReady() {
    super.onReady();
    WidgetsBinding.instance.addObserver(this);
    // Once the home screen is up: "new version available" popup if needed
    AppUpdateService.checkForUpdate();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check whenever the app comes back to the foreground, so the popup
    // keeps reappearing until the installed build actually matches.
    if (state == AppLifecycleState.resumed) {
      AppUpdateService.checkForUpdate();
    }
  }

  Future<void> _cacheUserAvatar() async {
    if (_localStorage.read<String>('user_avatar') != null) return;
    try {
      final res = await ApiClient.instance.get('/profile/me');
      final data = res.data is Map ? res.data['data'] : null;
      if (data == null) return;
      final detail = data['profileDetail'] is Map ? data['profileDetail'] : null;
      final avatar = detail?['avatar']?.toString() ?? '';
      if (avatar.isNotEmpty) {
        _localStorage.write('user_avatar', avatar);
      }
    } catch (_) {}
  }

  static const _menuTabIndex = 2;

  void changeNavIndex(int index) {
    // The menu is all account pages (profile, bookings, ...)
    if (index == _menuTabIndex && !AuthSession.requireLogin()) return;
    currentIndex.value = index;
  }
}