import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:iconsax/iconsax.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../utils/connectivity_service.dart';
import '../../services/cache_service.dart';

/// A banner that shows when the app is offline
/// Can be placed at the top of screens or in the app bar
class OfflineIndicator extends StatefulWidget {
  final Widget child;
  final bool showBanner;
  final VoidCallback? onRetry;

  const OfflineIndicator({
    super.key,
    required this.child,
    this.showBanner = true,
    this.onRetry,
  });

  @override
  State<OfflineIndicator> createState() => _OfflineIndicatorState();
}

class _OfflineIndicatorState extends State<OfflineIndicator> {
  late StreamSubscription<bool> _subscription;
  bool _isOnline = true;
  bool _wasOffline = false;
  String _lastSync = '';

  @override
  void initState() {
    super.initState();
    _isOnline = ConnectivityService().isOnline;
    _subscription = ConnectivityService()
        .connectivityStream
        .listen(_onConnectivityChanged);
    _loadLastSync();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  void _onConnectivityChanged(bool isOnline) {
    if (mounted) {
      setState(() {
        _wasOffline = !_isOnline && isOnline;
        _isOnline = isOnline;
      });

      // Auto-hide the "back online" message after 3 seconds
      if (_wasOffline) {
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() => _wasOffline = false);
          }
        });
      }
    }
  }

  Future<void> _loadLastSync() async {
    final lastSync = await CacheService().getFormattedLastSyncTime();
    if (mounted) {
      setState(() => _lastSync = lastSync);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.showBanner) return widget.child;

    return Column(
      children: [
        // Offline banner
        AnimatedSize(
          duration: AppSpacing.durationMedium,
          curve: Curves.easeInOut,
          child: _buildBanner(),
        ),
        // Main content
        Expanded(child: widget.child),
      ],
    );
  }

  Widget _buildBanner() {
    if (_isOnline && !_wasOffline) {
      return const SizedBox.shrink();
    }

    if (_wasOffline) {
      return _OnlineBanner();
    }

    return _OfflineBanner(
      lastSync: _lastSync,
      onRetry: widget.onRetry,
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final String lastSync;
  final VoidCallback? onRetry;

  const _OfflineBanner({
    required this.lastSync,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Voce esta offline. Ultima sincronizacao: $lastSync',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.15),
          border: Border(
            bottom: BorderSide(
              color: AppColors.warning.withValues(alpha: 0.3),
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              Icon(
                Iconsax.wifi_square,
                color: AppColors.warning,
                size: 20,
                semanticLabel: 'Sem conexao',
              ),
              AppSpacing.horizontalGapSm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Voce esta offline',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      'Ultima sincronizacao: $lastSync',
                      style: TextStyle(
                        color: AppColors.warning.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRetry != null)
                Tooltip(
                  message: 'Tentar reconectar',
                  child: IconButton(
                    onPressed: () async {
                      await ConnectivityService().checkConnectivity();
                      onRetry?.call();
                    },
                    icon: Icon(
                      Iconsax.refresh,
                      color: AppColors.warning,
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 300.ms).slideY(begin: -1, end: 0, duration: 300.ms),
    );
  }
}

class _OnlineBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Conexao restaurada',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.15),
          border: Border(
            bottom: BorderSide(
              color: AppColors.success.withValues(alpha: 0.3),
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Iconsax.tick_circle,
                color: AppColors.success,
                size: 18,
                semanticLabel: 'Online',
              ),
              AppSpacing.horizontalGapSm,
              Text(
                'Conexao restaurada',
                style: TextStyle(
                  color: AppColors.success,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn(duration: 300.ms),
    );
  }
}

/// A compact offline chip for use in app bars
class OfflineChip extends StatefulWidget {
  const OfflineChip({super.key});

  @override
  State<OfflineChip> createState() => _OfflineChipState();
}

class _OfflineChipState extends State<OfflineChip> {
  late StreamSubscription<bool> _subscription;
  bool _isOnline = true;

  @override
  void initState() {
    super.initState();
    _isOnline = ConnectivityService().isOnline;
    _subscription = ConnectivityService()
        .connectivityStream
        .listen((isOnline) {
      if (mounted) setState(() => _isOnline = isOnline);
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isOnline) return const SizedBox.shrink();

    return Semantics(
      label: 'Modo offline',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.warning.withValues(alpha: 0.2),
          borderRadius: AppSpacing.borderRadiusFull,
          border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Iconsax.wifi_square,
              color: AppColors.warning,
              size: 14,
            ),
            const SizedBox(width: 4),
            Text(
              'Offline',
              style: TextStyle(
                color: AppColors.warning,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.8, 0.8)),
    );
  }
}
