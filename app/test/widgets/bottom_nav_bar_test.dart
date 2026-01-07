import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/widgets/navigation/bottom_nav_bar.dart';
import '../helpers/test_helpers.dart';

void main() {
  final testNavItems = [
    const NavItem(
      icon: Iconsax.home,
      activeIcon: Iconsax.home_15,
      label: 'Home',
      index: 0,
    ),
    const NavItem(
      icon: Iconsax.calendar,
      activeIcon: Iconsax.calendar_1,
      label: 'Agenda',
      index: 1,
    ),
    const NavItem(
      icon: Iconsax.people,
      activeIcon: Iconsax.people5,
      label: 'Clientes',
      index: 2,
    ),
    const NavItem(
      icon: Iconsax.setting_2,
      activeIcon: Iconsax.setting,
      label: 'Config',
      index: 3,
    ),
  ];

  group('NavItem', () {
    test('should create NavItem with all properties', () {
      const navItem = NavItem(
        icon: Iconsax.home,
        activeIcon: Iconsax.home_15,
        label: 'Home',
        index: 0,
      );

      expect(navItem.icon, Iconsax.home);
      expect(navItem.activeIcon, Iconsax.home_15);
      expect(navItem.label, 'Home');
      expect(navItem.index, 0);
    });
  });

  group('AppBottomNavBar', () {
    group('Rendering', () {
      testWidgets('should display all nav items', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Agenda'), findsOneWidget);
        expect(find.text('Clientes'), findsOneWidget);
        expect(find.text('Config'), findsOneWidget);
      });

      testWidgets('should display correct icon for each item', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        // Active icon for index 0
        expect(find.byIcon(Iconsax.home_15), findsOneWidget);
        // Inactive icons for other items
        expect(find.byIcon(Iconsax.calendar), findsOneWidget);
        expect(find.byIcon(Iconsax.people), findsOneWidget);
        expect(find.byIcon(Iconsax.setting_2), findsOneWidget);
      });

      testWidgets('should show active icon for selected item', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 1, // Agenda selected
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        // Active icon for Agenda
        expect(find.byIcon(Iconsax.calendar_1), findsOneWidget);
        // Inactive icon for Home
        expect(find.byIcon(Iconsax.home), findsOneWidget);
      });
    });

    group('Interaction', () {
      testWidgets('should call onTap with correct index when item tapped', (WidgetTester tester) async {
        int? tappedIndex;

        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (index) => tappedIndex = index,
                items: testNavItems,
              ),
            ),
          ),
        );

        // Tap on Agenda
        await tester.tap(find.text('Agenda'));
        await tester.pump();

        expect(tappedIndex, 1);
      });

      testWidgets('should call onTap when tapping each item', (WidgetTester tester) async {
        final tappedIndices = <int>[];

        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (index) => tappedIndices.add(index),
                items: testNavItems,
              ),
            ),
          ),
        );

        // Tap each item
        await tester.tap(find.text('Home'));
        await tester.pump();
        await tester.tap(find.text('Agenda'));
        await tester.pump();
        await tester.tap(find.text('Clientes'));
        await tester.pump();
        await tester.tap(find.text('Config'));
        await tester.pump();

        expect(tappedIndices, [0, 1, 2, 3]);
      });

      testWidgets('should handle multiple rapid taps', (WidgetTester tester) async {
        int tapCount = 0;

        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) => tapCount++,
                items: testNavItems,
              ),
            ),
          ),
        );

        // Rapid taps
        await tester.tap(find.text('Agenda'));
        await tester.tap(find.text('Agenda'));
        await tester.tap(find.text('Agenda'));
        await tester.pump();

        expect(tapCount, 3);
      });
    });

    group('Visual State', () {
      testWidgets('should highlight active item', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 2, // Clientes selected
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        // Active icon should be shown
        expect(find.byIcon(Iconsax.people5), findsOneWidget);
        // Inactive icon should not be shown for selected item
        expect(find.byIcon(Iconsax.people), findsNothing);
      });

      testWidgets('should update visual state when currentIndex changes', (WidgetTester tester) async {
        int currentIndex = 0;

        await tester.pumpWidget(
          createTestableWidget(
            StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  bottomNavigationBar: AppBottomNavBar(
                    currentIndex: currentIndex,
                    onTap: (index) {
                      setState(() => currentIndex = index);
                    },
                    items: testNavItems,
                  ),
                );
              },
            ),
          ),
        );

        // Initially Home is active
        expect(find.byIcon(Iconsax.home_15), findsOneWidget);

        // Tap Agenda
        await tester.tap(find.text('Agenda'));
        await tester.pumpAndSettle();

        // Now Agenda should be active
        expect(find.byIcon(Iconsax.calendar_1), findsOneWidget);
        expect(find.byIcon(Iconsax.home), findsOneWidget); // Home inactive
      });
    });

    group('Edge Cases', () {
      testWidgets('should handle single item', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: const [
                  NavItem(
                    icon: Iconsax.home,
                    activeIcon: Iconsax.home_15,
                    label: 'Home',
                    index: 0,
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Home'), findsOneWidget);
      });

      testWidgets('should handle many items', (WidgetTester tester) async {
        final manyItems = List.generate(
          6,
          (i) => NavItem(
            icon: Iconsax.home,
            activeIcon: Iconsax.home_15,
            label: 'Item $i',
            index: i,
          ),
        );

        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: manyItems,
              ),
            ),
          ),
        );

        expect(find.text('Item 0'), findsOneWidget);
        expect(find.text('Item 5'), findsOneWidget);
      });

      testWidgets('should handle index out of bounds gracefully', (WidgetTester tester) async {
        // This shouldn't crash even with invalid index
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 10, // Invalid index
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        // Should still render without crashing
        expect(find.text('Home'), findsOneWidget);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          createDarkTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Agenda'), findsOneWidget);
        expect(find.text('Clientes'), findsOneWidget);
        expect(find.text('Config'), findsOneWidget);
      });

      testWidgets('should show active state in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          createDarkTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 2,
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        // Active icon for Clientes
        expect(find.byIcon(Iconsax.people5), findsOneWidget);
      });
    });

    group('Animation', () {
      testWidgets('should animate on selection change', (WidgetTester tester) async {
        int currentIndex = 0;

        await tester.pumpWidget(
          createTestableWidget(
            StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  bottomNavigationBar: AppBottomNavBar(
                    currentIndex: currentIndex,
                    onTap: (index) {
                      setState(() => currentIndex = index);
                    },
                    items: testNavItems,
                  ),
                );
              },
            ),
          ),
        );

        // Find AnimatedContainer for animation
        expect(find.byType(AnimatedContainer), findsWidgets);

        // Tap to trigger animation
        await tester.tap(find.text('Agenda'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        // Animation should complete
        expect(find.byIcon(Iconsax.calendar_1), findsOneWidget);
      });
    });

    group('Accessibility', () {
      testWidgets('should be tappable for all items', (WidgetTester tester) async {
        final tapped = <bool>[false, false, false, false];

        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (index) => tapped[index] = true,
                items: testNavItems,
              ),
            ),
          ),
        );

        for (final item in testNavItems) {
          await tester.tap(find.text(item.label));
          await tester.pump();
        }

        expect(tapped, [true, true, true, true]);
      });
    });

    group('Layout', () {
      testWidgets('should use Row with spaceAround alignment', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        final row = tester.widget<Row>(find.byType(Row).first);
        expect(row.mainAxisAlignment, MainAxisAlignment.spaceAround);
      });

      testWidgets('should be wrapped in SafeArea', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            Scaffold(
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: 0,
                onTap: (_) {},
                items: testNavItems,
              ),
            ),
          ),
        );

        expect(find.byType(SafeArea), findsOneWidget);
      });
    });
  });
}
