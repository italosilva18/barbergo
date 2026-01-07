import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/models/user_model.dart';
import 'package:app/models/appointment_model.dart';
import 'package:app/models/service_model.dart';
import 'package:app/models/customer_model.dart';
import 'package:app/services/auth_service.dart';
import 'package:app/services/appointment_service.dart';
import 'package:app/services/service_service.dart';

// =============================================================================
// MOCK CLASSES
// =============================================================================

/// Mock for HTTP Client
class MockHttpClient extends Mock implements http.Client {}

/// Mock for AuthService
class MockAuthService extends Mock implements AuthService {}

/// Mock for AppointmentService
class MockAppointmentService extends Mock implements AppointmentService {}

/// Mock for ServiceService
class MockServiceService extends Mock implements ServiceService {}

/// Mock for NavigatorObserver (useful for navigation tests)
class MockNavigatorObserver extends Mock implements NavigatorObserver {}

/// Mock for BuildContext
class MockBuildContext extends Mock implements BuildContext {}

// =============================================================================
// FAKE CLASSES (for registerFallbackValue)
// =============================================================================

class FakeUri extends Fake implements Uri {}

class FakeUser extends Fake implements User {}

class FakeAppointment extends Fake implements Appointment {}

class FakeService extends Fake implements Service {}

class FakeCustomer extends Fake implements Customer {}

// =============================================================================
// TEST DATA FACTORIES
// =============================================================================

/// Factory class to create test data
class TestDataFactory {
  /// Creates a test User with optional overrides
  static User createUser({
    int id = 1,
    String name = 'Test User',
    String email = 'test@example.com',
    String role = 'customer',
  }) {
    return User(
      id: id,
      name: name,
      email: email,
      role: role,
    );
  }

  /// Creates a test admin User
  static User createAdminUser({
    int id = 1,
    String name = 'Admin User',
    String email = 'admin@example.com',
  }) {
    return User(
      id: id,
      name: name,
      email: email,
      role: 'admin',
    );
  }

  /// Creates a test barber User
  static User createBarberUser({
    int id = 2,
    String name = 'Barber User',
    String email = 'barber@example.com',
  }) {
    return User(
      id: id,
      name: name,
      email: email,
      role: 'barber',
    );
  }

  /// Creates a test Appointment with optional overrides
  static Appointment createAppointment({
    int id = 1,
    int? customerId = 1,
    int? serviceId = 1,
    String? customerName = 'John Doe',
    String? serviceName = 'Haircut',
    DateTime? scheduledAt,
    String status = 'scheduled',
    String notes = 'Test notes',
    double? price = 50.0,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Appointment(
      id: id,
      customerId: customerId,
      serviceId: serviceId,
      customerName: customerName,
      serviceName: serviceName,
      scheduledAt: scheduledAt ?? DateTime(2025, 1, 15, 10, 30),
      status: status,
      notes: notes,
      price: price,
      createdAt: createdAt ?? DateTime(2025, 1, 1),
      updatedAt: updatedAt ?? DateTime(2025, 1, 1),
    );
  }

  /// Creates a test Service with optional overrides
  static Service createService({
    int id = 1,
    String name = 'Haircut',
    String description = 'Professional haircut',
    double price = 50.0,
    int duration = 30,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Service(
      id: id,
      name: name,
      description: description,
      price: price,
      duration: duration,
      createdAt: createdAt ?? DateTime(2025, 1, 1),
      updatedAt: updatedAt ?? DateTime(2025, 1, 1),
    );
  }

  /// Creates a test Customer with optional overrides
  static Customer createCustomer({
    int id = 1,
    String name = 'John Doe',
    String email = 'john@example.com',
    String phone = '11999999999',
    String notes = 'VIP customer',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id,
      name: name,
      email: email,
      phone: phone,
      notes: notes,
      createdAt: createdAt ?? DateTime(2025, 1, 1),
      updatedAt: updatedAt ?? DateTime(2025, 1, 1),
    );
  }

  /// Creates a list of test appointments
  static List<Appointment> createAppointmentList({int count = 3}) {
    return List.generate(
      count,
      (index) => createAppointment(
        id: index + 1,
        customerId: index + 1,
        serviceId: (index % 3) + 1,
        customerName: 'Customer ${index + 1}',
        serviceName: 'Service ${(index % 3) + 1}',
        scheduledAt: DateTime(2025, 1, 15 + index, 10 + index),
        status: ['scheduled', 'completed', 'cancelled'][index % 3],
      ),
    );
  }

  /// Creates a list of test services
  static List<Service> createServiceList({int count = 3}) {
    final serviceNames = ['Haircut', 'Beard Trim', 'Full Package'];
    final prices = [50.0, 30.0, 80.0];
    final durations = [30, 20, 60];

    return List.generate(
      count,
      (index) => createService(
        id: index + 1,
        name: serviceNames[index % serviceNames.length],
        price: prices[index % prices.length],
        duration: durations[index % durations.length],
      ),
    );
  }

  /// Creates a list of test customers
  static List<Customer> createCustomerList({int count = 3}) {
    return List.generate(
      count,
      (index) => createCustomer(
        id: index + 1,
        name: 'Customer ${index + 1}',
        email: 'customer${index + 1}@example.com',
        phone: '1199999999${index}',
      ),
    );
  }
}

// =============================================================================
// JSON FACTORIES (for API response mocking)
// =============================================================================

/// Factory class to create JSON responses for API mocking
class TestJsonFactory {
  /// Creates a User JSON map
  static Map<String, dynamic> userJson({
    int id = 1,
    String name = 'Test User',
    String email = 'test@example.com',
    String role = 'customer',
  }) {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
    };
  }

  /// Creates a login response JSON
  static Map<String, dynamic> loginResponseJson({
    String accessToken = 'test_access_token',
    String refreshToken = 'test_refresh_token',
    Map<String, dynamic>? user,
  }) {
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'user': user ?? userJson(),
    };
  }

  /// Creates an Appointment JSON map (API format with uppercase keys)
  static Map<String, dynamic> appointmentJson({
    int id = 1,
    int? customerId = 1,
    int? serviceId = 1,
    String? customerName = 'John Doe',
    String? serviceName = 'Haircut',
    String? scheduledAt,
    String status = 'scheduled',
    String notes = 'Test notes',
    double? price = 50.0,
    String? createdAt,
    String? updatedAt,
  }) {
    return {
      'ID': id,
      'customer_id': customerId,
      'service_id': serviceId,
      'customer_name': customerName,
      'service_name': serviceName,
      'scheduled_at': scheduledAt ?? '2025-01-15T10:30:00Z',
      'status': status,
      'notes': notes,
      'price': price,
      'CreatedAt': createdAt ?? '2025-01-01T00:00:00Z',
      'UpdatedAt': updatedAt ?? '2025-01-01T00:00:00Z',
    };
  }

  /// Creates a Service JSON map
  static Map<String, dynamic> serviceJson({
    int id = 1,
    String name = 'Haircut',
    String description = 'Professional haircut',
    double price = 50.0,
    int duration = 30,
    String? createdAt,
    String? updatedAt,
  }) {
    return {
      'ID': id,
      'name': name,
      'description': description,
      'price': price,
      'duration': duration,
      'CreatedAt': createdAt ?? '2025-01-01T00:00:00Z',
      'UpdatedAt': updatedAt ?? '2025-01-01T00:00:00Z',
    };
  }

  /// Creates a Customer JSON map
  static Map<String, dynamic> customerJson({
    int id = 1,
    String name = 'John Doe',
    String email = 'john@example.com',
    String phone = '11999999999',
    String notes = 'VIP customer',
    String? createdAt,
    String? updatedAt,
  }) {
    return {
      'ID': id,
      'name': name,
      'email': email,
      'phone': phone,
      'notes': notes,
      'CreatedAt': createdAt ?? '2025-01-01T00:00:00Z',
      'UpdatedAt': updatedAt ?? '2025-01-01T00:00:00Z',
    };
  }

  /// Creates a paginated response JSON
  static Map<String, dynamic> paginatedResponse(List<Map<String, dynamic>> data) {
    return {
      'data': data,
      'page': 1,
      'limit': 50,
      'total': data.length,
    };
  }
}

// =============================================================================
// TEST UTILITIES
// =============================================================================

/// Sets up SharedPreferences for testing
Future<void> setupSharedPreferences({
  String? token,
  String? refreshToken,
  int? userId,
  String? userName,
  String? userEmail,
  String? userRole,
}) async {
  final Map<String, Object> values = {};
  if (token != null) values['jwt_token'] = token;
  if (refreshToken != null) values['refresh_token'] = refreshToken;
  if (userId != null) values['user_id'] = userId;
  if (userName != null) values['user_name'] = userName;
  if (userEmail != null) values['user_email'] = userEmail;
  if (userRole != null) values['user_role'] = userRole;

  SharedPreferences.setMockInitialValues(values);
}

/// Clears SharedPreferences for testing
Future<void> clearSharedPreferences() async {
  SharedPreferences.setMockInitialValues({});
}

/// Creates a MaterialApp wrapper for widget testing
Widget createTestableWidget(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? ThemeData.light(),
    home: child,
  );
}

/// Creates a Scaffold wrapper for widget testing
Widget createScaffoldWrapper(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? ThemeData.light(),
    home: Scaffold(body: child),
  );
}

/// Creates a dark theme MaterialApp wrapper for widget testing
Widget createDarkTestableWidget(Widget child) {
  return MaterialApp(
    theme: ThemeData.dark(),
    home: child,
  );
}

// =============================================================================
// SETUP FUNCTIONS
// =============================================================================

/// Registers all fallback values for mocktail
void registerFallbackValues() {
  registerFallbackValue(FakeUri());
  registerFallbackValue(FakeUser());
  registerFallbackValue(FakeAppointment());
  registerFallbackValue(FakeService());
  registerFallbackValue(FakeCustomer());
}
