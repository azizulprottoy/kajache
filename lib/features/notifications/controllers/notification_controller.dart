import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/error/api_error.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../../core/utils/app_services.dart';
import '../models/notification_model.dart';
import '../repository/notification_repository.dart';

/// The notification inbox and the bell's unread badge. Registered once for
/// the whole app (main.dart), so the badge is the same on every screen.
///
/// The unread count is refreshed on login, when the app comes back to the
/// foreground, and when a push arrives; it is cleared on logout.
class NotificationController extends GetxController {
  static NotificationController get to => Get.find();

  final _repository = NotificationRepository();

  final notifications = <AppNotification>[].obs;
  final unreadCount = 0.obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  Worker? _authWorker;
  AppLifecycleListener? _lifecycle;

  @override
  void onInit() {
    super.onInit();
    _authWorker = ever<bool>(AuthSession.signedIn, (signedIn) {
      if (signedIn) {
        refreshUnreadCount();
      } else {
        _clear();
      }
    });
    if (AuthSession.signedIn.value) refreshUnreadCount();

    _lifecycle = AppLifecycleListener(onResume: refreshUnreadCount);

    final push = PushNotificationService.to;
    push.onPushReceived = _onPushReceived;
    push.onPushOpened = _onPushOpened;
  }

  @override
  void onClose() {
    _authWorker?.dispose();
    _lifecycle?.dispose();
    super.onClose();
  }

  Future<void> refreshUnreadCount() async {
    if (!AuthSession.signedIn.value) return;
    try {
      unreadCount.value = await _repository.getUnreadCount();
    } catch (_) {
      // The badge is a hint; keep the last value when offline.
    }
  }

  /// Loads the inbox. Keeps the current list on a failed refresh.
  Future<void> fetch() async {
    if (!AuthSession.signedIn.value) return;
    if (notifications.isEmpty) isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _repository.getMine();
      notifications.assignAll(result.items);
      unreadCount.value = result.unread;
    } catch (e) {
      if (notifications.isEmpty) {
        errorMessage.value = apiErrorMessage(e);
      } else {
        AppServices.showApiError(e);
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Marks it read and opens the screen it is about (if any).
  void open(AppNotification notification) {
    markRead(notification);
    if (notification.type.isNotEmpty) {
      PushNotificationService.to.openFromData(notification.data);
    }
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    _setRead(notification.id);
    try {
      await _repository.markRead(notification.id);
    } catch (_) {
      // Shown as read here; the server catches up on the next refresh.
    }
  }

  Future<void> markAllRead() async {
    if (unreadCount.value == 0 && notifications.every((n) => n.isRead)) return;
    final before = notifications.toList();
    final unreadBefore = unreadCount.value;
    notifications.assignAll(before.map((n) => n.isRead ? n : n.copyWith(isRead: true)));
    unreadCount.value = 0;
    try {
      await _repository.markAllRead();
    } catch (e) {
      notifications.assignAll(before);
      unreadCount.value = unreadBefore;
      AppServices.showApiError(e);
    }
  }

  void _setRead(String id) {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index != -1 && !notifications[index].isRead) {
      notifications[index] = notifications[index].copyWith(isRead: true);
    }
    if (unreadCount.value > 0) unreadCount.value--;
  }

  /// A push arrived while the app is open: update the badge, and the list
  /// if it has been loaded.
  void _onPushReceived() {
    if (notifications.isNotEmpty) {
      fetch();
    } else {
      refreshUnreadCount();
    }
  }

  /// A push was tapped: it was read, wherever it is in the list.
  void _onPushOpened(Map<String, dynamic> data) {
    final id = data['notificationId']?.toString();
    if (id == null || id.isEmpty || !AuthSession.signedIn.value) return;
    final known = notifications.firstWhereOrNull((n) => n.id == id);
    if (known != null) {
      markRead(known);
    } else {
      _repository.markRead(id).then((_) => refreshUnreadCount()).catchError((_) {});
    }
  }

  void _clear() {
    notifications.clear();
    unreadCount.value = 0;
    errorMessage.value = null;
  }
}
