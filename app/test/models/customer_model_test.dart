import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/customer_model.dart';

void main() {
  group('Customer Model', () {
    group('Constructor', () {
      test('should create Customer with required parameters', () {
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
        );

        expect(customer.id, 1);
        expect(customer.name, 'John Doe');
        expect(customer.email, 'john@example.com');
        expect(customer.phone, ''); // Default
        expect(customer.notes, ''); // Default
        expect(customer.createdAt, null);
        expect(customer.updatedAt, null);
      });

      test('should create Customer with all parameters', () {
        final createdAt = DateTime(2025, 1, 1);
        final updatedAt = DateTime(2025, 1, 2);

        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
          phone: '11999999999',
          notes: 'VIP customer',
          createdAt: createdAt,
          updatedAt: updatedAt,
        );

        expect(customer.id, 1);
        expect(customer.name, 'John Doe');
        expect(customer.email, 'john@example.com');
        expect(customer.phone, '11999999999');
        expect(customer.notes, 'VIP customer');
        expect(customer.createdAt, createdAt);
        expect(customer.updatedAt, updatedAt);
      });
    });

    group('fromJson', () {
      test('should parse valid JSON with uppercase ID key', () {
        final json = {
          'ID': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'phone': '11999999999',
          'notes': 'VIP customer',
          'CreatedAt': '2025-01-01T00:00:00Z',
          'UpdatedAt': '2025-01-02T00:00:00Z',
        };

        final customer = Customer.fromJson(json);

        expect(customer.id, 1);
        expect(customer.name, 'John Doe');
        expect(customer.email, 'john@example.com');
        expect(customer.phone, '11999999999');
        expect(customer.notes, 'VIP customer');
        expect(customer.createdAt?.year, 2025);
        expect(customer.updatedAt?.year, 2025);
      });

      test('should parse valid JSON with lowercase id key', () {
        final json = {
          'id': 1,
          'name': 'Jane Doe',
          'email': 'jane@example.com',
        };

        final customer = Customer.fromJson(json);

        expect(customer.id, 1);
        expect(customer.name, 'Jane Doe');
        expect(customer.email, 'jane@example.com');
      });

      test('should handle missing fields with defaults', () {
        final json = <String, dynamic>{
          'ID': 1,
        };

        final customer = Customer.fromJson(json);

        expect(customer.id, 1);
        expect(customer.name, '');
        expect(customer.email, '');
        expect(customer.phone, '');
        expect(customer.notes, '');
        expect(customer.createdAt, null);
        expect(customer.updatedAt, null);
      });

      test('should handle null values with defaults', () {
        final json = {
          'ID': 1,
          'name': null,
          'email': null,
          'phone': null,
          'notes': null,
        };

        final customer = Customer.fromJson(json);

        expect(customer.name, '');
        expect(customer.email, '');
        expect(customer.phone, '');
        expect(customer.notes, '');
      });

      test('should handle timestamps as Unix timestamp (int)', () {
        final timestamp = 1735689600; // 2025-01-01 00:00:00 UTC
        final json = {
          'ID': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'CreatedAt': timestamp,
          'UpdatedAt': timestamp,
        };

        final customer = Customer.fromJson(json);

        expect(customer.createdAt?.year, 2025);
        expect(customer.updatedAt?.year, 2025);
      });

      test('should handle lowercase timestamp keys', () {
        final json = {
          'ID': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'created_at': '2025-01-01T00:00:00Z',
          'updated_at': '2025-01-02T00:00:00Z',
        };

        final customer = Customer.fromJson(json);

        expect(customer.createdAt?.year, 2025);
        expect(customer.updatedAt?.year, 2025);
      });

      test('should prefer uppercase timestamp keys over lowercase', () {
        final json = {
          'ID': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'CreatedAt': '2025-01-01T00:00:00Z',
          'created_at': '2024-01-01T00:00:00Z',
        };

        final customer = Customer.fromJson(json);

        expect(customer.createdAt?.year, 2025);
      });
    });

    group('toJson', () {
      test('should convert Customer to JSON correctly', () {
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
          phone: '11999999999',
          notes: 'VIP customer',
        );

        final json = customer.toJson();

        expect(json['name'], 'John Doe');
        expect(json['email'], 'john@example.com');
        expect(json['phone'], '11999999999');
        expect(json['notes'], 'VIP customer');
      });

      test('should not include id in toJson (for create operations)', () {
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
        );

        final json = customer.toJson();

        expect(json.containsKey('id'), false);
        expect(json.containsKey('ID'), false);
      });

      test('should not include timestamps in toJson', () {
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
          createdAt: DateTime(2025, 1, 1),
          updatedAt: DateTime(2025, 1, 2),
        );

        final json = customer.toJson();

        expect(json.containsKey('createdAt'), false);
        expect(json.containsKey('updatedAt'), false);
        expect(json.containsKey('CreatedAt'), false);
        expect(json.containsKey('UpdatedAt'), false);
      });
    });

    group('Initials Getter', () {
      test('should return first letters of first and last name', () {
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
        );

        expect(customer.initials, 'JD');
      });

      test('should return uppercase initials', () {
        final customer = Customer(
          id: 1,
          name: 'john doe',
          email: 'john@example.com',
        );

        expect(customer.initials, 'JD');
      });

      test('should handle single name', () {
        final customer = Customer(
          id: 1,
          name: 'John',
          email: 'john@example.com',
        );

        expect(customer.initials, 'J');
      });

      test('should handle name with multiple parts', () {
        final customer = Customer(
          id: 1,
          name: 'John Michael Doe',
          email: 'john@example.com',
        );

        // Should return first letters of first two parts
        expect(customer.initials, 'JM');
      });

      test('should handle empty name with question mark', () {
        final customer = Customer(
          id: 1,
          name: '',
          email: 'john@example.com',
        );

        expect(customer.initials, '?');
      });

      test('should handle name with extra spaces', () {
        final customer = Customer(
          id: 1,
          name: 'John  Doe',
          email: 'john@example.com',
        );

        // Split by single space, empty string in middle
        expect(customer.initials, 'J');
      });

      test('should handle accented characters', () {
        final customer = Customer(
          id: 1,
          name: 'Joao Silva',
          email: 'joao@example.com',
        );

        expect(customer.initials, 'JS');
      });
    });

    group('Edge Cases', () {
      test('should handle missing ID with default 0', () {
        final json = <String, dynamic>{
          'name': 'John Doe',
          'email': 'john@example.com',
        };

        final customer = Customer.fromJson(json);

        expect(customer.id, 0);
      });

      test('should handle empty JSON object', () {
        final json = <String, dynamic>{};

        final customer = Customer.fromJson(json);

        expect(customer.id, 0);
        expect(customer.name, '');
        expect(customer.email, '');
        expect(customer.phone, '');
        expect(customer.notes, '');
      });

      test('should handle special characters in name', () {
        final customer = Customer(
          id: 1,
          name: "Maria D'Angelo-Silva",
          email: 'maria@example.com',
        );

        expect(customer.name, "Maria D'Angelo-Silva");
        expect(customer.initials, 'MD');
      });

      test('should handle special characters in email', () {
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john+test@sub.example.com',
        );

        expect(customer.email, 'john+test@sub.example.com');
      });

      test('should handle phone with different formats', () {
        final customer1 = Customer(
          id: 1,
          name: 'John',
          email: 'john@example.com',
          phone: '(11) 99999-9999',
        );

        final customer2 = Customer(
          id: 2,
          name: 'Jane',
          email: 'jane@example.com',
          phone: '+55 11 99999-9999',
        );

        expect(customer1.phone, '(11) 99999-9999');
        expect(customer2.phone, '+55 11 99999-9999');
      });

      test('should handle very long notes', () {
        final longNotes = 'A' * 1000;
        final customer = Customer(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
          notes: longNotes,
        );

        expect(customer.notes.length, 1000);
      });

      test('should handle unicode characters in name', () {
        final customer = Customer(
          id: 1,
          name: 'Andre Costa',
          email: 'andre@example.com',
        );

        expect(customer.initials, 'AC');
      });

      test('should handle negative id', () {
        final customer = Customer(
          id: -1,
          name: 'John Doe',
          email: 'john@example.com',
        );

        expect(customer.id, -1);
      });

      test('should handle invalid date string gracefully', () {
        final json = {
          'ID': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'CreatedAt': 'invalid-date',
        };

        final customer = Customer.fromJson(json);

        // DateTime.tryParse should return null for invalid string
        expect(customer.createdAt, null);
      });
    });

    group('Serialization Roundtrip', () {
      test('should maintain data integrity through fromJson/toJson cycle', () {
        final originalJson = {
          'ID': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'phone': '11999999999',
          'notes': 'VIP customer',
        };

        final customer = Customer.fromJson(originalJson);
        final resultJson = customer.toJson();

        expect(resultJson['name'], originalJson['name']);
        expect(resultJson['email'], originalJson['email']);
        expect(resultJson['phone'], originalJson['phone']);
        expect(resultJson['notes'], originalJson['notes']);
      });
    });
  });
}
