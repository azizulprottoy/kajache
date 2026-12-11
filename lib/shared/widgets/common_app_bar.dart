import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/controller/local_controller.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/utils/translation_keys.dart';
import '../../app/routes/app_routes.dart';
import '../../features/notifications/controllers/notification_controller.dart';

class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showLanguageToggle;
  final bool showBack;
  /// Shows a Login button in place of the bell while browsing as a guest.
  final bool showLoginButton;
  /// The notifications bell; off on the notifications page itself.
  final bool showBell;

  const CommonAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.actions,
    this.showLanguageToggle = true,
    this.showBack = false,
    this.showLoginButton = false,
    this.showBell = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme            = Theme.of(context);
    final colorScheme      = theme.colorScheme;
    final localeController = Get.find<LocaleController>();

    return AppBar(
      backgroundColor: colorScheme.surface,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: (showBack || Navigator.canPop(context)) ? 0 : NavigationToolbar.kMiddleSpacing,
      leadingWidth: showBack ? 32 : null,
      leading: (showBack || Navigator.canPop(context))
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: BackButton(
                color: colorScheme.onSurface,
                style: ButtonStyle(
                  iconSize: WidgetStateProperty.all(18),
                ),
              ),
            )
          : null,

      title: title != null
          ? Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 45,
            fit: BoxFit.contain,
          )
        ],
      )
          : null,

      actions: [
        if (showLanguageToggle)
          Obx(() {
            final isBengali = localeController.isBengali;
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade100),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LangOption(
                    label: 'EN',
                    isSelected: !isBengali,
                    onTap: localeController.setEnglish,
                    colorScheme: colorScheme,
                    theme: theme,
                    isLeft: true,
                  ),
                  _LangOption(
                    label: 'বাং',
                    isSelected: isBengali,
                    onTap: localeController.setBengali,
                    colorScheme: colorScheme,
                    theme: theme,
                    isLeft: false,
                  ),
                ],
              ),
            );
          }),


        // Obx only when the login button is enabled: an Obx that reads no
        // observable throws GetX's "improper use" error.
        if (showLoginButton)
          Obx(() => AuthSession.isGuest
              ? Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilledButton(
                    onPressed: AuthSession.requireLogin,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 36),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(TKeys.login.tr),
                  ),
                )
              : showBell
                  ? const _NotificationBell()
                  : const SizedBox.shrink())
        else if (showBell)
          const _NotificationBell(),
        ...?actions,


        const SizedBox(width: 4),
      ],
    );
  }
}

/// Opens the notifications page, with a red badge for unread ones.
/// Guests are sent to login instead.
class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final signedIn = AuthSession.signedIn.value;
      final count = signedIn && Get.isRegistered<NotificationController>()
          ? NotificationController.to.unreadCount.value
          : 0;

      return IconButton(
        tooltip: TKeys.notifications.tr,
        onPressed: () {
          if (AuthSession.requireLogin()) Get.toNamed(AppRoutes.notifications);
        },
        icon: Badge(
          isLabelVisible: count > 0,
          backgroundColor: colorScheme.error,
          label: Text(count > 99 ? '99+' : '$count'),
          child: Icon(
            count > 0 ? Icons.notifications_rounded : Icons.notifications_outlined,
            color: colorScheme.onSurface,
          ),
        ),
      );
    });
  }
}

class _LangOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;
  final ThemeData theme;
  final bool isLeft;

  const _LangOption({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colorScheme,
    required this.theme,
    required this.isLeft,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.horizontal(
            left:  isLeft  ? const Radius.circular(20) : Radius.zero,
            right: !isLeft ? const Radius.circular(20) : Radius.zero,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [

            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}