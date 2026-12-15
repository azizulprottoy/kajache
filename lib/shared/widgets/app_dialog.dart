import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

enum AppDialogType { success, error, warning, info }

/// The single popup style for the whole app: a centered rounded dialog with
/// a colored icon badge. Used for one-button messages (success/error/
/// warning/info) and for yes/no confirmations alike, so there's exactly one
/// "swal"-style widget instead of several different-looking ones.
class AppDialog extends StatelessWidget {
  final AppDialogType type;
  final String title;
  final String message;

  final String? yesText;
  final String? noText;

  final VoidCallback? onYes;
  final VoidCallback? onNo;
  final VoidCallback? onClose;

  /// Renders the yes/confirm button in the error color regardless of [type],
  /// for destructive confirmations (delete, logout, cancel booking, ...).
  final bool destructive;

  /// Shows the top-right close (x) button. Off for popups that must not be
  /// dismissed, such as a required app update.
  final bool showClose;

  const AppDialog({
    super.key,
    this.type = AppDialogType.success,
    required this.title,
    required this.message,
    this.onYes,
    this.onNo,
    this.onClose,
    this.yesText,
    this.noText,
    this.destructive = false,
    this.showClose = true,
  });

  Color get _accentColor {
    switch (type) {
      case AppDialogType.success:
        return AppColors.success;
      case AppDialogType.error:
        return AppColors.error;
      case AppDialogType.warning:
        return AppColors.warning;
      case AppDialogType.info:
        return AppColors.info;
    }
  }

  IconData get _icon {
    switch (type) {
      case AppDialogType.success:
        return Icons.check_rounded;
      case AppDialogType.error:
        return Icons.close_rounded;
      case AppDialogType.warning:
        return Icons.priority_high_rounded;
      case AppDialogType.info:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = _accentColor;

    final hasNoButton = noText != null && onNo != null;
    final hasYesButton = yesText != null && onYes != null;
    final hasAnyButton = hasNoButton || hasYesButton;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_icon, size: 40, color: accent),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.7),
                      height: 1.5,
                    ),
                  ),
                  if (hasAnyButton) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        if (hasNoButton)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onNo,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(noText!),
                            ),
                          ),
                        if (hasNoButton && hasYesButton)
                          const SizedBox(width: 12),
                        if (hasYesButton)
                          Expanded(
                            child: FilledButton(
                              onPressed: onYes,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                backgroundColor:
                                    destructive ? AppColors.error : null,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(yesText!),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (showClose) Positioned(
              top: 0,
              right: 0,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onClose ?? () => Navigator.of(context).pop(),
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.close,
                    size: 20,
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
