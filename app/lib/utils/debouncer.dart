import 'dart:async';
import 'package:flutter/foundation.dart';

/// A utility class for debouncing function calls
/// Useful for search fields and other inputs that shouldn't trigger
/// API calls on every keystroke
class Debouncer {
  final int milliseconds;
  Timer? _timer;
  VoidCallback? _lastAction;

  Debouncer({this.milliseconds = 500});

  /// Run the action after the debounce delay
  /// If called again before the delay is over, the previous call is cancelled
  void run(VoidCallback action) {
    _lastAction = action;
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), () {
      _lastAction?.call();
    });
  }

  /// Run the action immediately if there's a pending action
  void runImmediately() {
    _timer?.cancel();
    _lastAction?.call();
    _lastAction = null;
  }

  /// Cancel any pending action
  void cancel() {
    _timer?.cancel();
    _lastAction = null;
  }

  /// Dispose the debouncer
  void dispose() {
    cancel();
  }

  /// Check if there's a pending action
  bool get hasPending => _timer?.isActive ?? false;
}

/// A debouncer that returns a Future with the result
class AsyncDebouncer<T> {
  final int milliseconds;
  Timer? _timer;
  Completer<T>? _completer;

  AsyncDebouncer({this.milliseconds = 500});

  /// Run the async action after the debounce delay
  Future<T?> run(Future<T> Function() action) {
    _timer?.cancel();

    // Complete previous completer with null
    if (_completer != null && !_completer!.isCompleted) {
      _completer!.complete(null);
    }

    _completer = Completer<T>();
    final completer = _completer!;

    _timer = Timer(Duration(milliseconds: milliseconds), () async {
      try {
        final result = await action();
        if (!completer.isCompleted) {
          completer.complete(result);
        }
      } catch (e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      }
    });

    return completer.future;
  }

  /// Cancel any pending action
  void cancel() {
    _timer?.cancel();
    if (_completer != null && !_completer!.isCompleted) {
      _completer!.complete(null);
    }
    _completer = null;
  }

  /// Dispose the debouncer
  void dispose() {
    cancel();
  }
}

/// Throttler - ensures function is called at most once per interval
class Throttler {
  final int milliseconds;
  DateTime? _lastRun;
  Timer? _timer;
  VoidCallback? _pendingAction;

  Throttler({this.milliseconds = 500});

  /// Run the action, but throttle to at most once per interval
  void run(VoidCallback action) {
    final now = DateTime.now();

    if (_lastRun == null ||
        now.difference(_lastRun!).inMilliseconds >= milliseconds) {
      _lastRun = now;
      action();
    } else {
      // Store the action to run after the interval
      _pendingAction = action;
      _timer?.cancel();

      final remaining = milliseconds - now.difference(_lastRun!).inMilliseconds;
      _timer = Timer(Duration(milliseconds: remaining), () {
        _lastRun = DateTime.now();
        _pendingAction?.call();
        _pendingAction = null;
      });
    }
  }

  /// Cancel any pending action
  void cancel() {
    _timer?.cancel();
    _pendingAction = null;
  }

  /// Dispose the throttler
  void dispose() {
    cancel();
  }
}
