class Appointment {
  final int id;
  final int? customerId;
  final int? serviceId;
  final String? customerName;
  final String? serviceName;
  final DateTime scheduledAt;
  final String status;
  final String notes;
  final double? price;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Appointment({
    required this.id,
    this.customerId,
    this.serviceId,
    this.customerName,
    this.serviceName,
    required this.scheduledAt,
    this.status = 'scheduled',
    this.notes = '',
    this.price,
    this.createdAt,
    this.updatedAt,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    return Appointment(
      id: json['ID'] ?? json['id'] ?? 0,
      customerId: json['customer_id'],
      serviceId: json['service_id'],
      customerName: json['customer_name'] ?? json['Customer']?['name'],
      serviceName: json['service_name'] ?? json['Service']?['name'],
      scheduledAt: parseDate(json['scheduled_at']) ?? DateTime.now(),
      status: json['status'] ?? 'scheduled',
      notes: json['notes'] ?? '',
      price: json['price']?.toDouble() ?? json['Service']?['price']?.toDouble(),
      createdAt: parseDate(json['CreatedAt'] ?? json['created_at']),
      updatedAt: parseDate(json['UpdatedAt'] ?? json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'customer_id': customerId,
      'service_id': serviceId,
      'scheduled_at': scheduledAt.toIso8601String(),
      'status': status,
      'notes': notes,
    };
  }

  String get formattedDate {
    return '${scheduledAt.day.toString().padLeft(2, '0')}/${scheduledAt.month.toString().padLeft(2, '0')}/${scheduledAt.year}';
  }

  String get formattedTime {
    return '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}';
  }

  String get statusLabel {
    switch (status) {
      case 'scheduled': return 'Agendado';
      case 'pending': return 'Pendente';
      case 'confirmed': return 'Confirmado';
      case 'completed': return 'Concluido';
      case 'cancelled': return 'Cancelado';
      default: return status;
    }
  }

  bool get isScheduled => status == 'scheduled';
  bool get isPending => status == 'pending';
  bool get isConfirmed => status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
}
