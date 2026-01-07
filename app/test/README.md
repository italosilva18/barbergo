# BarberGo Flutter Tests

## Test Structure

This test suite follows the testing pyramid approach with a focus on unit tests at the base, followed by widget tests, and integration tests at the top.

```
test/
|-- helpers/
|   |-- test_helpers.dart       # Mocks, fakes, and test utilities
|
|-- models/
|   |-- user_model_test.dart
|   |-- appointment_model_test.dart
|   |-- service_model_test.dart
|   |-- customer_model_test.dart
|
|-- services/
|   |-- auth_service_test.dart
|   |-- appointment_service_test.dart
|   |-- service_service_test.dart
|
|-- widgets/
|   |-- app_button_test.dart
|   |-- app_text_field_test.dart
|   |-- app_card_test.dart
|   |-- bottom_nav_bar_test.dart
|
|-- screens/
|   |-- login_screen_test.dart
|   |-- home_screen_test.dart
|
|-- widget_test.dart            # Main test entry point
```

## Running Tests

### Run All Tests
```bash
flutter test
```

### Run Tests with Coverage
```bash
flutter test --coverage
```

### Run Specific Test File
```bash
flutter test test/models/user_model_test.dart
```

### Run Tests in a Directory
```bash
flutter test test/models/
```

### Run Tests with Verbose Output
```bash
flutter test --reporter expanded
```

### Generate Coverage Report (HTML)
```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

## Test Categories

### Model Tests
Tests for data models including:
- JSON serialization/deserialization
- Factory constructors
- Computed properties
- Edge cases and null handling

### Service Tests
Tests for API services including:
- HTTP request/response handling
- Authentication token management
- Error handling
- Mock HTTP responses

### Widget Tests
Tests for UI components including:
- Rendering
- User interactions
- State changes
- Theme variations

### Screen Tests
Integration tests for complete screens including:
- Form validation
- Navigation
- User workflows

## Test Helpers

The `test_helpers.dart` file provides:

### Mock Classes
- `MockHttpClient` - For mocking HTTP requests
- `MockAuthService` - For mocking authentication
- `MockAppointmentService` - For mocking appointments API
- `MockServiceService` - For mocking services API

### Test Data Factories
- `TestDataFactory` - Creates test model instances
- `TestJsonFactory` - Creates JSON responses for API mocking

### Utility Functions
- `setupSharedPreferences()` - Configure SharedPreferences for testing
- `clearSharedPreferences()` - Clear test data
- `createTestableWidget()` - Wrap widgets for testing
- `createScaffoldWrapper()` - Wrap widgets in Scaffold
- `createDarkTestableWidget()` - Test dark theme

## Writing New Tests

### Model Test Example
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/your_model.dart';

void main() {
  group('YourModel', () {
    test('should create instance with valid data', () {
      final model = YourModel(id: 1, name: 'Test');
      expect(model.id, 1);
      expect(model.name, 'Test');
    });

    test('should parse from JSON', () {
      final json = {'id': 1, 'name': 'Test'};
      final model = YourModel.fromJson(json);
      expect(model.id, 1);
    });
  });
}
```

### Service Test Example
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../helpers/test_helpers.dart';

void main() {
  late MockHttpClient mockClient;

  setUp(() {
    mockClient = MockHttpClient();
  });

  test('should return data on success', () async {
    when(() => mockClient.get(any(), headers: any(named: 'headers')))
        .thenAnswer((_) async => http.Response('{"data": []}', 200));

    final result = await service.getData();
    expect(result, isEmpty);
  });
}
```

### Widget Test Example
```dart
import 'package:flutter_test/flutter_test.dart';
import '../helpers/test_helpers.dart';

void main() {
  testWidgets('should display text', (tester) async {
    await tester.pumpWidget(
      createTestableWidget(
        const MyWidget(text: 'Hello'),
      ),
    );

    expect(find.text('Hello'), findsOneWidget);
  });
}
```

## Best Practices

1. **Arrange-Act-Assert**: Structure tests with clear setup, action, and verification phases
2. **Single Responsibility**: Each test should verify one behavior
3. **Descriptive Names**: Use descriptive test names that explain what is being tested
4. **Mock External Dependencies**: Use mocks for HTTP clients, SharedPreferences, etc.
5. **Test Edge Cases**: Include tests for null values, empty strings, invalid data
6. **Test Both Themes**: Verify widgets work in light and dark themes
7. **Test User Interactions**: Verify taps, input, and navigation work correctly

## Dependencies

Add these to `pubspec.yaml` under `dev_dependencies`:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  mocktail: ^1.0.3
  http_mock_adapter: ^0.6.1
  network_image_mock: ^2.1.1
```

## Troubleshooting

### Tests Hang or Timeout
- Ensure `pumpAndSettle()` is used after actions that trigger animations
- Use `pump()` for specific frame advances
- Check for infinite animations that prevent settling

### SharedPreferences Errors
- Call `SharedPreferences.setMockInitialValues({})` in setUp
- Use the `setupSharedPreferences()` helper function

### HTTP Mock Not Working
- Register fallback values: `registerFallbackValue(FakeUri())`
- Ensure mock is set up before the service call

### Widget Not Found
- Use `pumpAndSettle()` to wait for animations
- Check if widget is wrapped in MaterialApp
- Verify widget is not inside a scroll view outside the viewport
