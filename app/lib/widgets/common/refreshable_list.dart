import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_loading.dart';
import 'empty_state.dart';

/// A generic refreshable list widget with pull-to-refresh,
/// lazy loading, empty states, and error handling
class RefreshableList<T> extends StatefulWidget {
  /// The list of items to display
  final List<T>? items;

  /// Whether the list is currently loading
  final bool isLoading;

  /// Error message to display (if any)
  final String? error;

  /// Callback to refresh the list
  final Future<void> Function() onRefresh;

  /// Callback to load more items (for pagination)
  final Future<void> Function()? onLoadMore;

  /// Builder for each item
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// Widget to display when the list is empty
  final Widget? emptyState;

  /// Widget to display when there's an error
  final Widget Function(String error)? errorBuilder;

  /// Number of shimmer items to show while loading
  final int shimmerCount;

  /// Padding around the list
  final EdgeInsets? padding;

  /// Whether to show staggered animations on items
  final bool animateItems;

  /// Animation delay between items (in milliseconds)
  final int animationDelayMs;

  /// Whether there are more items to load
  final bool hasMore;

  /// Threshold to trigger load more (0.0 to 1.0)
  final double loadMoreThreshold;

  /// Custom separator between items
  final Widget? separator;

  /// Physics for the scroll view
  final ScrollPhysics? physics;

  const RefreshableList({
    super.key,
    required this.items,
    required this.isLoading,
    required this.onRefresh,
    required this.itemBuilder,
    this.error,
    this.onLoadMore,
    this.emptyState,
    this.errorBuilder,
    this.shimmerCount = 5,
    this.padding,
    this.animateItems = true,
    this.animationDelayMs = 50,
    this.hasMore = false,
    this.loadMoreThreshold = 0.8,
    this.separator,
    this.physics,
  });

  @override
  State<RefreshableList<T>> createState() => _RefreshableListState<T>();
}

class _RefreshableListState<T> extends State<RefreshableList<T>> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    if (widget.onLoadMore != null) {
      _scrollController.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isLoadingMore || !widget.hasMore || widget.onLoadMore == null) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    final threshold = maxScroll * widget.loadMoreThreshold;

    if (currentScroll >= threshold) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || widget.onLoadMore == null) return;

    setState(() => _isLoadingMore = true);

    try {
      await widget.onLoadMore!();
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColors.primary,
      backgroundColor: Theme.of(context).cardColor,
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    // Loading state
    if (widget.isLoading && (widget.items == null || widget.items!.isEmpty)) {
      return Padding(
        padding: widget.padding ?? AppSpacing.screenPadding,
        child: ShimmerList(itemCount: widget.shimmerCount),
      );
    }

    // Error state
    if (widget.error != null) {
      if (widget.errorBuilder != null) {
        return widget.errorBuilder!(widget.error!);
      }
      return ErrorState(
        message: widget.error,
        onRetry: widget.onRefresh,
      );
    }

    // Empty state
    if (widget.items == null || widget.items!.isEmpty) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: widget.emptyState ?? const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'Nenhum item',
              description: 'Nao ha itens para exibir.',
            ),
          ),
        ],
      );
    }

    // List with items
    return ListView.builder(
      controller: widget.onLoadMore != null ? _scrollController : null,
      physics: widget.physics ?? const AlwaysScrollableScrollPhysics(),
      padding: widget.padding ?? AppSpacing.screenPadding,
      itemCount: widget.items!.length + (widget.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Loading more indicator
        if (index >= widget.items!.length) {
          return Padding(
            padding: AppSpacing.paddingMd,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        }

        final item = widget.items![index];
        Widget child = widget.itemBuilder(context, item, index);

        // Add separator if provided
        if (widget.separator != null && index < widget.items!.length - 1) {
          child = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              child,
              widget.separator!,
            ],
          );
        }

        // Add staggered animation
        if (widget.animateItems) {
          child = child.animate().fadeIn(
            duration: 400.ms,
            delay: Duration(milliseconds: widget.animationDelayMs * index),
          ).slideY(
            begin: 0.1,
            end: 0,
            duration: 400.ms,
            delay: Duration(milliseconds: widget.animationDelayMs * index),
            curve: Curves.easeOutCubic,
          );
        }

        return child;
      },
    );
  }
}

/// A specialized version for common list patterns
class SimpleRefreshableList<T> extends StatelessWidget {
  final List<T>? items;
  final bool isLoading;
  final String? error;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final Widget emptyState;

  const SimpleRefreshableList({
    super.key,
    required this.items,
    required this.isLoading,
    required this.onRefresh,
    required this.itemBuilder,
    required this.emptyState,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshableList<T>(
      items: items,
      isLoading: isLoading,
      error: error,
      onRefresh: onRefresh,
      itemBuilder: itemBuilder,
      emptyState: emptyState,
    );
  }
}
