import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/widgets/common/app_text_field.dart';
import '../helpers/test_helpers.dart';

void main() {
  group('AppTextField', () {
    group('Rendering', () {
      testWidgets('should display label when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              label: 'Email',
            ),
          ),
        );

        expect(find.text('Email'), findsOneWidget);
      });

      testWidgets('should display hint when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              hint: 'Enter your email',
            ),
          ),
        );

        expect(find.text('Enter your email'), findsOneWidget);
      });

      testWidgets('should display prefix icon when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              prefixIcon: Iconsax.sms,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.sms), findsOneWidget);
      });

      testWidgets('should display suffix icon when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              suffixIcon: Iconsax.close_circle,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.close_circle), findsOneWidget);
      });

      testWidgets('should display custom suffix widget when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              suffix: Icon(Icons.check, key: Key('custom_suffix')),
            ),
          ),
        );

        expect(find.byKey(const Key('custom_suffix')), findsOneWidget);
      });
    });

    group('Text Input', () {
      testWidgets('should accept text input', (WidgetTester tester) async {
        final controller = TextEditingController();

        await tester.pumpWidget(
          createScaffoldWrapper(
            AppTextField(
              controller: controller,
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), 'Hello World');
        await tester.pump();

        expect(controller.text, 'Hello World');
      });

      testWidgets('should call onChanged when text changes', (WidgetTester tester) async {
        String? changedValue;

        await tester.pumpWidget(
          createScaffoldWrapper(
            AppTextField(
              onChanged: (value) => changedValue = value,
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), 'Test Input');
        await tester.pump();

        expect(changedValue, 'Test Input');
      });

      testWidgets('should call onSubmitted when submitted', (WidgetTester tester) async {
        String? submittedValue;

        await tester.pumpWidget(
          createScaffoldWrapper(
            AppTextField(
              onSubmitted: (value) => submittedValue = value,
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), 'Submit Test');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        expect(submittedValue, 'Submit Test');
      });
    });

    group('Password Field', () {
      testWidgets('should obscure text when obscureText is true', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              obscureText: true,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.obscureText, true);
      });

      testWidgets('should show toggle button for password field', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              obscureText: true,
            ),
          ),
        );

        // Should show eye_slash icon initially
        expect(find.byIcon(Iconsax.eye_slash), findsOneWidget);
      });

      testWidgets('should toggle password visibility when icon tapped', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              obscureText: true,
            ),
          ),
        );

        // Initially shows eye_slash (password hidden)
        expect(find.byIcon(Iconsax.eye_slash), findsOneWidget);

        // Tap to toggle
        await tester.tap(find.byIcon(Iconsax.eye_slash));
        await tester.pump();

        // Now should show eye (password visible)
        expect(find.byIcon(Iconsax.eye), findsOneWidget);
      });
    });

    group('Error State', () {
      testWidgets('should display error text when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              errorText: 'This field is required',
            ),
          ),
        );

        expect(find.text('This field is required'), findsOneWidget);
      });

      testWidgets('should show error icon with error text', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              errorText: 'Error message',
            ),
          ),
        );

        expect(find.byIcon(Iconsax.warning_2), findsOneWidget);
      });

      testWidgets('should not display error icon when no error', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              errorText: null,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.warning_2), findsNothing);
      });

      testWidgets('should not display error text when empty string', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              errorText: '',
            ),
          ),
        );

        expect(find.byIcon(Iconsax.warning_2), findsNothing);
      });
    });

    group('Validation', () {
      testWidgets('should call validator when validating', (WidgetTester tester) async {
        final formKey = GlobalKey<FormState>();
        bool validatorCalled = false;

        await tester.pumpWidget(
          createScaffoldWrapper(
            Form(
              key: formKey,
              child: AppTextField(
                validator: (value) {
                  validatorCalled = true;
                  if (value == null || value.isEmpty) {
                    return 'Required';
                  }
                  return null;
                },
              ),
            ),
          ),
        );

        formKey.currentState!.validate();
        expect(validatorCalled, true);
      });
    });

    group('Enabled/Disabled State', () {
      testWidgets('should be enabled by default', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.enabled, true);
      });

      testWidgets('should be disabled when enabled is false', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              enabled: false,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.enabled, false);
      });

      testWidgets('should be read-only when readOnly is true', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              readOnly: true,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.readOnly, true);
      });
    });

    group('Keyboard Configuration', () {
      testWidgets('should use email keyboard type when configured', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              keyboardType: TextInputType.emailAddress,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.keyboardType, TextInputType.emailAddress);
      });

      testWidgets('should use number keyboard type when configured', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              keyboardType: TextInputType.number,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.keyboardType, TextInputType.number);
      });

      testWidgets('should use phone keyboard type when configured', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              keyboardType: TextInputType.phone,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.keyboardType, TextInputType.phone);
      });
    });

    group('Max Lines', () {
      testWidgets('should be single line by default', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.maxLines, 1);
      });

      testWidgets('should support multiple lines', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              maxLines: 5,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.maxLines, 5);
      });
    });

    group('Suffix Icon Tap', () {
      testWidgets('should call onSuffixTap when suffix icon tapped', (WidgetTester tester) async {
        bool wasTapped = false;

        await tester.pumpWidget(
          createScaffoldWrapper(
            AppTextField(
              suffixIcon: Iconsax.close_circle,
              onSuffixTap: () => wasTapped = true,
            ),
          ),
        );

        await tester.tap(find.byIcon(Iconsax.close_circle));
        await tester.pump();

        expect(wasTapped, true);
      });
    });

    group('Focus', () {
      testWidgets('should handle autofocus', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              autofocus: true,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.autofocus, true);
      });

      testWidgets('should accept custom FocusNode', (WidgetTester tester) async {
        final focusNode = FocusNode();

        await tester.pumpWidget(
          createScaffoldWrapper(
            AppTextField(
              focusNode: focusNode,
            ),
          ),
        );

        // Focus the field
        focusNode.requestFocus();
        await tester.pump();

        expect(focusNode.hasFocus, true);

        focusNode.dispose();
      });
    });

    group('Convenience Widgets', () {
      testWidgets('AppPasswordField should have lock icon', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppPasswordField(
              label: 'Password',
            ),
          ),
        );

        expect(find.byIcon(Iconsax.lock), findsOneWidget);
        expect(find.text('Password'), findsOneWidget);
      });

      testWidgets('AppPasswordField should obscure text', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppPasswordField(),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.obscureText, true);
      });

      testWidgets('AppEmailField should have email icon', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppEmailField(
              label: 'Email',
            ),
          ),
        );

        expect(find.byIcon(Iconsax.sms), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);
      });

      testWidgets('AppEmailField should use email keyboard', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppEmailField(),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.keyboardType, TextInputType.emailAddress);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: const Scaffold(
              body: AppTextField(
                label: 'Dark Field',
                hint: 'Enter text',
              ),
            ),
          ),
        );

        expect(find.text('Dark Field'), findsOneWidget);
        expect(find.text('Enter text'), findsOneWidget);
      });
    });

    group('OnTap', () {
      testWidgets('should call onTap when tapped', (WidgetTester tester) async {
        bool wasTapped = false;

        await tester.pumpWidget(
          createScaffoldWrapper(
            AppTextField(
              onTap: () => wasTapped = true,
            ),
          ),
        );

        await tester.tap(find.byType(TextFormField));
        await tester.pump();

        expect(wasTapped, true);
      });
    });

    group('MaxLength', () {
      testWidgets('should respect maxLength', (WidgetTester tester) async {
        await tester.pumpWidget(
          createScaffoldWrapper(
            const AppTextField(
              maxLength: 10,
            ),
          ),
        );

        final textField = tester.widget<TextFormField>(find.byType(TextFormField));
        expect(textField.maxLength, 10);
      });
    });
  });
}
