import 'package:get/get.dart';

import '../controllers/notification_controller.dart';

/// NotificationController lives for the whole app (registered in main.dart
/// for the bell badge); this only makes sure it exists.
class NotificationBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<NotificationController>()) {
      Get.put(NotificationController(), permanent: true);
    }
  }
}
