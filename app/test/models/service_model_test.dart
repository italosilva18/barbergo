import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/service_model.dart';

void main() {
  group('Service Model', () {
    group('Constructor', () {
      test('should create Service with required parameters', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          price: 50.0,
          duration: 30,
        );

        expect(service.id, 1);
        expect(service.name, 'Haircut');
        expect(service.price, 50.0);
        expect(service.duration, 30);
        expect(service.description, ''); // Default
        expect(service.createdAt, null);
        expect(service.updatedAt, null);
      });

      test('should create Service with all parameters', () {
        final createdAt = DateTime(2025, 1, 1);
        final updatedAt = DateTime(2025, 1, 2);

        final service = Service(
          id: 1,
          name: 'Haircut',
          description: 'Professional haircut service',
          price: 50.0,
          duration: 30,
          createdAt: createdAt,
          updatedAt: updatedAt,
        );

        expect(service.id, 1);
        expect(service.name, 'Haircut');
        expect(service.description, 'Professional haircut service');
        expect(service.price, 50.0);
        expect(service.duration, 30);
        expect(service.createdAt, createdAt);
        expect(service.updatedAt, updatedAt);
      });
    });

    group('fromJson', () {
      test('should parse valid JSON with uppercase ID key', () {
        final json = {
          'ID': 1,
          'name': 'Haircut',
          'description': 'Professional haircut',
          'price': 50.0,
          'duration': 30,
          'CreatedAt': '2025-01-01T00:00:00Z',
          'UpdatedAt': '2025-01-02T00:00:00Z',
        };

        final service = Service.fromJson(json);

        expect(service.id, 1);
        expect(service.name, 'Haircut');
        expect(service.description, 'Professional haircut');
        expect(service.price, 50.0);
        expect(service.duration, 30);
        expect(service.createdAt?.year, 2025);
        expect(service.updatedAt?.year, 2025);
      });

      test('should parse valid JSON with lowercase id key', () {
        final json = {
          'id': 1,
          'name': 'Beard Trim',
          'price': 30.0,
          'duration': 20,
        };

        final service = Service.fromJson(json);

        expect(service.id, 1);
        expect(service.name, 'Beard Trim');
        expect(service.price, 30.0);
        expect(service.duration, 20);
      });

      test('should handle missing fields with defaults', () {
        final json = <String, dynamic>{
          'ID': 1,
        };

        final service = Service.fromJson(json);

        expect(service.id, 1);
        expect(service.name, '');
        expect(service.description, '');
        expect(service.price, 0.0);
        expect(service.duration, 0);
        expect(service.createdAt, null);
        expect(service.updatedAt, null);
      });

      test('should handle integer price and convert to double', () {
        final json = {
          'ID': 1,
          'name': 'Haircut',
          'price': 50, // Integer
          'duration': 30,
        };

        final service = Service.fromJson(json);

        expect(service.price, 50.0);
        expect(service.price is double, true);
      });

      test('should handle null price with default 0', () {
        final json = {
          'ID': 1,
          'name': 'Haircut',
          'price': null,
          'duration': 30,
        };

        final service = Service.fromJson(json);

        expect(service.price, 0.0);
      });

      test('should handle null duration with default 0', () {
        final json = {
          'ID': 1,
          'name': 'Haircut',
          'price': 50.0,
          'duration': null,
        };

        final service = Service.fromJson(json);

        expect(service.duration, 0);
      });

      test('should handle null name with empty string', () {
        final json = {
          'ID': 1,
          'name': null,
          'price': 50.0,
          'duration': 30,
        };

        final service = Service.fromJson(json);

        expect(service.name, '');
      });

      test('should handle null description with empty string', () {
        final json = {
          'ID': 1,
          'name': 'Haircut',
          'description': null,
          'price': 50.0,
          'duration': 30,
        };

        final service = Service.fromJson(json);

        expect(service.description, '');
      });
    });

    group('toJson', () {
      test('should convert Service to JSON correctly', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          description: 'Professional haircut',
          price: 50.0,
          duration: 30,
        );

        final json = service.toJson();

        expect(json['name'], 'Haircut');
        expect(json['description'], 'Professional haircut');
        expect(json['price'], 50.0);
        expect(json['duration'], 30);
      });

      test('should not include id in toJson (for create operations)', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          price: 50.0,
          duration: 30,
        );

        final json = service.toJson();

        expect(json.containsKey('id'), false);
        expect(json.containsKey('ID'), false);
      });

      test('should not include timestamps in toJson', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          price: 50.0,
          duration: 30,
          createdAt: DateTime(2025, 1, 1),
          updatedAt: DateTime(2025, 1, 2),
        );

        final json = service.toJson();

        expect(json.containsKey('createdAt'), false);
        expect(json.containsKey('updatedAt'), false);
        expect(json.containsKey('CreatedAt'), false);
        expect(json.containsKey('UpdatedAt'), false);
      });
    });

    group('Formatted Getters', () {
      test('formattedPrice should return price in BRL format', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          price: 50.0,
          duration: 30,
        );

        expect(service.formattedPrice, r'R$ 50.00');
      });

      test('formattedPrice should handle decimal values correctly', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          price: 49.99,
          duration: 30,
        );

        expect(service.formattedPrice, r'R$ 49.99');
      });

      test('formattedPrice should handle zero price', () {
        final service = Service(
          id: 1,
          name: 'Free Service',
          price: 0.0,
          duration: 30,
        );

        expect(service.formattedPrice, r'R$ 0.00');
      });

      test('formattedPrice should handle large prices', () {
        final service = Service(
          id: 1,
          name: 'Premium Package',
          price: 1500.50,
          duration: 120,
        );

        expect(service.formattedPrice, r'R$ 1500.50');
      });

      test('formattedDuration should return duration in minutes', () {
        final service = Service(
          id: 1,
          name: 'Haircut',
          price: 50.0,
          duration: 30,
        );

        expect(service.formattedDuration, '30 min');
      });

      test('formattedDuration should handle zero duration', () {
        final service = Service(
          id: 1,
          name: 'Quick Service',
          price: 10.0,
          duration: 0,
        );

        expect(service.formattedDuration, '0 min');
      });

      test('formattedDuration should handle large duration', () {
        final service = Service(
          id: 1,
          name: 'Full Package',
          price: 200.0,
          duration: 180,
        );

        expect(service.formattedDuration, '180 min');
      });
    });

    group('Edge Cases', () {
      test('should handle missing ID with default 0', () {
        final json = <String, dynamic>{
          'name': 'Haircut',
          'price': 50.0,
          'duration': 30,
        };

        final service = Service.fromJson(json);

        expect(service.id, 0);
      });

      test('should handle empty JSON object', () {
        final json = <String, dynamic>{};

        final service = Service.fromJson(json);

        expect(service.id, 0);
        expect(service.name, '');
        expect(service.description, '');
        expect(service.price, 0.0);
        expect(service.duration, 0);
      });

      test('should handle negative price', () {
        final service = Service(
          id: 1,
          name: 'Discount Service',
          price: -10.0,
          duration: 30,
        );

        expect(service.price, -10.0);
        expect(service.formattedPrice, r'R$ -10.00');
      });

      test('should handle negative duration', () {
        final service = Service(
          id: 1,
          name: 'Invalid Service',
          price: 50.0,
          duration: -30,
        );

        expect(service.duration, -30);
        expect(service.formattedDuration, '-30 min');
      });

      test('should handle special characters in name and description', () {
        final service = Service(
          id: 1,
          name: 'Corte & Barba - Especial',
          description: 'Servico com tratamento especial <premium>',
          price: 100.0,
          duration: 60,
        );

        expect(service.name, 'Corte & Barba - Especial');
        expect(service.description, 'Servico com tratamento especial <premium>');
      });

      test('should handle very long name and description', () {
        final longText = 'A' * 1000;
        final service = Service(
          id: 1,
          name: longText,
          description: longText,
          price: 50.0,
          duration: 30,
        );

        expect(service.name.length, 1000);
        expect(service.description.length, 1000);
      });

      test('should handle very small price values', () {
        final service = Service(
          id: 1,
          name: 'Micro Service',
          price: 0.01,
          duration: 5,
        );

        expect(service.formattedPrice, r'R$ 0.01');
      });

      test('should handle price with many decimal places', () {
        final service = Service(
          id: 1,
          name: 'Test Service',
          price: 49.999999,
          duration: 30,
        );

        // toStringAsFixed(2) should round
        expect(service.formattedPrice, r'R$ 50.00');
      });
    });

    group('Serialization Roundtrip', () {
      test('should maintain data integrity through fromJson/toJson cycle', () {
        final originalJson = {
          'ID': 1,
          'name': 'Haircut',
          'description': 'Professional haircut',
          'price': 50.0,
          'duration': 30,
        };

        final service = Service.fromJson(originalJson);
        final resultJson = service.toJson();

        expect(resultJson['name'], originalJson['name']);
        expect(resultJson['description'], originalJson['description']);
        expect(resultJson['price'], originalJson['price']);
        expect(resultJson['duration'], originalJson['duration']);
      });
    });
  });
}
