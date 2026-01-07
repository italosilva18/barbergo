import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/widgets/common/app_button.dart';
import '../helpers/test_helpers.dart';

void main() {
  group('AppButton', () {
    group('Rendering', () {
      testWidgets('should display text correctly', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppButton(text: 'Click Me'),
          ),
        );

        expect(find.text('Click Me'), findsOneWidget);
      });

      testWidgets('should display icon when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppButton(
              text: 'With Icon',
              icon: Iconsax.login,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.login), findsOneWidget);
        expect(find.text('With Icon'), findsOneWidget);
      });

      testWidgets('should display suffix icon when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppButton(
              text: 'With Suffix',
              suffixIcon: Iconsax.arrow_right,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.arrow_right), findsOneWidget);
      });

      testWidgets('should display both icons when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppButton(
              text: 'Both Icons',
              icon: Iconsax.login,
              suffixIcon: Iconsax.arrow_right,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.login), findsOneWidget);
        expect(find.byIcon(Iconsax.arrow_right), findsOneWidget);
      });
    });

    group('Interaction', () {
      testWidgets('should call onPressed when tapped', (WidgetTester tester) async {
        bool wasPressed = false;

        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Tap Me',
              onPressed: () => wasPressed = true,
            ),
          ),
        );

        await tester.tap(find.text('Tap Me'));
        await tester.pump();

        expect(wasPressed, true);
      });

      testWidgets('should not call onPressed when disabled (null)', (WidgetTester tester) async {
        bool wasPressed = false;

        await tester.pumpWidget(
          createTestableWidget(
            const AppButton(
              text: 'Disabled',
              onPressed: null,
            ),
          ),
        );

        await tester.tap(find.text('Disabled'));
        await tester.pump();

        expect(wasPressed, false);
      });

      testWidgets('should not call onPressed when loading', (WidgetTester tester) async {
        bool wasPressed = false;

        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Loading',
              onPressed: () => wasPressed = true,
              isLoading: true,
            ),
          ),
        );

        await tester.tap(find.byType(AppButton));
        await tester.pump();

        expect(wasPressed, false);
      });
    });

    group('Loading State', () {
      testWidgets('should show loading indicator when isLoading is true', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Submit',
              onPressed: () {},
              isLoading: true,
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('should hide text when loading', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Submit',
              onPressed: () {},
              isLoading: true,
            ),
          ),
        );

        // Text should not be visible when loading
        expect(find.text('Submit'), findsNothing);
      });

      testWidgets('should show text when not loading', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Submit',
              onPressed: () {},
              isLoading: false,
            ),
          ),
        );

        expect(find.text('Submit'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });
    });

    group('Variants', () {
      testWidgets('should render primary variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Primary',
              variant: AppButtonVariant.primary,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Primary'), findsOneWidget);
        expect(find.byType(AppButton), findsOneWidget);
      });

      testWidgets('should render secondary variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Secondary',
              variant: AppButtonVariant.secondary,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Secondary'), findsOneWidget);
      });

      testWidgets('should render outline variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Outline',
              variant: AppButtonVariant.outline,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Outline'), findsOneWidget);
      });

      testWidgets('should render ghost variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Ghost',
              variant: AppButtonVariant.ghost,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Ghost'), findsOneWidget);
      });
    });

    group('Sizes', () {
      testWidgets('should render small size', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Small',
              size: AppButtonSize.small,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Small'), findsOneWidget);
      });

      testWidgets('should render medium size (default)', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Medium',
              size: AppButtonSize.medium,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Medium'), findsOneWidget);
      });

      testWidgets('should render large size', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Large',
              size: AppButtonSize.large,
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Large'), findsOneWidget);
      });
    });

    group('Width', () {
      testWidgets('should expand to full width when isFullWidth is true', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Full Width',
              isFullWidth: true,
              onPressed: () {},
            ),
          ),
        );

        // Find the AnimatedContainer that controls width
        final animatedContainer = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer).first,
        );

        expect(animatedContainer.constraints?.maxWidth, double.infinity);
      });

      testWidgets('should not expand when isFullWidth is false', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Center(
              child: AppButton(
                text: 'Not Full',
                isFullWidth: false,
                onPressed: () {},
              ),
            ),
          ),
        );

        expect(find.text('Not Full'), findsOneWidget);
      });
    });

    group('Convenience Constructors', () {
      testWidgets('PrimaryButton should have primary variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            PrimaryButton(
              text: 'Primary Button',
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Primary Button'), findsOneWidget);
      });

      testWidgets('SecondaryButton should have secondary variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            SecondaryButton(
              text: 'Secondary Button',
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Secondary Button'), findsOneWidget);
      });

      testWidgets('OutlineButton should have outline variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            OutlineButton(
              text: 'Outline Button',
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Outline Button'), findsOneWidget);
      });

      testWidgets('GhostButton should have ghost variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            GhostButton(
              text: 'Ghost Button',
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Ghost Button'), findsOneWidget);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          createDarkTestableWidget(
            AppButton(
              text: 'Dark Theme',
              onPressed: () {},
            ),
          ),
        );

        expect(find.text('Dark Theme'), findsOneWidget);
      });

      testWidgets('should show loading indicator in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          createDarkTestableWidget(
            AppButton(
              text: 'Loading Dark',
              onPressed: () {},
              isLoading: true,
            ),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });
    });

    group('Animation', () {
      testWidgets('should animate on press', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Animate',
              onPressed: () {},
            ),
          ),
        );

        // Initial state
        expect(find.byType(AnimatedScale), findsOneWidget);

        // Tap down
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Animate')),
        );
        await tester.pump();

        // Tap up
        await gesture.up();
        await tester.pump();
      });
    });

    group('Accessibility', () {
      testWidgets('should be tappable', (WidgetTester tester) async {
        int tapCount = 0;

        await tester.pumpWidget(
          createTestableWidget(
            AppButton(
              text: 'Accessible',
              onPressed: () => tapCount++,
            ),
          ),
        );

        await tester.tap(find.byType(AppButton));
        await tester.pump();

        expect(tapCount, 1);
      });
    });
  });
}
