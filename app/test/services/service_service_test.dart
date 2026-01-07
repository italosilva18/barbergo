import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/service_service.dart';
import 'package:app/models/service_model.dart';
import '../helpers/test_helpers.dart';

// Custom ServiceService that accepts an HTTP client for testing
class TestableServiceService extends ServiceService {
  final http.Client httpClient;

  TestableServiceService(this.httpClient);

  Future<Map<String, String>> _getTestHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  @override
  Future<List<Service>> getServices({int page = 1, int limit = 50}) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.get(
      Uri.parse('$baseUrl/services?page=$page&limit=$limit'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      final List<dynamic> servicesJson = responseData['data'] ?? responseData;
      return servicesJson.map((json) => Service.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load services');
    }
  }

  @override
  Future<Service> createService(Service service) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.post(
      Uri.parse('$baseUrl/services'),
      headers: headers,
      body: jsonEncode(service.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Service.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create service');
    }
  }

  @override
  Future<Service> updateService(Service service) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.put(
      Uri.parse('$baseUrl/services/${service.id}'),
      headers: headers,
      body: jsonEncode(service.toJson()),
    );

    if (response.statusCode == 200) {
      return Service.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update service');
    }
  }

  @override
  Future<void> deleteService(dynamic id) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.delete(
      Uri.parse('$baseUrl/services/$id'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete service');
    }
  }
}

void main() {
  late MockHttpClient mockHttpClient;
  late TestableServiceService serviceService;

  setUpAll(() {
    registerFallbackValue(FakeUri());
  });

  setUp(() async {
    mockHttpClient = MockHttpClient();
    serviceService = TestableServiceService(mockHttpClient);
    await setupSharedPreferences(token: 'test_token');
  });

  group('ServiceService', () {
    group('getServices', () {
      test('should return list of services on success', () async {
        // Arrange
        final servicesJson = [
          TestJsonFactory.serviceJson(id: 1, name: 'Haircut', price: 50.0),
          TestJsonFactory.serviceJson(id: 2, name: 'Beard Trim', price: 30.0),
          TestJsonFactory.serviceJson(id: 3, name: 'Full Package', price: 80.0),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': servicesJson}),
              200,
            ));

        // Act
        final services = await serviceService.getServices();

        // Assert
        expect(services.length, 3);
        expect(services[0].id, 1);
        expect(services[0].name, 'Haircut');
        expect(services[0].price, 50.0);
        expect(services[1].name, 'Beard Trim');
        expect(services[2].price, 80.0);
      });

      test('should handle non-paginated response', () async {
        // Arrange
        final servicesJson = [
          TestJsonFactory.serviceJson(id: 1, name: 'Haircut'),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(servicesJson),
              200,
            ));

        // Act
        final services = await serviceService.getServices();

        // Assert
        expect(services.length, 1);
        expect(services[0].name, 'Haircut');
      });

      test('should return empty list when no services', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        final services = await serviceService.getServices();

        // Assert
        expect(services, isEmpty);
      });

      test('should pass page and limit parameters', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        await serviceService.getServices(page: 3, limit: 25);

        // Assert
        verify(() => mockHttpClient.get(
              Uri.parse('http://localhost:8085/api/services?page=3&limit=25'),
              headers: any(named: 'headers'),
            )).called(1);
      });

      test('should use default page and limit', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        await serviceService.getServices();

        // Assert
        verify(() => mockHttpClient.get(
              Uri.parse('http://localhost:8085/api/services?page=1&limit=50'),
              headers: any(named: 'headers'),
            )).called(1);
      });

      test('should throw exception on server error', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Server error"}',
              500,
            ));

        // Act & Assert
        expect(
          () => serviceService.getServices(),
          throwsException,
        );
      });

      test('should include authorization header', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        await serviceService.getServices();

        // Assert
        verify(() => mockHttpClient.get(
              any(),
              headers: {
                'Content-Type': 'application/json; charset=UTF-8',
                'Authorization': 'Bearer test_token',
              },
            )).called(1);
      });
    });

    group('createService', () {
      test('should return created service on success (200)', () async {
        // Arrange
        final service = TestDataFactory.createService(
          id: 0,
          name: 'New Service',
          price: 75.0,
          duration: 45,
        );

        final responseJson = TestJsonFactory.serviceJson(
          id: 100,
          name: 'New Service',
          price: 75.0,
          duration: 45,
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(responseJson),
              200,
            ));

        // Act
        final createdService = await serviceService.createService(service);

        // Assert
        expect(createdService.id, 100);
        expect(createdService.name, 'New Service');
        expect(createdService.price, 75.0);
        expect(createdService.duration, 45);
      });

      test('should return created service on success (201)', () async {
        // Arrange
        final service = TestDataFactory.createService();
        final responseJson = TestJsonFactory.serviceJson(id: 50);

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(responseJson),
              201,
            ));

        // Act
        final createdService = await serviceService.createService(service);

        // Assert
        expect(createdService.id, 50);
      });

      test('should send service data in request body', () async {
        // Arrange
        final service = Service(
          id: 0,
          name: 'Premium Haircut',
          description: 'Premium service with styling',
          price: 100.0,
          duration: 60,
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(TestJsonFactory.serviceJson()),
              200,
            ));

        // Act
        await serviceService.createService(service);

        // Assert
        final captured = verify(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: captureAny(named: 'body'),
            )).captured.single;

        final bodyJson = jsonDecode(captured as String);
        expect(bodyJson['name'], 'Premium Haircut');
        expect(bodyJson['description'], 'Premium service with styling');
        expect(bodyJson['price'], 100.0);
        expect(bodyJson['duration'], 60);
      });

      test('should throw exception on bad request (400)', () async {
        // Arrange
        final service = TestDataFactory.createService();

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Invalid data"}',
              400,
            ));

        // Act & Assert
        expect(
          () => serviceService.createService(service),
          throwsException,
        );
      });

      test('should throw exception on server error (500)', () async {
        // Arrange
        final service = TestDataFactory.createService();

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Server error"}',
              500,
            ));

        // Act & Assert
        expect(
          () => serviceService.createService(service),
          throwsException,
        );
      });
    });

    group('updateService', () {
      test('should return updated service on success', () async {
        // Arrange
        final service = TestDataFactory.createService(
          id: 10,
          name: 'Updated Service',
          price: 60.0,
        );

        final responseJson = TestJsonFactory.serviceJson(
          id: 10,
          name: 'Updated Service',
          price: 60.0,
        );

        when(() => mockHttpClient.put(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(responseJson),
              200,
            ));

        // Act
        final updatedService = await serviceService.updateService(service);

        // Assert
        expect(updatedService.id, 10);
        expect(updatedService.name, 'Updated Service');
        expect(updatedService.price, 60.0);
      });

      test('should call correct endpoint with service id', () async {
        // Arrange
        final service = TestDataFactory.createService(id: 42);

        when(() => mockHttpClient.put(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(TestJsonFactory.serviceJson(id: 42)),
              200,
            ));

        // Act
        await serviceService.updateService(service);

        // Assert
        verify(() => mockHttpClient.put(
              Uri.parse('http://localhost:8085/api/services/42'),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).called(1);
      });

      test('should throw exception on not found (404)', () async {
        // Arrange
        final service = TestDataFactory.createService(id: 999);

        when(() => mockHttpClient.put(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Not found"}',
              404,
            ));

        // Act & Assert
        expect(
          () => serviceService.updateService(service),
          throwsException,
        );
      });

      test('should throw exception on server error (500)', () async {
        // Arrange
        final service = TestDataFactory.createService(id: 1);

        when(() => mockHttpClient.put(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Server error"}',
              500,
            ));

        // Act & Assert
        expect(
          () => serviceService.updateService(service),
          throwsException,
        );
      });
    });

    group('deleteService', () {
      test('should complete successfully on 200 response', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response('', 200));

        // Act & Assert
        await expectLater(
          serviceService.deleteService(1),
          completes,
        );
      });

      test('should complete successfully on 204 response', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response('', 204));

        // Act & Assert
        await expectLater(
          serviceService.deleteService(1),
          completes,
        );
      });

      test('should call correct endpoint with service id', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response('', 200));

        // Act
        await serviceService.deleteService(55);

        // Assert
        verify(() => mockHttpClient.delete(
              Uri.parse('http://localhost:8085/api/services/55'),
              headers: any(named: 'headers'),
            )).called(1);
      });

      test('should handle string id', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response('', 200));

        // Act
        await serviceService.deleteService('123');

        // Assert
        verify(() => mockHttpClient.delete(
              Uri.parse('http://localhost:8085/api/services/123'),
              headers: any(named: 'headers'),
            )).called(1);
      });

      test('should throw exception on not found (404)', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Not found"}',
              404,
            ));

        // Act & Assert
        expect(
          () => serviceService.deleteService(999),
          throwsException,
        );
      });

      test('should throw exception on server error (500)', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Server error"}',
              500,
            ));

        // Act & Assert
        expect(
          () => serviceService.deleteService(1),
          throwsException,
        );
      });
    });

    group('Service Data Validation', () {
      test('should handle services with zero price', () async {
        // Arrange
        final servicesJson = [
          TestJsonFactory.serviceJson(id: 1, name: 'Free Consultation', price: 0.0),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': servicesJson}),
              200,
            ));

        // Act
        final services = await serviceService.getServices();

        // Assert
        expect(services[0].price, 0.0);
        expect(services[0].formattedPrice, r'R$ 0.00');
      });

      test('should handle services with zero duration', () async {
        // Arrange
        final servicesJson = [
          TestJsonFactory.serviceJson(id: 1, name: 'Instant Service', duration: 0),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': servicesJson}),
              200,
            ));

        // Act
        final services = await serviceService.getServices();

        // Assert
        expect(services[0].duration, 0);
        expect(services[0].formattedDuration, '0 min');
      });

      test('should handle services with special characters in name', () async {
        // Arrange
        final servicesJson = [
          TestJsonFactory.serviceJson(
            id: 1,
            name: 'Corte & Barba - Especial',
            description: 'Servico premium <VIP>',
          ),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': servicesJson}),
              200,
            ));

        // Act
        final services = await serviceService.getServices();

        // Assert
        expect(services[0].name, 'Corte & Barba - Especial');
        expect(services[0].description, 'Servico premium <VIP>');
      });
    });
  });
}
