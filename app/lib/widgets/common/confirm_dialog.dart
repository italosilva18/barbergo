import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Enum for dialog types with different visual styles
enum ConfirmDialogType {
  /// Red destructive action (delete, remove)
  destructive,
  /// Yellow warning action (logout, cancel)
  warning,
  /// Blue info/confirmation action
  info,
  /// Green success confirmation
  success,
}

/// A premium styled confirmation dialog with accessibility support
class ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmText;
  final String cancelText;
  final ConfirmDialogType type;
  final IconData? icon;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = 'Confirmar',
    this.cancelText = 'Cancelar',
    this.type = ConfirmDialogType.destructive,
    this.icon,
    this.onConfirm,
    this.onCancel,
  });

  /// Shows the dialog and returns true if confirmed, false otherwise
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirmar',
    String cancelText = 'Cancelar',
    ConfirmDialogType type = ConfirmDialogType.destructive,
    IconData? icon,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ConfirmDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        type: type,
        icon: icon,
      ),
    );
    return result ?? false;
  }

  /// Convenience method for delete confirmation
  static Future<bool> showDelete({
    required BuildContext context,
    required String itemName,
    String? customMessage,
  }) {
    return show(
      context: context,
      title: 'Excluir $itemName',
      message: customMessage ?? 'Tem certeza que deseja excluir este $itemName? Esta acao nao pode ser desfeita.',
      confirmText: 'Excluir',
      cancelText: 'Cancelar',
      type: ConfirmDialogType.destructive,
      icon: Iconsax.trash,
    );
  }

  /// Convenience method for logout confirmation
  static Future<bool> showLogout(BuildContext context) {
    return show(
      context: context,
      title: 'Sair da conta',
      message: 'Tem certeza que deseja sair? Voce precisara fazer login novamente.',
      confirmText: 'Sair',
      cancelText: 'Cancelar',
      type: ConfirmDialogType.warning,
      icon: Iconsax.logout,
    );
  }

  /// Convenience method for discard changes confirmation
  static Future<bool> showDiscardChanges(BuildContext context) {
    return show(
      context: context,
      title: 'Descartar alteracoes',
      message: 'Voce tem alteracoes nao salvas. Deseja descarta-las?',
      confirmText: 'Descartar',
      cancelText: 'Continuar editando',
      type: ConfirmDialogType.warning,
      icon: Iconsax.close_circle,
    );
  }

  Color _getTypeColor() {
    switch (type) {
      case ConfirmDialogType.destructive:
        return AppColors.error;
      case ConfirmDialogType.warning:
        return AppColors.warning;
      case ConfirmDialogType.info:
        return AppColors.info;
      case ConfirmDialogType.success:
        return AppColors.success;
    }
  }

  IconData _getTypeIcon() {
    if (icon != null) return icon!;
    switch (type) {
      case ConfirmDialogType.destructive:
        return Iconsax.trash;
      case ConfirmDialogType.warning:
        return Iconsax.warning_2;
      case ConfirmDialogType.info:
        return Iconsax.info_circle;
      case ConfirmDialogType.success:
        return Iconsax.tick_circle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final typeColor = _getTypeColor();
    final typeIcon = _getTypeIcon();

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Semantics(
        label: 'Dialogo de confirmacao: $title',
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: AppSpacing.borderRadiusLg,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon header
              Container(
                width: double.infinity,
                padding: AppSpacing.paddingLg,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(AppSpacing.radiusLg),
                    topRight: Radius.circular(AppSpacing.radiusLg),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: AppSpacing.paddingMd,
                      decoration: BoxDecoration(
                        color: typeColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        typeIcon,
                        color: typeColor,
                        size: 32,
                        semanticLabel: 'Icone de $title',
                      ),
                    ).animate().scale(
                      duration: 300.ms,
                      curve: Curves.elasticOut,
                    ),
                    AppSpacing.verticalGapMd,
                    Text(
                      title,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              // Message
              Padding(
                padding: AppSpacing.paddingLg,
                child: Text(
                  message,
                  style: textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              // Actions
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: cancelText,
                        child: TextButton(
                          onPressed: () {
                            onCancel?.call();
                            Navigator.of(context).pop(false);
                          },
                          style: TextButton.styleFrom(
                            padding: AppSpacing.paddingVerticalMd,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.borderRadiusMd,
                              side: BorderSide(
                                color: isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight,
                              ),
                            ),
                          ),
                          child: Text(
                            cancelText,
                            style: textTheme.labelLarge?.copyWith(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ),
                      ),
                    ),
                    AppSpacing.horizontalGapMd,
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: confirmText,
                        child: ElevatedButton(
                          onPressed: () {
                            onConfirm?.call();
                            Navigator.of(context).pop(true);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: typeColor,
                            foregroundColor: Colors.white,
                            padding: AppSpacing.paddingVerticalMd,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.borderRadiusMd,
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            confirmText,
                            style: textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 200.ms).scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1, 1),
          duration: 200.ms,
          curve: Curves.easeOutBack,
        ),
      ),
    );
  }
}
