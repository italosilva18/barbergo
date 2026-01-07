import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/service_model.dart';

/// Service for caching data locally using SharedPreferences
/// Provides offline support for frequently accessed data
class CacheService {
  static const String _servicesKey = 'cached_services';
  static const String _servicesCacheTimeKey = 'services_cache_time';
  static const String _barbersKey = 'cached_barbers';
  static const String _barbersCacheTimeKey = 'barbers_cache_time';
  static const String _isOfflineKey = 'is_offline_mode';
  static const String _lastSyncKey = 'last_sync_time';

  /// Cache duration in minutes
  static const int cacheDurationMinutes = 30;

  // Singleton pattern
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  SharedPreferences? _prefs;

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ==================
  // Services Cache
  // ==================

  /// Cache services locally
  Future<void> cacheServices(List<Service> services) async {
    final p = await prefs;
    final jsonList = services.map((s) => s.toJsonForCache()).toList();
    await p.setString(_servicesKey, jsonEncode(jsonList));
    await p.setInt(_servicesCacheTimeKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get cached services
  Future<List<Service>?> getCachedServices() async {
    final p = await prefs;
    final jsonString = p.getString(_servicesKey);
    if (jsonString == null) return null;

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((json) => Service.fromJson(json)).toList();
    } catch (e) {
      // If parsing fails, clear the cache
      await clearServicesCache();
      return null;
    }
  }

  /// Check if services cache is valid
  Future<bool> isServicesCacheValid() async {
    final p = await prefs;
    final cacheTime = p.getInt(_servicesCacheTimeKey);
    if (cacheTime == null) return false;

    final cachedAt = DateTime.fromMillisecondsSinceEpoch(cacheTime);
    final now = DateTime.now();
    final difference = now.difference(cachedAt).inMinutes;

    return difference < cacheDurationMinutes;
  }

  /// Clear services cache
  Future<void> clearServicesCache() async {
    final p = await prefs;
    await p.remove(_servicesKey);
    await p.remove(_servicesCacheTimeKey);
  }

  // ==================
  // Barbers Cache
  // ==================

  /// Cache barbers locally
  Future<void> cacheBarbers(List<Map<String, dynamic>> barbers) async {
    final p = await prefs;
    await p.setString(_barbersKey, jsonEncode(barbers));
    await p.setInt(_barbersCacheTimeKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get cached barbers
  Future<List<Map<String, dynamic>>?> getCachedBarbers() async {
    final p = await prefs;
    final jsonString = p.getString(_barbersKey);
    if (jsonString == null) return null;

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.cast<Map<String, dynamic>>();
    } catch (e) {
      await clearBarbersCache();
      return null;
    }
  }

  /// Check if barbers cache is valid
  Future<bool> isBarbersCacheValid() async {
    final p = await prefs;
    final cacheTime = p.getInt(_barbersCacheTimeKey);
    if (cacheTime == null) return false;

    final cachedAt = DateTime.fromMillisecondsSinceEpoch(cacheTime);
    final now = DateTime.now();
    final difference = now.difference(cachedAt).inMinutes;

    return difference < cacheDurationMinutes;
  }

  /// Clear barbers cache
  Future<void> clearBarbersCache() async {
    final p = await prefs;
    await p.remove(_barbersKey);
    await p.remove(_barbersCacheTimeKey);
  }

  // ==================
  // Offline Mode
  // ==================

  /// Set offline mode status
  Future<void> setOfflineMode(bool isOffline) async {
    final p = await prefs;
    await p.setBool(_isOfflineKey, isOffline);
  }

  /// Get offline mode status
  Future<bool> isOfflineMode() async {
    final p = await prefs;
    return p.getBool(_isOfflineKey) ?? false;
  }

  /// Update last sync time
  Future<void> updateLastSyncTime() async {
    final p = await prefs;
    await p.setInt(_lastSyncKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Get last sync time
  Future<DateTime?> getLastSyncTime() async {
    final p = await prefs;
    final timestamp = p.getInt(_lastSyncKey);
    if (timestamp == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  /// Get formatted last sync time
  Future<String> getFormattedLastSyncTime() async {
    final lastSync = await getLastSyncTime();
    if (lastSync == null) return 'Nunca sincronizado';

    final now = DateTime.now();
    final difference = now.difference(lastSync);

    if (difference.inMinutes < 1) {
      return 'Agora mesmo';
    } else if (difference.inMinutes < 60) {
      return 'Ha ${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return 'Ha ${difference.inHours}h';
    } else {
      return 'Ha ${difference.inDays} dias';
    }
  }

  // ==================
  // General Cache
  // ==================

  /// Clear all cached data
  Future<void> clearAllCache() async {
    await clearServicesCache();
    await clearBarbersCache();
    final p = await prefs;
    await p.remove(_isOfflineKey);
    await p.remove(_lastSyncKey);
  }

  /// Get total cache size (approximate)
  Future<int> getCacheSize() async {
    final p = await prefs;
    int size = 0;

    final servicesJson = p.getString(_servicesKey);
    if (servicesJson != null) {
      size += servicesJson.length;
    }

    final barbersJson = p.getString(_barbersKey);
    if (barbersJson != null) {
      size += barbersJson.length;
    }

    return size;
  }
}

/// Extension to add cache-specific JSON serialization to Service
extension ServiceCacheExtension on Service {
  Map<String, dynamic> toJsonForCache() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price': price,
      'duration': duration,
    };
  }
}
