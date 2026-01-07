import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/auth_service.dart';
import 'package:app/models/user_model.dart';
import '../helpers/test_helpers.dart';

// Custom AuthService that accepts an HTTP client for testing
class TestableAuthService extends AuthService {
  final http.Client httpClient;

  TestableAuthService(this.httpClient);

  @override
  Future<User> login(String email, String password) async {
    final response = await httpClient.post(
      Uri.parse('$baseUrl/login'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      final String accessToken = responseData['access_token'];
      final String refreshToken = responseData['refresh_token'] ?? '';
      final User user = User.fromJson(responseData['user']);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('jwt_token', accessToken);
      await prefs.setString('refresh_token', refreshToken);
      await prefs.setInt('user_id', user.id);
      await prefs.setString('user_name', user.name);
      await prefs.setString('user_email', user.email);
      await prefs.setString('user_role', user.role);

      return user;
    } else {
      throw Exception('Failed to login');
    }
  }

  @override
  Future<User> signup(String name, String email, String password) async {
    final response = await httpClient.post(
      Uri.parse('$baseUrl/signup'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'name': name,
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> responseData = jsonDecode(response.body);
      final String accessToken = responseData['access_token'];
      final String refreshToken = responseData['refresh_token'] ?? '';
      final User user = User.fromJson(responseData['user']);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('jwt_token', accessToken);
      await prefs.setString('refresh_token', refreshToken);
      await prefs.setInt('user_id', user.id);
      await prefs.setString('user_name', user.name);
      await prefs.setString('user_email', user.email);
      await prefs.setString('user_role', user.role);

      return user;
    } else {
      throw Exception('Failed to signup');
    }
  }

  @override
  Future<void> forgotPassword(String email) async {
    final response = await httpClient.post(
      Uri.parse('$baseUrl/forgot-password'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode(<String, String>{
        'email': email,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to send password reset email');
    }
  }

  @override
  Future<bool> refreshAccessToken() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }

    try {
      final response = await httpClient.post(
        Uri.parse('$baseUrl/refresh-token'),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, String>{
          'refresh_token': refreshToken,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final String newAccessToken = responseData['access_token'];
        final String newRefreshToken = responseData['refresh_token'] ?? '';

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', newAccessToken);
        if (newRefreshToken.isNotEmpty) {
          await prefs.setString('refresh_token', newRefreshToken);
        }
        return true;
      }
    } catch (e) {
      // Refresh failed
    }
    return false;
  }
}

void main() {
  late MockHttpClient mockHttpClient;
  late TestableAuthService authService;

  setUpAll(() {
    registerFallbackValue(FakeUri());
  });

  setUp(() async {
    mockHttpClient = MockHttpClient();
    authService = TestableAuthService(mockHttpClient);
    await clearSharedPreferences();
  });

  group('AuthService', () {
    group('login', () {
      test('should return User on successful login', () async {
        // Arrange
        final loginResponse = TestJsonFactory.loginResponseJson(
          accessToken: 'test_access_token',
          refreshToken: 'test_refresh_token',
          user: TestJsonFactory.userJson(
            id: 1,
            name: 'John Doe',
            email: 'john@example.com',
            role: 'customer',
          ),
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(loginResponse),
              200,
            ));

        // Act
        final user = await authService.login('john@example.com', 'password123');

        // Assert
        expect(user.id, 1);
        expect(user.name, 'John Doe');
        expect(user.email, 'john@example.com');
        expect(user.role, 'customer');

        // Verify tokens were stored
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('jwt_token'), 'test_access_token');
        expect(prefs.getString('refresh_token'), 'test_refresh_token');
      });

      test('should store user data in SharedPreferences on successful login', () async {
        // Arrange
        final loginResponse = TestJsonFactory.loginResponseJson(
          user: TestJsonFactory.userJson(
            id: 42,
            name: 'Admin User',
            email: 'admin@example.com',
            role: 'admin',
          ),
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(loginResponse),
              200,
            ));

        // Act
        await authService.login('admin@example.com', 'password123');

        // Assert
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt('user_id'), 42);
        expect(prefs.getString('user_name'), 'Admin User');
        expect(prefs.getString('user_email'), 'admin@example.com');
        expect(prefs.getString('user_role'), 'admin');
      });

      test('should throw exception on failed login (401)', () async {
        // Arrange
        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Invalid credentials"}',
              401,
            ));

        // Act & Assert
        expect(
          () => authService.login('wrong@example.com', 'wrongpassword'),
          throwsException,
        );
      });

      test('should throw exception on server error (500)', () async {
        // Arrange
        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Internal server error"}',
              500,
            ));

        // Act & Assert
        expect(
          () => authService.login('john@example.com', 'password123'),
          throwsException,
        );
      });

      test('should handle missing refresh_token in response', () async {
        // Arrange
        final loginResponse = {
          'access_token': 'test_access_token',
          'user': TestJsonFactory.userJson(),
        };

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(loginResponse),
              200,
            ));

        // Act
        await authService.login('john@example.com', 'password123');

        // Assert
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('refresh_token'), '');
      });
    });

    group('signup', () {
      test('should return User on successful signup (200)', () async {
        // Arrange
        final signupResponse = TestJsonFactory.loginResponseJson(
          user: TestJsonFactory.userJson(
            id: 1,
            name: 'New User',
            email: 'newuser@example.com',
          ),
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(signupResponse),
              200,
            ));

        // Act
        final user = await authService.signup(
          'New User',
          'newuser@example.com',
          'password123',
        );

        // Assert
        expect(user.name, 'New User');
        expect(user.email, 'newuser@example.com');
      });

      test('should return User on successful signup (201)', () async {
        // Arrange
        final signupResponse = TestJsonFactory.loginResponseJson(
          user: TestJsonFactory.userJson(
            id: 1,
            name: 'New User',
            email: 'newuser@example.com',
          ),
        );

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode(signupResponse),
              201,
            ));

        // Act
        final user = await authService.signup(
          'New User',
          'newuser@example.com',
          'password123',
        );

        // Assert
        expect(user.name, 'New User');
      });

      test('should throw exception on failed signup (400)', () async {
        // Arrange
        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Email already exists"}',
              400,
            ));

        // Act & Assert
        expect(
          () => authService.signup('User', 'existing@example.com', 'password'),
          throwsException,
        );
      });
    });

    group('forgotPassword', () {
      test('should complete successfully on 200 response', () async {
        // Arrange
        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"message": "Email sent"}',
              200,
            ));

        // Act & Assert
        await expectLater(
          authService.forgotPassword('john@example.com'),
          completes,
        );
      });

      test('should throw exception on 404 response', () async {
        // Arrange
        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Email not found"}',
              404,
            ));

        // Act & Assert
        expect(
          () => authService.forgotPassword('notfound@example.com'),
          throwsException,
        );
      });
    });

    group('getToken', () {
      test('should return token from SharedPreferences', () async {
        // Arrange
        await setupSharedPreferences(token: 'stored_token');

        // Act
        final token = await authService.getToken();

        // Assert
        expect(token, 'stored_token');
      });

      test('should return null when no token stored', () async {
        // Arrange
        await clearSharedPreferences();

        // Act
        final token = await authService.getToken();

        // Assert
        expect(token, null);
      });
    });

    group('getRefreshToken', () {
      test('should return refresh token from SharedPreferences', () async {
        // Arrange
        await setupSharedPreferences(refreshToken: 'stored_refresh_token');

        // Act
        final refreshToken = await authService.getRefreshToken();

        // Assert
        expect(refreshToken, 'stored_refresh_token');
      });

      test('should return null when no refresh token stored', () async {
        // Arrange
        await clearSharedPreferences();

        // Act
        final refreshToken = await authService.getRefreshToken();

        // Assert
        expect(refreshToken, null);
      });
    });

    group('getUserRole', () {
      test('should return user role from SharedPreferences', () async {
        // Arrange
        await setupSharedPreferences(userRole: 'admin');

        // Act
        final role = await authService.getUserRole();

        // Assert
        expect(role, 'admin');
      });

      test('should return null when no role stored', () async {
        // Arrange
        await clearSharedPreferences();

        // Act
        final role = await authService.getUserRole();

        // Assert
        expect(role, null);
      });
    });

    group('getCurrentUser', () {
      test('should return User when all data is stored', () async {
        // Arrange
        await setupSharedPreferences(
          userId: 1,
          userName: 'John Doe',
          userEmail: 'john@example.com',
          userRole: 'customer',
        );

        // Act
        final user = await authService.getCurrentUser();

        // Assert
        expect(user, isNotNull);
        expect(user!.id, 1);
        expect(user.name, 'John Doe');
        expect(user.email, 'john@example.com');
        expect(user.role, 'customer');
      });

      test('should return null when user data is incomplete', () async {
        // Arrange - missing userRole
        await setupSharedPreferences(
          userId: 1,
          userName: 'John Doe',
          userEmail: 'john@example.com',
        );

        // Act
        final user = await authService.getCurrentUser();

        // Assert
        expect(user, null);
      });

      test('should return null when no user data is stored', () async {
        // Arrange
        await clearSharedPreferences();

        // Act
        final user = await authService.getCurrentUser();

        // Assert
        expect(user, null);
      });
    });

    group('refreshAccessToken', () {
      test('should return true and update tokens on success', () async {
        // Arrange
        await setupSharedPreferences(refreshToken: 'old_refresh_token');

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              jsonEncode({
                'access_token': 'new_access_token',
                'refresh_token': 'new_refresh_token',
              }),
              200,
            ));

        // Act
        final result = await authService.refreshAccessToken();

        // Assert
        expect(result, true);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('jwt_token'), 'new_access_token');
        expect(prefs.getString('refresh_token'), 'new_refresh_token');
      });

      test('should return false when no refresh token stored', () async {
        // Arrange
        await clearSharedPreferences();

        // Act
        final result = await authService.refreshAccessToken();

        // Assert
        expect(result, false);
      });

      test('should return false when refresh token is empty', () async {
        // Arrange
        await setupSharedPreferences(refreshToken: '');

        // Act
        final result = await authService.refreshAccessToken();

        // Assert
        expect(result, false);
      });

      test('should return false on server error', () async {
        // Arrange
        await setupSharedPreferences(refreshToken: 'valid_refresh_token');

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenAnswer((_) async => http.Response(
              '{"error": "Invalid token"}',
              401,
            ));

        // Act
        final result = await authService.refreshAccessToken();

        // Assert
        expect(result, false);
      });

      test('should return false on network error', () async {
        // Arrange
        await setupSharedPreferences(refreshToken: 'valid_refresh_token');

        when(() => mockHttpClient.post(
              any(),
              headers: any(named: 'headers'),
              body: any(named: 'body'),
            )).thenThrow(Exception('Network error'));

        // Act
        final result = await authService.refreshAccessToken();

        // Assert
        expect(result, false);
      });
    });

    group('logout', () {
      test('should clear all stored data', () async {
        // Arrange
        await setupSharedPreferences(
          token: 'access_token',
          refreshToken: 'refresh_token',
          userId: 1,
          userName: 'John Doe',
          userEmail: 'john@example.com',
          userRole: 'customer',
        );

        // Act
        await authService.logout();

        // Assert
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('jwt_token'), null);
        expect(prefs.getString('refresh_token'), null);
        expect(prefs.getInt('user_id'), null);
        expect(prefs.getString('user_name'), null);
        expect(prefs.getString('user_email'), null);
        expect(prefs.getString('user_role'), null);
      });

      test('should work even when no data is stored', () async {
        // Arrange
        await clearSharedPreferences();

        // Act & Assert
        await expectLater(authService.logout(), completes);
      });
    });
  });
}
