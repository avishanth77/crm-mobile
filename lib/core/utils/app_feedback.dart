import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

enum FeedbackType { success, error, warning, info }

/// Centralized toast/snackbar and modal dialog helpers.
class AppFeedback {
  AppFeedback._();

  static void showToast(
    BuildContext context,
    String message, {
    FeedbackType type = FeedbackType.info,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final config = _typeConfig(type);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: config.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(config.icon, size: 16, color: config.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> showAlert(
    BuildContext context, {
    required String title,
    String? message,
    FeedbackType type = FeedbackType.info,
    String buttonText = 'OK',
  }) {
    final config = _typeConfig(type);
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: config.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(config.icon, size: 30, color: config.color),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (message != null && message.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<bool> showConfirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Confirm',
    String cancelText = 'Cancel',
    FeedbackType type = FeedbackType.warning,
  }) async {
    final config = _typeConfig(type);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: config.bg,
                shape: BoxShape.circle,
              ),
              child: Icon(config.icon, size: 30, color: config.color),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(cancelText),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: type == FeedbackType.error
                          ? AppColors.danger
                          : AppColors.primary,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(confirmText),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return result ?? false;
  }

  static _FeedbackConfig _typeConfig(FeedbackType type) {
    switch (type) {
      case FeedbackType.success:
        return const _FeedbackConfig(
          icon: Icons.check_circle_rounded,
          color: AppColors.primary,
          bg: AppColors.primaryLight,
        );
      case FeedbackType.error:
        return const _FeedbackConfig(
          icon: Icons.cancel_rounded,
          color: AppColors.danger,
          bg: AppColors.dangerBg,
        );
      case FeedbackType.warning:
        return const _FeedbackConfig(
          icon: Icons.warning_rounded,
          color: AppColors.warning,
          bg: AppColors.warningBg,
        );
      case FeedbackType.info:
        return const _FeedbackConfig(
          icon: Icons.info_rounded,
          color: AppColors.secondary,
          bg: AppColors.secondaryLight,
        );
    }
  }
}

class _FeedbackConfig {
  final IconData icon;
  final Color color;
  final Color bg;
  const _FeedbackConfig({
    required this.icon,
    required this.color,
    required this.bg,
  });
}
