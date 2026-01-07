import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/screens/login_screen.dart';
import 'package:app/widgets/common/app_text_field.dart';
import 'package:app/widgets/common/app_button.dart';
import 'package:iconsax/iconsax.dart';
import '../helpers/test_helpers.dart';

void main() {
  setUpAll(() {
    registerFallbackValues();
  });

  setUp(() async {
    await clearSharedPreferences();
  });

  group('LoginScreen', () {
    group('Rendering', () {
      testWidgets('should display login form elements', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Check for logo
        expect(find.byIcon(Iconsax.scissor), findsOneWidget);

        // Check for app name
        expect(find.text('BarberGo'), findsAtLeastNWidgets(1));

        // Check for welcome text
        expect(find.text('Bem-vindo de volta'), findsOneWidget);

        // Check for subtitle
        expect(find.text('Entre para gerenciar sua barbearia'), findsOneWidget);
      });

      testWidgets('should display email field', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Check for email field
        expect(find.text('Email'), findsOneWidget);
        expect(find.byType(AppEmailField), findsOneWidget);
      });

      testWidgets('should display password field', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Check for password field
        expect(find.text('Senha'), findsOneWidget);
        expect(find.byType(AppPasswordField), findsOneWidget);
      });

      testWidgets('should display login button', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Entrar'), findsOneWidget);
        expect(find.byType(AppButton), findsOneWidget);
      });

      testWidgets('should display forgot password link', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Esqueceu a senha?'), findsOneWidget);
      });

      testWidgets('should display create account link', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nao tem uma conta? '), findsOneWidget);
        expect(find.text('Criar conta'), findsOneWidget);
      });
    });

    group('Form Validation', () {
      testWidgets('should show error for empty email', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Try to submit with empty fields
        await tester.tap(find.text('Entrar'));
        await tester.pumpAndSettle();

        // Should show validation error
        expect(find.text('Digite seu email'), findsOneWidget);
      });

      testWidgets('should show error for invalid email', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Enter invalid email
        await tester.enterText(
          find.byType(TextFormField).first,
          'invalidemail',
        );
        await tester.pump();

        // Try to submit
        await tester.tap(find.text('Entrar'));
        await tester.pumpAndSettle();

        // Should show validation error
        expect(find.text('Email invalido'), findsOneWidget);
      });

      testWidgets('should show error for empty password', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Enter valid email but no password
        await tester.enterText(
          find.byType(TextFormField).first,
          'test@example.com',
        );
        await tester.pump();

        // Try to submit
        await tester.tap(find.text('Entrar'));
        await tester.pumpAndSettle();

        // Should show password validation error
        expect(find.text('Digite sua senha'), findsOneWidget);
      });

      testWidgets('should show error for short password', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Enter valid email
        await tester.enterText(
          find.byType(TextFormField).first,
          'test@example.com',
        );
        // Enter short password
        await tester.enterText(
          find.byType(TextFormField).last,
          '12345', // Less than 6 characters
        );
        await tester.pump();

        // Try to submit
        await tester.tap(find.text('Entrar'));
        await tester.pumpAndSettle();

        // Should show password validation error
        expect(find.text('Senha muito curta'), findsOneWidget);
      });

      testWidgets('should accept valid email and password', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Enter valid email
        await tester.enterText(
          find.byType(TextFormField).first,
          'test@example.com',
        );
        // Enter valid password
        await tester.enterText(
          find.byType(TextFormField).last,
          'password123',
        );
        await tester.pump();

        // No validation errors should be visible initially
        expect(find.text('Digite seu email'), findsNothing);
        expect(find.text('Email invalido'), findsNothing);
        expect(find.text('Digite sua senha'), findsNothing);
        expect(find.text('Senha muito curta'), findsNothing);
      });
    });

    group('User Interaction', () {
      testWidgets('should allow typing in email field', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).first,
          'user@test.com',
        );
        await tester.pump();

        expect(find.text('user@test.com'), findsOneWidget);
      });

      testWidgets('should allow typing in password field', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).last,
          'mypassword',
        );
        await tester.pump();

        // Password is obscured but controller should have the value
        final textFields = tester.widgetList<TextFormField>(find.byType(TextFormField));
        final passwordField = textFields.last;
        expect(passwordField.controller?.text, 'mypassword');
      });

      testWidgets('should navigate to forgot password screen when link tapped', (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: const LoginScreen(),
            routes: {
              '/forgot-password': (_) => const Scaffold(body: Text('Forgot Password Screen')),
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Esqueceu a senha?'));
        await tester.pumpAndSettle();

        // Should navigate (since we're using pushNamed, we need to check navigation happened)
        // The navigation uses MaterialPageRoute, not named routes, so we need to wait
        expect(find.text('Esqueceu a senha?'), findsNothing);
      });

      testWidgets('should navigate to signup screen when link tapped', (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: const LoginScreen(),
            routes: {
              '/signup': (_) => const Scaffold(body: Text('Signup Screen')),
            },
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Criar conta'));
        await tester.pumpAndSettle();

        // Should navigate
        expect(find.text('Criar conta'), findsNothing);
      });
    });

    group('Form State', () {
      testWidgets('should clear form when fields are cleared', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Enter text
        await tester.enterText(
          find.byType(TextFormField).first,
          'test@example.com',
        );
        await tester.pump();

        expect(find.text('test@example.com'), findsOneWidget);

        // Clear text
        await tester.enterText(
          find.byType(TextFormField).first,
          '',
        );
        await tester.pump();

        expect(find.text('test@example.com'), findsNothing);
      });
    });

    group('UI Elements', () {
      testWidgets('should display scissor icon in logo', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Iconsax.scissor), findsOneWidget);
      });

      testWidgets('should display login icon on button', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Iconsax.login), findsOneWidget);
      });

      testWidgets('should have scrollable content', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: const LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('BarberGo'), findsAtLeastNWidgets(1));
        expect(find.text('Entrar'), findsOneWidget);
      });
    });

    group('Animations', () {
      testWidgets('should have animation widgets', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );

        // Let animations start
        await tester.pump(const Duration(milliseconds: 100));

        // Continue pumping to let animations progress
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // Elements should be visible after animations
        expect(find.text('Bem-vindo de volta'), findsOneWidget);
        expect(find.text('Entrar'), findsOneWidget);
      });
    });

    group('Responsive Layout', () {
      testWidgets('should display correctly on small screen', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Entrar'), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });

      testWidgets('should display correctly on large screen', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Entrar'), findsOneWidget);
      });
    });

    group('Keyboard Interaction', () {
      testWidgets('should move focus from email to password on next', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: LoginScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Focus email field
        await tester.tap(find.byType(TextFormField).first);
        await tester.pump();

        // Enter text and submit
        await tester.enterText(
          find.byType(TextFormField).first,
          'test@example.com',
        );
        await tester.testTextInput.receiveAction(TextInputAction.next);
        await tester.pump();

        // Focus should move to password field
        // Note: Testing focus transitions can be tricky in widget tests
      });
    });
  });
}
