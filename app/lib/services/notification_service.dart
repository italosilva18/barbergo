import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app/models/notification_model.dart';
import 'package:app/services/auth_service.dart';

/// Service for handling notification API calls
class NotificationService {
  final String baseUrl = 'http://localhost:8085/api';

  /// Get authorization headers with JWT token
  Future<Map<String, String>> _getHeaders() async {
    final token = await AuthService().getToken();
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  /// Fetch paginated notifications for current user
  /// GET /api/notifications
  Future<NotificationListResponse> getNotifications({
    int page = 1,
    int limit = 20,
  }) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/notifications?page=$page&limit=$limit'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);

      // Handle paginated response
      final List<dynamic> notificationsJson = responseData['data'] ?? [];
      final notifications = notificationsJson
          .map((json) => NotificationModel.fromJson(json))
          .toList();

      return NotificationListResponse(
        notifications: notifications,
        total: responseData['total'] ?? notifications.length,
        page: responseData['page'] ?? page,
        pageSize: responseData['page_size'] ?? limit,
        totalPages: responseData['total_pages'] ?? 1,
      );
    } else if (response.statusCode == 401) {
      // Try to refresh token
      final refreshed = await AuthService().refreshAccessToken();
      if (refreshed) {
        return getNotifications(page: page, limit: limit);
      }
      throw Exception('Sessao expirada. Faca login novamente.');
    } else {
      throw Exception('Falha ao carregar notificacoes');
    }
  }

  /// Mark a specific notification as read
  /// PUT /api/notifications/:id/read
  Future<NotificationModel> markAsRead(int notificationId) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/notifications/$notificationId/read'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return NotificationModel.fromJson(jsonDecode(response.body));
    } else if (response.statusCode == 404) {
      throw Exception('Notificacao nao encontrada');
    } else {
      throw Exception('Falha ao marcar notificacao como lida');
    }
  }

  /// Mark all notifications as read
  /// PUT /api/notifications/read-all
  Future<MarkAllReadResponse> markAllAsRead() async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/notifications/read-all'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return MarkAllReadResponse(
        message: responseData['message'] ?? 'Sucesso',
        count: responseData['count'] ?? 0,
      );
    } else {
      throw Exception('Falha ao marcar todas como lidas');
    }
  }

  /// Delete a notification
  /// DELETE /api/notifications/:id
  Future<void> deleteNotification(int notificationId) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/notifications/$notificationId'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      if (response.statusCode == 404) {
        throw Exception('Notificacao nao encontrada');
      }
      throw Exception('Falha ao deletar notificacao');
    }
  }

  /// Get count of unread notifications
  /// GET /api/notifications/unread-count
  Future<int> getUnreadCount() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/notifications/unread-count'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      return responseData['unread_count'] ?? 0;
    } else {
      // Return 0 on error to not break the UI
      return 0;
    }
  }
}

/// Response model for paginated notification list
class NotificationListResponse {
  final List<NotificationModel> notifications;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  NotificationListResponse({
    required this.notifications,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  bool get hasMore => page < totalPages;
}

/// Response model for mark all as read
class MarkAllReadResponse {
  final String message;
  final int count;

  MarkAllReadResponse({
    required this.message,
    required this.count,
  });
}
