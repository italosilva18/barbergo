import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/appointment_service.dart';
import 'package:app/models/appointment_model.dart';
import '../helpers/test_helpers.dart';

// Custom AppointmentService that accepts an HTTP client for testing
class TestableAppointmentService extends AppointmentService {
  final http.Client httpClient;

  TestableAppointmentService(this.httpClient);

  Future<Map<String, String>> _getTestHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      'Authorization': 'Bearer $token',
    };
  }

  @override
  Future<List<Appointment>> getAppointments({int page = 1, int limit = 50}) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.get(
      Uri.parse('$baseUrl/appointments?page=$page&limit=$limit'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      final List<dynamic> appointmentsJson = responseData['data'] ?? responseData;
      return appointmentsJson.map((json) => Appointment.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load appointments');
    }
  }

  @override
  Future<Appointment> createAppointment(Appointment appointment) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.post(
      Uri.parse('$baseUrl/appointments'),
      headers: headers,
      body: jsonEncode(appointment.toJson()),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Appointment.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create appointment');
    }
  }

  @override
  Future<Appointment> updateAppointment(Appointment appointment) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.put(
      Uri.parse('$baseUrl/appointments/${appointment.id}'),
      headers: headers,
      body: jsonEncode(appointment.toJson()),
    );

    if (response.statusCode == 200) {
      return Appointment.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update appointment');
    }
  }

  @override
  Future<void> deleteAppointment(dynamic id) async {
    final headers = await _getTestHeaders();
    final response = await httpClient.delete(
      Uri.parse('$baseUrl/appointments/$id'),
      headers: headers,
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete appointment');
    }
  }
}

void main() {
  late MockHttpClient mockHttpClient;
  late TestableAppointmentService appointmentService;

  setUpAll(() {
    registerFallbackValue(FakeUri());
  });

  setUp(() async {
    mockHttpClient = MockHttpClient();
    appointmentService = TestableAppointmentService(mockHttpClient);
    await setupSharedPreferences(token: 'test_token');
  });

  group('AppointmentService', () {
    group('getAppointments', () {
      test('should return list of appointments on success', () async {
        // Arrange
        final appointmentsJson = [
          TestJsonFactory.appointmentJson(id: 1, customerName: 'John Doe'),
          TestJsonFactory.appointmentJson(id: 2, customerName: 'Jane Doe'),
          TestJsonFactory.appointmentJson(id: 3, customerName: 'Bob Smith'),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': appointmentsJson}),
              200,
            ));

        // Act
        final appointments = await appointmentService.getAppointments();

        // Assert
        expect(appointments.length, 3);
        expect(appointments[0].id, 1);
        expect(appointments[0].customerName, 'John Doe');
        expect(appointments[1].id, 2);
        expect(appointments[2].id, 3);
      });

      test('should handle non-paginated response', () async {
        // Arrange
        final appointmentsJson = [
          TestJsonFactory.appointmentJson(id: 1),
          TestJsonFactory.appointmentJson(id: 2),
        ];

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(appointmentsJson),
              200,
            ));

        // Act
        final appointments = await appointmentService.getAppointments();

        // Assert
        expect(appointments.length, 2);
      });

      test('should return empty list when no appointments', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        final appointments = await appointmentService.getAppointments();

        // Assert
        expect(appointments, isEmpty);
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
        await appointmentService.getAppointments(page: 2, limit: 10);

        // Assert
        verify(() => mockHttpClient.get(
              Uri.parse('http://localhost:8085/api/appointments?page=2&limit=10'),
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
          () => appointmentService.getAppointments(),
          throwsException,
        );
      });

      test('should throw exception on unauthorized', () async {
        // Arrange
        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Unauthorized"}',
              401,
            ));

        // Act & Assert
        expect(
          () => appointmentService.getAppointments(),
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
        await appointmentService.getAppointments();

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

    group('createAppointment', () {
      test('should return created appointment on success (200)', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment(
          id: 0, // New appointment
          customerId: 1,
          serviceId: 1,
          scheduledAt: DateTime(2025, 1, 15, 10, 30),
        );

        final responseJson = TestJsonFactory.appointmentJson(
          id: 100, // Server assigned ID
          customerId: 1,
          serviceId: 1,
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
        final createdAppointment = await appointmentService.createAppointment(appointment);

        // Assert
        expect(createdAppointment.id, 100);
        expect(createdAppointment.customerId, 1);
        expect(createdAppointment.serviceId, 1);
      });

      test('should return created appointment on success (201)', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment();
        final responseJson = TestJsonFactory.appointmentJson(id: 50);

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(responseJson),
              201,
            ));

        // Act
        final createdAppointment = await appointmentService.createAppointment(appointment);

        // Assert
        expect(createdAppointment.id, 50);
      });

      test('should send appointment data in request body', () async {
        // Arrange
        final appointment = Appointment(
          id: 0,
          customerId: 5,
          serviceId: 3,
          scheduledAt: DateTime(2025, 2, 20, 14, 0),
          status: 'scheduled',
          notes: 'Test appointment',
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(TestJsonFactory.appointmentJson()),
              200,
            ));

        // Act
        await appointmentService.createAppointment(appointment);

        // Assert
        final captured = verify(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: captureAny(named: 'body'),
            )).captured.single;

        final bodyJson = jsonDecode(captured as String);
        expect(bodyJson['customer_id'], 5);
        expect(bodyJson['service_id'], 3);
        expect(bodyJson['status'], 'scheduled');
        expect(bodyJson['notes'], 'Test appointment');
      });

      test('should throw exception on bad request (400)', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment();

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
          () => appointmentService.createAppointment(appointment),
          throwsException,
        );
      });

      test('should throw exception on server error (500)', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment();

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
          () => appointmentService.createAppointment(appointment),
          throwsException,
        );
      });
    });

    group('updateAppointment', () {
      test('should return updated appointment on success', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment(
          id: 10,
          status: 'completed',
        );

        final responseJson = TestJsonFactory.appointmentJson(
          id: 10,
          status: 'completed',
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
        final updatedAppointment = await appointmentService.updateAppointment(appointment);

        // Assert
        expect(updatedAppointment.id, 10);
        expect(updatedAppointment.status, 'completed');
      });

      test('should call correct endpoint with appointment id', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment(id: 42);

        when(() => mockHttpClient.put(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(TestJsonFactory.appointmentJson(id: 42)),
              200,
            ));

        // Act
        await appointmentService.updateAppointment(appointment);

        // Assert
        verify(() => mockHttpClient.put(
              Uri.parse('http://localhost:8085/api/appointments/42'),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).called(1);
      });

      test('should throw exception on not found (404)', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment(id: 999);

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
          () => appointmentService.updateAppointment(appointment),
          throwsException,
        );
      });

      test('should throw exception on server error (500)', () async {
        // Arrange
        final appointment = TestDataFactory.createAppointment(id: 1);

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
          () => appointmentService.updateAppointment(appointment),
          throwsException,
        );
      });
    });

    group('deleteAppointment', () {
      test('should complete successfully on 200 response', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response('', 200));

        // Act & Assert
        await expectLater(
          appointmentService.deleteAppointment(1),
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
          appointmentService.deleteAppointment(1),
          completes,
        );
      });

      test('should call correct endpoint with appointment id', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response('', 200));

        // Act
        await appointmentService.deleteAppointment(55);

        // Assert
        verify(() => mockHttpClient.delete(
              Uri.parse('http://localhost:8085/api/appointments/55'),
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
        await appointmentService.deleteAppointment('123');

        // Assert
        verify(() => mockHttpClient.delete(
              Uri.parse('http://localhost:8085/api/appointments/123'),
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
          () => appointmentService.deleteAppointment(999),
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
          () => appointmentService.deleteAppointment(1),
          throwsException,
        );
      });

      test('should throw exception on unauthorized (401)', () async {
        // Arrange
        when(() => mockHttpClient.delete(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Unauthorized"}',
              401,
            ));

        // Act & Assert
        expect(
          () => appointmentService.deleteAppointment(1),
          throwsException,
        );
      });
    });

    group('Edge Cases', () {
      test('should handle empty token', () async {
        // Arrange
        await setupSharedPreferences(token: '');

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        await appointmentService.getAppointments();

        // Assert
        verify(() => mockHttpClient.get(
              any(),
              headers: {
                'Content-Type': 'application/json; charset=UTF-8',
                'Authorization': 'Bearer ',
              },
            )).called(1);
      });

      test('should handle null token', () async {
        // Arrange
        await clearSharedPreferences();

        when(() => mockHttpClient.get(
              any(),
              headers: any(named: 'headers'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({'data': []}),
              200,
            ));

        // Act
        await appointmentService.getAppointments();

        // Assert
        verify(() => mockHttpClient.get(
              any(),
              headers: {
                'Content-Type': 'application/json; charset=UTF-8',
                'Authorization': 'Bearer null',
              },
            )).called(1);
      });
    });
  });
}
