import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/user_model.dart';

void main() {
  group('User Model', () {
    group('Constructor', () {
      test('should create User with required parameters', () {
        final user = User(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
        );

        expect(user.id, 1);
        expect(user.name, 'John Doe');
        expect(user.email, 'john@example.com');
        expect(user.role, 'customer'); // Default value
      });

      test('should create User with custom role', () {
        final user = User(
          id: 1,
          name: 'Admin User',
          email: 'admin@example.com',
          role: 'admin',
        );

        expect(user.role, 'admin');
      });

      test('should create User with barber role', () {
        final user = User(
          id: 2,
          name: 'Barber User',
          email: 'barber@example.com',
          role: 'barber',
        );

        expect(user.role, 'barber');
      });
    });

    group('fromJson', () {
      test('should parse valid JSON correctly', () {
        final json = {
          'id': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'role': 'customer',
        };

        final user = User.fromJson(json);

        expect(user.id, 1);
        expect(user.name, 'John Doe');
        expect(user.email, 'john@example.com');
        expect(user.role, 'customer');
      });

      test('should handle id as string and convert to int', () {
        final json = {
          'id': '42',
          'name': 'John Doe',
          'email': 'john@example.com',
          'role': 'customer',
        };

        final user = User.fromJson(json);

        expect(user.id, 42);
      });

      test('should handle invalid id string with default 0', () {
        final json = {
          'id': 'invalid',
          'name': 'John Doe',
          'email': 'john@example.com',
          'role': 'customer',
        };

        final user = User.fromJson(json);

        expect(user.id, 0);
      });

      test('should handle null values with defaults', () {
        final json = <String, dynamic>{
          'id': 1,
        };

        final user = User.fromJson(json);

        expect(user.id, 1);
        expect(user.name, '');
        expect(user.email, '');
        expect(user.role, 'customer');
      });

      test('should handle missing role with default customer', () {
        final json = {
          'id': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
        };

        final user = User.fromJson(json);

        expect(user.role, 'customer');
      });
    });

    group('toJson', () {
      test('should convert User to JSON correctly', () {
        final user = User(
          id: 1,
          name: 'John Doe',
          email: 'john@example.com',
          role: 'admin',
        );

        final json = user.toJson();

        expect(json['id'], 1);
        expect(json['name'], 'John Doe');
        expect(json['email'], 'john@example.com');
        expect(json['role'], 'admin');
      });

      test('should be reversible (fromJson then toJson)', () {
        final originalJson = {
          'id': 1,
          'name': 'John Doe',
          'email': 'john@example.com',
          'role': 'barber',
        };

        final user = User.fromJson(originalJson);
        final resultJson = user.toJson();

        expect(resultJson['id'], originalJson['id']);
        expect(resultJson['name'], originalJson['name']);
        expect(resultJson['email'], originalJson['email']);
        expect(resultJson['role'], originalJson['role']);
      });
    });

    group('Role Getters', () {
      test('isAdmin should return true for admin role', () {
        final user = User(
          id: 1,
          name: 'Admin',
          email: 'admin@example.com',
          role: 'admin',
        );

        expect(user.isAdmin, true);
        expect(user.isBarber, false);
        expect(user.isCustomer, false);
      });

      test('isBarber should return true for barber role', () {
        final user = User(
          id: 1,
          name: 'Barber',
          email: 'barber@example.com',
          role: 'barber',
        );

        expect(user.isAdmin, false);
        expect(user.isBarber, true);
        expect(user.isCustomer, false);
      });

      test('isCustomer should return true for customer role', () {
        final user = User(
          id: 1,
          name: 'Customer',
          email: 'customer@example.com',
          role: 'customer',
        );

        expect(user.isAdmin, false);
        expect(user.isBarber, false);
        expect(user.isCustomer, true);
      });

      test('isCustomer should return true for default role', () {
        final user = User(
          id: 1,
          name: 'User',
          email: 'user@example.com',
        );

        expect(user.isCustomer, true);
      });

      test('all role getters should return false for unknown role', () {
        final user = User(
          id: 1,
          name: 'User',
          email: 'user@example.com',
          role: 'unknown',
        );

        expect(user.isAdmin, false);
        expect(user.isBarber, false);
        expect(user.isCustomer, false);
      });
    });

    group('Edge Cases', () {
      test('should handle empty strings', () {
        final user = User(
          id: 0,
          name: '',
          email: '',
          role: '',
        );

        expect(user.name, '');
        expect(user.email, '');
        expect(user.role, '');
        expect(user.isAdmin, false);
        expect(user.isBarber, false);
        expect(user.isCustomer, false);
      });

      test('should handle special characters in name and email', () {
        final user = User(
          id: 1,
          name: 'Joao da Silva',
          email: 'joao+test@example.com',
          role: 'customer',
        );

        expect(user.name, 'Joao da Silva');
        expect(user.email, 'joao+test@example.com');
      });

      test('should handle very long strings', () {
        final longName = 'A' * 1000;
        final user = User(
          id: 1,
          name: longName,
          email: 'test@example.com',
        );

        expect(user.name.length, 1000);
      });

      test('should handle large id values', () {
        final user = User(
          id: 2147483647, // Max int32
          name: 'User',
          email: 'user@example.com',
        );

        expect(user.id, 2147483647);
      });
    });
  });
}
