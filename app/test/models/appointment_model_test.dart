import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/appointment_model.dart';

void main() {
  group('Appointment Model', () {
    group('Constructor', () {
      test('should create Appointment with required parameters', () {
        final scheduledAt = DateTime(2025, 1, 15, 10, 30);
        final appointment = Appointment(
          id: 1,
          scheduledAt: scheduledAt,
        );

        expect(appointment.id, 1);
        expect(appointment.scheduledAt, scheduledAt);
        expect(appointment.status, 'scheduled'); // Default
        expect(appointment.notes, ''); // Default
        expect(appointment.customerId, null);
        expect(appointment.serviceId, null);
      });

      test('should create Appointment with all parameters', () {
        final scheduledAt = DateTime(2025, 1, 15, 10, 30);
        final createdAt = DateTime(2025, 1, 1);
        final updatedAt = DateTime(2025, 1, 2);

        final appointment = Appointment(
          id: 1,
          customerId: 10,
          serviceId: 5,
          customerName: 'John Doe',
          serviceName: 'Haircut',
          scheduledAt: scheduledAt,
          status: 'completed',
          notes: 'VIP customer',
          price: 50.0,
          createdAt: createdAt,
          updatedAt: updatedAt,
        );

        expect(appointment.id, 1);
        expect(appointment.customerId, 10);
        expect(appointment.serviceId, 5);
        expect(appointment.customerName, 'John Doe');
        expect(appointment.serviceName, 'Haircut');
        expect(appointment.scheduledAt, scheduledAt);
        expect(appointment.status, 'completed');
        expect(appointment.notes, 'VIP customer');
        expect(appointment.price, 50.0);
        expect(appointment.createdAt, createdAt);
        expect(appointment.updatedAt, updatedAt);
      });
    });

    group('fromJson', () {
      test('should parse valid JSON with uppercase ID keys', () {
        final json = {
          'ID': 1,
          'customer_id': 10,
          'service_id': 5,
          'customer_name': 'John Doe',
          'service_name': 'Haircut',
          'scheduled_at': '2025-01-15T10:30:00Z',
          'status': 'scheduled',
          'notes': 'Test notes',
          'price': 50.0,
          'CreatedAt': '2025-01-01T00:00:00Z',
          'UpdatedAt': '2025-01-02T00:00:00Z',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.id, 1);
        expect(appointment.customerId, 10);
        expect(appointment.serviceId, 5);
        expect(appointment.customerName, 'John Doe');
        expect(appointment.serviceName, 'Haircut');
        expect(appointment.status, 'scheduled');
        expect(appointment.notes, 'Test notes');
        expect(appointment.price, 50.0);
      });

      test('should parse valid JSON with lowercase id keys', () {
        final json = {
          'id': 1,
          'customer_id': 10,
          'service_id': 5,
          'scheduled_at': '2025-01-15T10:30:00Z',
          'status': 'completed',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.id, 1);
        expect(appointment.customerId, 10);
        expect(appointment.serviceId, 5);
      });

      test('should handle nested Customer and Service objects', () {
        final json = {
          'ID': 1,
          'Customer': {'name': 'Jane Doe'},
          'Service': {'name': 'Beard Trim', 'price': 30.0},
          'scheduled_at': '2025-01-15T10:30:00Z',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.customerName, 'Jane Doe');
        expect(appointment.serviceName, 'Beard Trim');
        expect(appointment.price, 30.0);
      });

      test('should handle scheduled_at as Unix timestamp (int)', () {
        final timestamp = 1736938200; // 2025-01-15 10:30:00 UTC
        final json = {
          'ID': 1,
          'scheduled_at': timestamp,
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.scheduledAt.year, 2025);
        expect(appointment.scheduledAt.month, 1);
        expect(appointment.scheduledAt.day, 15);
      });

      test('should handle null scheduled_at with DateTime.now fallback', () {
        final json = {
          'ID': 1,
          'scheduled_at': null,
        };

        final before = DateTime.now();
        final appointment = Appointment.fromJson(json);
        final after = DateTime.now();

        expect(
          appointment.scheduledAt.isAfter(before.subtract(const Duration(seconds: 1))),
          true,
        );
        expect(
          appointment.scheduledAt.isBefore(after.add(const Duration(seconds: 1))),
          true,
        );
      });

      test('should handle missing fields with defaults', () {
        final json = <String, dynamic>{
          'ID': 1,
          'scheduled_at': '2025-01-15T10:30:00Z',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.id, 1);
        expect(appointment.customerId, null);
        expect(appointment.serviceId, null);
        expect(appointment.customerName, null);
        expect(appointment.serviceName, null);
        expect(appointment.status, 'scheduled');
        expect(appointment.notes, '');
        expect(appointment.price, null);
      });

      test('should handle price from nested Service object', () {
        final json = {
          'ID': 1,
          'Service': {'name': 'Haircut', 'price': 75.0},
          'scheduled_at': '2025-01-15T10:30:00Z',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.price, 75.0);
      });

      test('should prefer direct price over nested Service price', () {
        final json = {
          'ID': 1,
          'price': 50.0,
          'Service': {'name': 'Haircut', 'price': 75.0},
          'scheduled_at': '2025-01-15T10:30:00Z',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.price, 50.0);
      });
    });

    group('toJson', () {
      test('should convert Appointment to JSON correctly', () {
        final scheduledAt = DateTime(2025, 1, 15, 10, 30);
        final appointment = Appointment(
          id: 1,
          customerId: 10,
          serviceId: 5,
          scheduledAt: scheduledAt,
          status: 'scheduled',
          notes: 'Test notes',
        );

        final json = appointment.toJson();

        expect(json['customer_id'], 10);
        expect(json['service_id'], 5);
        expect(json['scheduled_at'], scheduledAt.toIso8601String());
        expect(json['status'], 'scheduled');
        expect(json['notes'], 'Test notes');
      });

      test('should not include id in toJson (for create operations)', () {
        final appointment = Appointment(
          id: 1,
          customerId: 10,
          serviceId: 5,
          scheduledAt: DateTime(2025, 1, 15, 10, 30),
        );

        final json = appointment.toJson();

        expect(json.containsKey('id'), false);
        expect(json.containsKey('ID'), false);
      });
    });

    group('Formatted Getters', () {
      test('formattedDate should return DD/MM/YYYY format', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15, 10, 30),
        );

        expect(appointment.formattedDate, '15/01/2025');
      });

      test('formattedDate should pad single digit day and month', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 5, 3, 10, 30),
        );

        expect(appointment.formattedDate, '03/05/2025');
      });

      test('formattedTime should return HH:MM format', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15, 14, 45),
        );

        expect(appointment.formattedTime, '14:45');
      });

      test('formattedTime should pad single digit hour and minute', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15, 9, 5),
        );

        expect(appointment.formattedTime, '09:05');
      });
    });

    group('Status Label', () {
      test('should return "Agendado" for scheduled status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'scheduled',
        );

        expect(appointment.statusLabel, 'Agendado');
      });

      test('should return "Concluido" for completed status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'completed',
        );

        expect(appointment.statusLabel, 'Concluido');
      });

      test('should return "Cancelado" for cancelled status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'cancelled',
        );

        expect(appointment.statusLabel, 'Cancelado');
      });

      test('should return raw status for unknown status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'unknown_status',
        );

        expect(appointment.statusLabel, 'unknown_status');
      });
    });

    group('Status Boolean Getters', () {
      test('isScheduled should return true for scheduled status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'scheduled',
        );

        expect(appointment.isScheduled, true);
        expect(appointment.isCompleted, false);
        expect(appointment.isCancelled, false);
      });

      test('isCompleted should return true for completed status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'completed',
        );

        expect(appointment.isScheduled, false);
        expect(appointment.isCompleted, true);
        expect(appointment.isCancelled, false);
      });

      test('isCancelled should return true for cancelled status', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2025, 1, 15),
          status: 'cancelled',
        );

        expect(appointment.isScheduled, false);
        expect(appointment.isCompleted, false);
        expect(appointment.isCancelled, true);
      });
    });

    group('Edge Cases', () {
      test('should handle missing ID with default 0', () {
        final json = <String, dynamic>{
          'scheduled_at': '2025-01-15T10:30:00Z',
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.id, 0);
      });

      test('should handle zero and negative ids', () {
        final appointment1 = Appointment(
          id: 0,
          scheduledAt: DateTime(2025, 1, 15),
        );
        final appointment2 = Appointment(
          id: -1,
          scheduledAt: DateTime(2025, 1, 15),
        );

        expect(appointment1.id, 0);
        expect(appointment2.id, -1);
      });

      test('should handle very old dates', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(1990, 1, 1),
        );

        expect(appointment.formattedDate, '01/01/1990');
      });

      test('should handle future dates', () {
        final appointment = Appointment(
          id: 1,
          scheduledAt: DateTime(2099, 12, 31, 23, 59),
        );

        expect(appointment.formattedDate, '31/12/2099');
        expect(appointment.formattedTime, '23:59');
      });

      test('should handle integer price conversion', () {
        final json = {
          'ID': 1,
          'scheduled_at': '2025-01-15T10:30:00Z',
          'price': 50, // Integer instead of double
        };

        final appointment = Appointment.fromJson(json);

        expect(appointment.price, 50.0);
      });
    });
  });
}
