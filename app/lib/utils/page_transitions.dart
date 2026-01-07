import 'package:flutter/material.dart';
import '../core/theme/app_spacing.dart';

/// Custom page route transitions for smooth navigation
class AppPageRoute {
  AppPageRoute._();

  /// Slide transition from right to left
  static PageRouteBuilder<T> slideRight<T>({
    required Widget page,
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        );
      },
      transitionDuration: AppSpacing.durationMedium,
    );
  }

  /// Slide transition from bottom to top
  static PageRouteBuilder<T> slideUp<T>({
    required Widget page,
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        );
      },
      transitionDuration: AppSpacing.durationMedium,
    );
  }

  /// Fade transition
  static PageRouteBuilder<T> fade<T>({
    required Widget page,
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      },
      transitionDuration: AppSpacing.durationMedium,
    );
  }

  /// Scale and fade transition
  static PageRouteBuilder<T> scaleFade<T>({
    required Widget page,
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 0.95,
              end: 1.0,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          ),
        );
      },
      transitionDuration: AppSpacing.durationMedium,
    );
  }

  /// No transition (instant)
  static PageRouteBuilder<T> none<T>({
    required Widget page,
    RouteSettings? settings,
  }) {
    return PageRouteBuilder<T>(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return child;
      },
      transitionDuration: Duration.zero,
    );
  }
}

/// Extension on Navigator for easier navigation with transitions
extension NavigatorExtension on NavigatorState {
  /// Push with slide right transition
  Future<T?> pushSlideRight<T>(Widget page) {
    return push<T>(AppPageRoute.slideRight(page: page));
  }

  /// Push with slide up transition
  Future<T?> pushSlideUp<T>(Widget page) {
    return push<T>(AppPageRoute.slideUp(page: page));
  }

  /// Push with fade transition
  Future<T?> pushFade<T>(Widget page) {
    return push<T>(AppPageRoute.fade(page: page));
  }

  /// Push with scale and fade transition
  Future<T?> pushScaleFade<T>(Widget page) {
    return push<T>(AppPageRoute.scaleFade(page: page));
  }

  /// Push replacement with slide right transition
  Future<T?> pushReplacementSlideRight<T, TO>(Widget page) {
    return pushReplacement<T, TO>(AppPageRoute.slideRight(page: page));
  }
}

/// Extension on BuildContext for even easier navigation
extension ContextNavigationExtension on BuildContext {
  /// Navigate to a page with slide right transition
  Future<T?> navigateTo<T>(Widget page) {
    return Navigator.of(this).pushSlideRight<T>(page);
  }

  /// Navigate and replace with slide right transition
  Future<T?> navigateReplace<T, TO>(Widget page) {
    return Navigator.of(this).pushReplacementSlideRight<T, TO>(page);
  }

  /// Navigate with fade transition
  Future<T?> navigateFade<T>(Widget page) {
    return Navigator.of(this).pushFade<T>(page);
  }

  /// Pop the current screen
  void navigateBack<T>([T? result]) {
    Navigator.of(this).pop<T>(result);
  }

  /// Pop until a specific route
  void navigateBackUntil(String routeName) {
    Navigator.of(this).popUntil(ModalRoute.withName(routeName));
  }
}
