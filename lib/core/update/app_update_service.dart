import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../shared/widgets/app_dialog.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../storage/local_storage_service.dart';
import '../utils/localized_text.dart';
import '../utils/safe_links.dart';
import '../utils/translation_keys.dart';

/// Shows the "new version available" popup that staff control from the
/// dashboard's App Version page.
///
/// The app's build number (the `+9` in pubspec's `1.0.9+9`) is compared to
/// the published one: below the minimum build, the popup can't be closed;
/// below the latest build, it offers "Later", and asks again a day later.
class AppUpdateService {
  AppUpdateService._();

  static const _dismissedKey = 'update_prompt_dismissed';
  static const _remindAfter = Duration(days: 1);

  /// Re-run on every app open/resume, not just once per launch: a forced
  /// update must keep blocking the app until the build actually matches,
  /// and an optional one should re-offer once its day-long snooze expires.
  static Future<void> checkForUpdate() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    if (Get.isDialogOpen ?? false) return;

    try {
      final res = await ApiClient.instance.get(ApiEndpoints.appVersion);
      final data = res.data is Map ? res.data['data'] : null;
      if (data is! Map || data['enabled'] != true) return;

      final platform = data[Platform.isIOS ? 'ios' : 'android'];
      if (platform is! Map) return;
      final latestBuild = _toInt(platform['latestBuild']);
      final minBuild = _toInt(platform['minBuild']);
      final storeUrl = platform['storeUrl']?.toString() ?? '';
      if (latestBuild <= 0 || storeUrl.isEmpty) return;

      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      if (currentBuild <= 0 || currentBuild >= latestBuild) return;

      final forced = currentBuild < minBuild;
      if (!forced && _recentlyDismissed(latestBuild)) return;

      _showDialog(
        forced: forced,
        latestBuild: latestBuild,
        latestVersion: platform['latestVersion']?.toString() ?? '',
        storeUrl: storeUrl,
        title: data['title'],
        message: data['message'],
      );
    } catch (e) {
      // Never block the app because the version check failed
      debugPrint('App update check failed: $e');
    }
  }

  static int _toInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  static String _localized(dynamic value) {
    if (value is! Map) return '';
    return LocalizedText.pick(value['EN']?.toString() ?? '', value['BN']?.toString());
  }

  static bool _recentlyDismissed(int latestBuild) {
    final saved = Get.find<LocalStorageService>().read<Map>(_dismissedKey);
    if (saved == null || _toInt(saved['build']) != latestBuild) return false;
    final at = DateTime.tryParse(saved['at']?.toString() ?? '');
    return at != null && DateTime.now().difference(at) < _remindAfter;
  }

  static void _showDialog({
    required bool forced,
    required int latestBuild,
    required String latestVersion,
    required String storeUrl,
    required dynamic title,
    required dynamic message,
  }) {
    final customTitle = _localized(title);
    final customMessage = _localized(message);
    final defaultMessage = forced
        ? TKeys.updateRequiredMessage.tr
        : (latestVersion.isEmpty
            ? TKeys.updateAvailableMessageNoVersion.tr
            : TKeys.updateAvailableMessage.trParams({'version': latestVersion}));

    void close() {
      if (Get.isDialogOpen ?? false) Get.back();
    }

    Future<void> update() async {
      final opened = await launchSafeUrl(storeUrl);
      // A forced update stays on screen until the new version is installed
      if (opened && !forced) close();
    }

    final dialog = Get.dialog(
      PopScope(
        canPop: !forced,
        child: AppDialog(
          type: forced ? AppDialogType.warning : AppDialogType.info,
          title: customTitle.isNotEmpty
              ? customTitle
              : (forced ? TKeys.updateRequiredTitle.tr : TKeys.updateAvailableTitle.tr),
          message: customMessage.isNotEmpty ? customMessage : defaultMessage,
          yesText: TKeys.updateNow.tr,
          onYes: update,
          noText: forced ? null : TKeys.later.tr,
          onNo: forced ? null : close,
          showClose: !forced,
          onClose: close,
        ),
      ),
      barrierDismissible: !forced,
    );

    // However the optional popup was closed (Later, X, back, tap outside,
    // or Update), ask again only after a day or for a newer build.
    if (!forced) {
      dialog.then((_) => Get.find<LocalStorageService>().write(_dismissedKey, {
            'build': latestBuild,
            'at': DateTime.now().toIso8601String(),
          }));
    }
  }
}
