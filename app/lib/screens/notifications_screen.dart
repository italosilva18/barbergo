import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_loading.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/common/gradient_background.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _notificationService = NotificationService();
  final _scrollController = ScrollController();

  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _currentPage = 1;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMoreNotifications();
    }
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _currentPage = 1;
    });

    try {
      final response = await _notificationService.getNotifications(page: 1);
      if (mounted) {
        setState(() {
          _notifications = response.notifications;
          _hasMore = response.hasMore;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  Future<void> _loadMoreNotifications() async {
    if (_isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    try {
      final response = await _notificationService.getNotifications(
        page: _currentPage + 1,
      );
      if (mounted) {
        setState(() {
          _notifications.addAll(response.notifications);
          _currentPage++;
          _hasMore = response.hasMore;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
        _showSnackBar('Erro ao carregar mais notificacoes', isError: true);
      }
    }
  }

  Future<void> _markAsRead(NotificationModel notification) async {
    if (notification.isRead) return;

    try {
      await _notificationService.markAsRead(notification.id);
      if (mounted) {
        setState(() {
          final index = _notifications.indexWhere((n) => n.id == notification.id);
          if (index != -1) {
            _notifications[index] = notification.copyWith(
              isRead: true,
              readAt: DateTime.now(),
            );
          }
        });
      }
    } catch (e) {
      _showSnackBar('Erro ao marcar como lida', isError: true);
    }
  }

  Future<void> _markAllAsRead() async {
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    if (unreadCount == 0) {
      _showSnackBar('Todas notificacoes ja estao lidas');
      return;
    }

    try {
      await _notificationService.markAllAsRead();
      if (mounted) {
        setState(() {
          _notifications = _notifications.map((n) {
            return n.copyWith(isRead: true, readAt: DateTime.now());
          }).toList();
        });
        _showSnackBar('$unreadCount notificacoes marcadas como lidas');
      }
    } catch (e) {
      _showSnackBar('Erro ao marcar todas como lidas', isError: true);
    }
  }

  Future<void> _deleteNotification(NotificationModel notification) async {
    // Optimistic update
    final index = _notifications.indexOf(notification);
    setState(() {
      _notifications.removeAt(index);
    });

    try {
      await _notificationService.deleteNotification(notification.id);
      if (mounted) {
        _showSnackBar('Notificacao removida');
      }
    } catch (e) {
      // Revert on error
      if (mounted) {
        setState(() {
          _notifications.insert(index, notification);
        });
        _showSnackBar('Erro ao remover notificacao', isError: true);
      }
    }
  }

  void _handleNotificationTap(NotificationModel notification) {
    // Mark as read
    _markAsRead(notification);

    // Navigate to related content if available
    if (notification.hasRelatedContent) {
      _navigateToRelated(notification);
    }
  }

  void _navigateToRelated(NotificationModel notification) {
    if (notification.relatedType == 'appointment' && notification.relatedId != null) {
      // Navigate to appointment details
      // Navigator.of(context).push(...)
      _showSnackBar('Abrindo agendamento #${notification.relatedId}');
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.borderRadiusSm,
        ),
        margin: AppSpacing.paddingMd,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Notificacoes',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            if (_notifications.isNotEmpty)
              IconButton(
                onPressed: _markAllAsRead,
                icon: const Icon(Iconsax.tick_circle),
                tooltip: 'Marcar todas como lidas',
                color: AppColors.primary,
              ),
          ],
        ),
        body: _buildBody(isDark, textTheme),
      ),
    );
  }

  Widget _buildBody(bool isDark, TextTheme textTheme) {
    if (_isLoading) {
      return _buildShimmerList();
    }

    if (_hasError) {
      return ErrorState(
        title: 'Erro ao carregar',
        message: _errorMessage,
        onRetry: _loadNotifications,
      );
    }

    if (_notifications.isEmpty) {
      return const _NoNotificationsEmpty();
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      color: AppColors.primary,
      child: ListView.builder(
        controller: _scrollController,
        padding: AppSpacing.screenPadding,
        itemCount: _notifications.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _notifications.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: AppLoading(size: 30)),
            );
          }

          final notification = _notifications[index];
          return _NotificationCard(
            notification: notification,
            onTap: () => _handleNotificationTap(notification),
            onDismissed: () => _deleteNotification(notification),
          ).animate().fadeIn(
                duration: 400.ms,
                delay: (50 * index).ms,
              );
        },
      ),
    );
  }

  Widget _buildShimmerList() {
    return Padding(
      padding: AppSpacing.screenPadding,
      child: Column(
        children: List.generate(
          6,
          (index) => const ShimmerNotificationCard(),
        ),
      ),
    );
  }
}

/// Individual notification card with swipe-to-delete
class _NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;
  final VoidCallback onDismissed;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onDismissed,
  });

  IconData _getIconForType(String type) {
    switch (type) {
      case 'appointment_reminder':
        return Iconsax.clock;
      case 'appointment_confirmed':
        return Iconsax.tick_circle;
      case 'appointment_cancelled':
        return Iconsax.close_circle;
      case 'system':
      default:
        return Iconsax.notification;
    }
  }

  Color _getColorForType(String type, bool isDark) {
    switch (type) {
      case 'appointment_reminder':
        return AppColors.warning;
      case 'appointment_confirmed':
        return AppColors.success;
      case 'appointment_cancelled':
        return AppColors.error;
      case 'system':
      default:
        return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final iconColor = _getColorForType(notification.type, isDark);

    return Dismissible(
      key: Key('notification_${notification.id}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: AppSpacing.borderRadiusMd,
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        child: const Icon(
          Iconsax.trash,
          color: Colors.white,
        ),
      ),
      child: AppCard(
        variant: notification.isRead
            ? AppCardVariant.filled
            : AppCardVariant.outlined,
        showGoldBorder: !notification.isRead,
        onTap: onTap,
        padding: AppSpacing.paddingMd,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon container
            Container(
              padding: AppSpacing.paddingSm,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: AppSpacing.borderRadiusSm,
              ),
              child: Icon(
                _getIconForType(notification.type),
                color: iconColor,
                size: 24,
              ),
            ),
            AppSpacing.horizontalGapMd,
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: notification.isRead
                                ? FontWeight.w500
                                : FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  AppSpacing.verticalGapXs,
                  Text(
                    notification.message,
                    style: textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  AppSpacing.verticalGapSm,
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: iconColor.withOpacity(0.1),
                          borderRadius: AppSpacing.borderRadiusFull,
                        ),
                        child: Text(
                          notification.typeLabel,
                          style: textTheme.labelSmall?.copyWith(
                            color: iconColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Iconsax.clock,
                        size: 12,
                        color: isDark
                            ? AppColors.textTertiaryDark
                            : AppColors.textTertiaryLight,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        notification.formattedDate,
                        style: textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? AppColors.textTertiaryDark
                              : AppColors.textTertiaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Arrow for related content
            if (notification.hasRelatedContent) ...[
              AppSpacing.horizontalGapSm,
              Icon(
                Iconsax.arrow_right_3,
                size: 16,
                color: isDark ? AppColors.iconDark : AppColors.iconLight,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty state for no notifications
class _NoNotificationsEmpty extends StatelessWidget {
  const _NoNotificationsEmpty();

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Iconsax.notification,
      title: 'Nenhuma notificacao',
      description: 'Voce nao tem notificacoes no momento.\nQuando houver novidades, voce vera aqui!',
    );
  }
}

/// Shimmer loading card for notifications
class ShimmerNotificationCard extends StatelessWidget {
  const ShimmerNotificationCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShimmerListItem(
      margin: EdgeInsets.symmetric(vertical: AppSpacing.sm),
    );
  }
}
