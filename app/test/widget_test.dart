// BarberGo Widget Test Suite
//
// This file serves as an entry point for all widget tests.
// Run all tests with: flutter test
// Run with coverage: flutter test --coverage

import 'package:flutter_test/flutter_test.dart';

// Import all test files
import 'models/user_model_test.dart' as user_model_tests;
import 'models/appointment_model_test.dart' as appointment_model_tests;
import 'models/service_model_test.dart' as service_model_tests;
import 'models/customer_model_test.dart' as customer_model_tests;

void main() {
  group('BarberGo Test Suite', () {
    group('Model Tests', () {
      user_model_tests.main();
      appointment_model_tests.main();
      service_model_tests.main();
      customer_model_tests.main();
    });
  });
}
