import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Enum for snackbar types
enum AppSnackbarType {
  success,
  error,
  warning,
  info,
}

/// Helper class for showing styled snackbars throughout the app
class AppSnackbar {
  AppSnackbar._();

  /// Shows a success snackbar
  static void showSuccess(
    BuildContext context, {
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    _show(
      context,
      message: message,
      title: title,
      type: AppSnackbarType.success,
      duration: duration,
      action: action,
    );
  }

  /// Shows an error snackbar
  static void showError(
    BuildContext context, {
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 4),
    SnackBarAction? action,
  }) {
    _show(
      context,
      message: message,
      title: title ?? 'Erro',
      type: AppSnackbarType.error,
      duration: duration,
      action: action,
    );
  }

  /// Shows a warning snackbar
  static void showWarning(
    BuildContext context, {
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    _show(
      context,
      message: message,
      title: title,
      type: AppSnackbarType.warning,
      duration: duration,
      action: action,
    );
  }

  /// Shows an info snackbar
  static void showInfo(
    BuildContext context, {
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    _show(
      context,
      message: message,
      title: title,
      type: AppSnackbarType.info,
      duration: duration,
      action: action,
    );
  }

  /// Shows offline indicator snackbar
  static void showOffline(BuildContext context) {
    _show(
      context,
      message: 'Voce esta offline. Alguns dados podem estar desatualizados.',
      title: 'Sem conexao',
      type: AppSnackbarType.warning,
      duration: const Duration(seconds: 5),
    );
  }

  /// Shows online indicator snackbar
  static void showOnline(BuildContext context) {
    _show(
      context,
      message: 'Conexao restaurada. Sincronizando dados...',
      title: 'Online',
      type: AppSnackbarType.success,
      duration: const Duration(seconds: 3),
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    String? title,
    required AppSnackbarType type,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
  }) {
    // Hide any existing snackbar
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final config = _getTypeConfig(type);

    final snackBar = SnackBar(
      content: Semantics(
        liveRegion: true,
        label: '${title ?? config.defaultTitle}: $message',
        child: Row(
          children: [
            Container(
              padding: AppSpacing.paddingSm,
              decoration: BoxDecoration(
                color: config.color.withValues(alpha: 0.2),
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Icon(
                config.icon,
                color: config.color,
                size: 20,
                semanticLabel: config.defaultTitle,
              ),
            ),
            AppSpacing.horizontalGapMd,
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(
                      title,
                      style: TextStyle(
                        color: config.textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    message,
                    style: TextStyle(
                      color: config.textColor.withValues(alpha: title != null ? 0.9 : 1.0),
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      backgroundColor: isDark
          ? config.backgroundColor.withValues(alpha: 0.95)
          : config.backgroundColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.borderRadiusMd,
        side: BorderSide(
          color: config.color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      margin: AppSpacing.paddingMd,
      duration: duration,
      action: action,
      dismissDirection: DismissDirection.horizontal,
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  static _SnackbarConfig _getTypeConfig(AppSnackbarType type) {
    switch (type) {
      case AppSnackbarType.success:
        return _SnackbarConfig(
          color: AppColors.success,
          backgroundColor: const Color(0xFF1A2E1A),
          textColor: Colors.white,
          icon: Iconsax.tick_circle,
          defaultTitle: 'Sucesso',
        );
      case AppSnackbarType.error:
        return _SnackbarConfig(
          color: AppColors.error,
          backgroundColor: const Color(0xFF2E1A1A),
          textColor: Colors.white,
          icon: Iconsax.close_circle,
          defaultTitle: 'Erro',
        );
      case AppSnackbarType.warning:
        return _SnackbarConfig(
          color: AppColors.warning,
          backgroundColor: const Color(0xFF2E2A1A),
          textColor: Colors.white,
          icon: Iconsax.warning_2,
          defaultTitle: 'Aviso',
        );
      case AppSnackbarType.info:
        return _SnackbarConfig(
          color: AppColors.info,
          backgroundColor: const Color(0xFF1A1E2E),
          textColor: Colors.white,
          icon: Iconsax.info_circle,
          defaultTitle: 'Info',
        );
    }
  }
}

class _SnackbarConfig {
  final Color color;
  final Color backgroundColor;
  final Color textColor;
  final IconData icon;
  final String defaultTitle;

  const _SnackbarConfig({
    required this.color,
    required this.backgroundColor,
    required this.textColor,
    required this.icon,
    required this.defaultTitle,
  });
}
