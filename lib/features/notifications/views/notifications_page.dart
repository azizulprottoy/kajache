import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/translation_keys.dart';
import '../../../shared/widgets/common_app_bar.dart';
import '../../../shared/widgets/error_widget.dart';
import '../controllers/notification_controller.dart';
import '../models/notification_model.dart';

/// The bell's inbox: newest first, unread ones highlighted. Tapping one
/// marks it read and opens what it is about.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final controller = NotificationController.to;

  @override
  void initState() {
    super.initState();
    controller.fetch();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: CommonAppBar(
        title: TKeys.notifications.tr,
        showLanguageToggle: true,
        showBell: false,
      ),
      body: Column(
        children: [
          // Title and "Mark all as read"
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    TKeys.notifications.tr,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                Obx(() => controller.unreadCount.value > 0
                    ? TextButton.icon(
                        onPressed: controller.markAllRead,
                        icon: const Icon(Icons.done_all_rounded, size: 18),
                        label: Text(TKeys.markAllRead.tr),
                      )
                    : const SizedBox(height: 48)),
              ],
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.notifications.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              final error = controller.errorMessage.value;
              if (error != null && controller.notifications.isEmpty) {
                return _Scrollable(
                  onRefresh: controller.fetch,
                  child: AppErrorWidget(
                    type: ErrorType.general,
                    title: TKeys.notificationsLoadFailed.tr,
                    message: error,
                    actionLabel: TKeys.retry.tr,
                    onAction: controller.fetch,
                  ),
                );
              }

              if (controller.notifications.isEmpty) {
                return _Scrollable(
                  onRefresh: controller.fetch,
                  child: _Empty(colorScheme: colorScheme, theme: theme),
                );
              }

              final items = controller.notifications;
              return RefreshIndicator(
                onRefresh: controller.fetch,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _NotificationTile(
                    notification: items[i],
                    onTap: () => controller.open(items[i]),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  static IconData _iconFor(String type) {
    switch (type) {
      case 'booking':
        return Icons.event_note_outlined;
      case 'bid_chat':
        return Icons.chat_bubble_outline_rounded;
      case 'instant_service':
        return Icons.bolt_outlined;
      case 'recruitment':
        return Icons.badge_outlined;
      case 'support_chat':
        return Icons.support_agent_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final unread = !notification.isRead;

    return Material(
      color: unread
          ? colorScheme.primary.withValues(alpha: 0.06)
          : colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: unread
              ? colorScheme.primary.withValues(alpha: 0.25)
              : colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: unread ? 0.14 : 0.07),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _iconFor(notification.type),
                  size: 22,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colorScheme.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (notification.message.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        notification.message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (notification.createdAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _timeAgo(notification.createdAt!),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Just now", "5m ago", "3h ago", "2d ago", then the date.
  static String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return TKeys.timeJustNow.tr;
    if (diff.inHours < 1) {
      return TKeys.timeMinutesAgo.trParams({'n': '${diff.inMinutes}'});
    }
    if (diff.inDays < 1) {
      return TKeys.timeHoursAgo.trParams({'n': '${diff.inHours}'});
    }
    if (diff.inDays < 7) {
      return TKeys.timeDaysAgo.trParams({'n': '${diff.inDays}'});
    }
    return DateFormat('d MMM yyyy').format(time);
  }
}

class _Empty extends StatelessWidget {
  final ColorScheme colorScheme;
  final ThemeData theme;

  const _Empty({required this.colorScheme, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 80),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.notifications_none_rounded,
              size: 36,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            TKeys.noNotifications.tr,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            TKeys.noNotificationsHint.tr,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pull-to-refresh around a non-list (empty or error) state.
class _Scrollable extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const _Scrollable({required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [child],
      ),
    );
  }
}
