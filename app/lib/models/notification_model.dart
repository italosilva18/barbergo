/// Notification model for BarberGo
/// Maps to the API NotificationResponse DTO
class NotificationModel {
  final int id;
  final int userId;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime? readAt;
  final int? relatedId;
  final String? relatedType;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    this.readAt,
    this.relatedId,
    this.relatedType,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    return NotificationModel(
      id: json['id'] ?? json['ID'] ?? 0,
      userId: json['user_id'] ?? 0,
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      type: json['type'] ?? 'system',
      isRead: json['is_read'] ?? false,
      readAt: parseDate(json['read_at']),
      relatedId: json['related_id'],
      relatedType: json['related_type'],
      createdAt: parseDate(json['created_at']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'message': message,
      'type': type,
      'is_read': isRead,
      'read_at': readAt?.toIso8601String(),
      'related_id': relatedId,
      'related_type': relatedType,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Creates a copy with updated fields
  NotificationModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? message,
    String? type,
    bool? isRead,
    DateTime? readAt,
    int? relatedId,
    String? relatedType,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      relatedId: relatedId ?? this.relatedId,
      relatedType: relatedType ?? this.relatedType,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Returns formatted date string
  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(createdAt);

    if (diff.inMinutes < 1) {
      return 'Agora';
    } else if (diff.inMinutes < 60) {
      return 'Ha ${diff.inMinutes} min';
    } else if (diff.inHours < 24) {
      return 'Ha ${diff.inHours}h';
    } else if (diff.inDays < 7) {
      return 'Ha ${diff.inDays} dias';
    } else {
      return '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';
    }
  }

  /// Returns type label in Portuguese
  String get typeLabel {
    switch (type) {
      case 'appointment_reminder':
        return 'Lembrete';
      case 'appointment_confirmed':
        return 'Confirmado';
      case 'appointment_cancelled':
        return 'Cancelado';
      case 'system':
        return 'Sistema';
      default:
        return 'Notificacao';
    }
  }

  /// Check if notification has related content
  bool get hasRelatedContent => relatedId != null && relatedType != null;

  /// Check if it's an appointment notification
  bool get isAppointmentNotification =>
      type == 'appointment_reminder' ||
      type == 'appointment_confirmed' ||
      type == 'appointment_cancelled';
}

/// Notification type enumeration
enum NotificationType {
  appointmentReminder('appointment_reminder'),
  appointmentConfirmed('appointment_confirmed'),
  appointmentCancelled('appointment_cancelled'),
  system('system');

  final String value;
  const NotificationType(this.value);

  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => NotificationType.system,
    );
  }
}
