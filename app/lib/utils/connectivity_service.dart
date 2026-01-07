import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Service to monitor network connectivity
/// Provides callbacks for online/offline status changes
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final _connectivityController = StreamController<bool>.broadcast();
  Stream<bool> get connectivityStream => _connectivityController.stream;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  Timer? _checkTimer;
  bool _isChecking = false;

  /// Start monitoring connectivity
  void startMonitoring({
    Duration checkInterval = const Duration(seconds: 30),
  }) {
    // Check immediately
    checkConnectivity();

    // Then check periodically
    _checkTimer?.cancel();
    _checkTimer = Timer.periodic(checkInterval, (_) {
      checkConnectivity();
    });
  }

  /// Stop monitoring connectivity
  void stopMonitoring() {
    _checkTimer?.cancel();
    _checkTimer = null;
  }

  /// Check current connectivity status
  Future<bool> checkConnectivity() async {
    if (_isChecking) return _isOnline;
    _isChecking = true;

    try {
      // Try to resolve a reliable host
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));

      final wasOnline = _isOnline;
      _isOnline = result.isNotEmpty && result[0].rawAddress.isNotEmpty;

      // Notify if status changed
      if (wasOnline != _isOnline) {
        _connectivityController.add(_isOnline);
      }
    } on SocketException catch (_) {
      final wasOnline = _isOnline;
      _isOnline = false;
      if (wasOnline != _isOnline) {
        _connectivityController.add(_isOnline);
      }
    } on TimeoutException catch (_) {
      final wasOnline = _isOnline;
      _isOnline = false;
      if (wasOnline != _isOnline) {
        _connectivityController.add(_isOnline);
      }
    } catch (e) {
      debugPrint('Connectivity check error: $e');
    } finally {
      _isChecking = false;
    }

    return _isOnline;
  }

  /// Force update connectivity status
  void setOnlineStatus(bool isOnline) {
    if (_isOnline != isOnline) {
      _isOnline = isOnline;
      _connectivityController.add(_isOnline);
    }
  }

  /// Dispose the service
  void dispose() {
    stopMonitoring();
    _connectivityController.close();
  }
}

/// Mixin to add connectivity awareness to StatefulWidgets
mixin ConnectivityAware<T extends StatefulWidget> on State<T> {
  StreamSubscription<bool>? _connectivitySubscription;
  bool _isOnline = true;
  bool get isOnline => _isOnline;

  @override
  void initState() {
    super.initState();
    _isOnline = ConnectivityService().isOnline;
    _connectivitySubscription = ConnectivityService()
        .connectivityStream
        .listen(_onConnectivityChanged);
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _onConnectivityChanged(bool isOnline) {
    if (mounted) {
      setState(() => _isOnline = isOnline);
      onConnectivityChanged(isOnline);
    }
  }

  /// Override this method to handle connectivity changes
  void onConnectivityChanged(bool isOnline) {}
}
