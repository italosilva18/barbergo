import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_button.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final String? buttonText;
  final VoidCallback? onButtonPressed;
  final double iconSize;
  final bool animate;
  final Widget? customIllustration;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.buttonText,
    this.onButtonPressed,
    this.iconSize = 80,
    this.animate = true,
    this.customIllustration,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    Widget content = Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: AppSpacing.paddingLg,
          child: Semantics(
            label: '$title. ${description ?? ""}',
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Custom illustration or default icon
                if (customIllustration != null)
                  customIllustration!
                else
                  _buildIconContainer(isDark),
                AppSpacing.verticalGapLg,
                Text(
                  title,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (description != null) ...[
                  AppSpacing.verticalGapSm,
                  Text(
                    description!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (buttonText != null && onButtonPressed != null) ...[
                  AppSpacing.verticalGapXl,
                  Semantics(
                    button: true,
                    label: buttonText,
                    child: AppButton(
                      text: buttonText!,
                      onPressed: onButtonPressed,
                      isFullWidth: false,
                      icon: Iconsax.add,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (animate) {
      content = content.animate().fadeIn(duration: 400.ms).scale(
        begin: const Offset(0.95, 0.95),
        end: const Offset(1, 1),
        duration: 400.ms,
        curve: Curves.easeOutCubic,
      );
    }

    return content;
  }

  Widget _buildIconContainer(bool isDark) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer decorative ring
        Container(
          width: iconSize + 60,
          height: iconSize + 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.1),
              width: 2,
            ),
          ),
        ),
        // Middle decorative ring
        Container(
          width: iconSize + 40,
          height: iconSize + 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
        ),
        // Icon container
        Container(
          padding: AppSpacing.paddingLg,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.1),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: AppColors.primary.withValues(alpha: 0.7),
            semanticLabel: title,
          ),
        ),
      ],
    ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scale(
      begin: const Offset(1, 1),
      end: const Offset(1.02, 1.02),
      duration: 2000.ms,
      curve: Curves.easeInOut,
    );
  }
}

// Predefined empty states
class NoAppointmentsEmpty extends StatelessWidget {
  final VoidCallback? onAddPressed;

  const NoAppointmentsEmpty({
    super.key,
    this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Iconsax.calendar,
      title: 'Nenhum agendamento',
      description: 'Você ainda não tem agendamentos.\nComece adicionando o primeiro!',
      buttonText: 'Novo Agendamento',
      onButtonPressed: onAddPressed,
    );
  }
}

class NoServicesEmpty extends StatelessWidget {
  final VoidCallback? onAddPressed;

  const NoServicesEmpty({
    super.key,
    this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Iconsax.scissor,
      title: 'Nenhum serviço',
      description: 'Cadastre os serviços oferecidos\npela sua barbearia.',
      buttonText: 'Novo Serviço',
      onButtonPressed: onAddPressed,
    );
  }
}

class NoCustomersEmpty extends StatelessWidget {
  final VoidCallback? onAddPressed;

  const NoCustomersEmpty({
    super.key,
    this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Iconsax.people,
      title: 'Nenhum cliente',
      description: 'Sua lista de clientes está vazia.\nAdicione seu primeiro cliente!',
      buttonText: 'Novo Cliente',
      onButtonPressed: onAddPressed,
    );
  }
}

class NoBarbersEmpty extends StatelessWidget {
  final VoidCallback? onAddPressed;

  const NoBarbersEmpty({
    super.key,
    this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Iconsax.user_octagon,
      title: 'Nenhum barbeiro',
      description: 'Cadastre os barbeiros\nda sua barbearia.',
      buttonText: 'Novo Barbeiro',
      onButtonPressed: onAddPressed,
    );
  }
}

// Error state
class ErrorState extends StatelessWidget {
  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  const ErrorState({
    super.key,
    this.title,
    this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: AppSpacing.paddingLg,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: AppSpacing.paddingLg,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Iconsax.warning_2,
                size: 64,
                color: AppColors.error.withValues(alpha: 0.7),
              ),
            ),
            AppSpacing.verticalGapLg,
            Text(
              title ?? 'Algo deu errado',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            AppSpacing.verticalGapSm,
            Text(
              message ?? 'Não foi possível carregar os dados.\nTente novamente.',
              style: textTheme.bodyMedium?.copyWith(
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              AppSpacing.verticalGapXl,
              AppButton(
                text: 'Tentar novamente',
                onPressed: onRetry,
                variant: AppButtonVariant.outline,
                isFullWidth: false,
                icon: Iconsax.refresh,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
