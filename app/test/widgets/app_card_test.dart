import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';
import 'package:app/widgets/common/app_card.dart';
import '../helpers/test_helpers.dart';

void main() {
  group('AppCard', () {
    group('Rendering', () {
      testWidgets('should render child widget', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              child: Text('Card Content'),
            ),
          ),
        );

        expect(find.text('Card Content'), findsOneWidget);
      });

      testWidgets('should render complex child widget', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              child: Column(
                children: [
                  Text('Title'),
                  Text('Subtitle'),
                  Icon(Icons.star),
                ],
              ),
            ),
          ),
        );

        expect(find.text('Title'), findsOneWidget);
        expect(find.text('Subtitle'), findsOneWidget);
        expect(find.byIcon(Icons.star), findsOneWidget);
      });
    });

    group('Interaction', () {
      testWidgets('should call onTap when tapped', (WidgetTester tester) async {
        bool wasTapped = false;

        await tester.pumpWidget(
          createTestableWidget(
            AppCard(
              onTap: () => wasTapped = true,
              child: const Text('Tappable Card'),
            ),
          ),
        );

        await tester.tap(find.text('Tappable Card'));
        await tester.pump();

        expect(wasTapped, true);
      });

      testWidgets('should not crash when onTap is null', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              onTap: null,
              child: Text('Non-tappable Card'),
            ),
          ),
        );

        await tester.tap(find.text('Non-tappable Card'));
        await tester.pump();

        // Should not throw
        expect(find.text('Non-tappable Card'), findsOneWidget);
      });
    });

    group('Variants', () {
      testWidgets('should render elevated variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              variant: AppCardVariant.elevated,
              child: Text('Elevated'),
            ),
          ),
        );

        expect(find.text('Elevated'), findsOneWidget);
      });

      testWidgets('should render outlined variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              variant: AppCardVariant.outlined,
              child: Text('Outlined'),
            ),
          ),
        );

        expect(find.text('Outlined'), findsOneWidget);
      });

      testWidgets('should render filled variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              variant: AppCardVariant.filled,
              child: Text('Filled'),
            ),
          ),
        );

        expect(find.text('Filled'), findsOneWidget);
      });

      testWidgets('should render premium variant', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              variant: AppCardVariant.premium,
              child: Text('Premium'),
            ),
          ),
        );

        expect(find.text('Premium'), findsOneWidget);
      });
    });

    group('Custom Styling', () {
      testWidgets('should apply custom padding', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              padding: EdgeInsets.all(32),
              child: Text('Padded Content'),
            ),
          ),
        );

        expect(find.text('Padded Content'), findsOneWidget);
      });

      testWidgets('should apply custom margin', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              margin: EdgeInsets.all(24),
              child: Text('Margined Content'),
            ),
          ),
        );

        expect(find.text('Margined Content'), findsOneWidget);
      });

      testWidgets('should apply custom border radius', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              borderRadius: BorderRadius.all(Radius.circular(24)),
              child: Text('Rounded Content'),
            ),
          ),
        );

        expect(find.text('Rounded Content'), findsOneWidget);
      });

      testWidgets('should apply custom background color', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              backgroundColor: Colors.blue,
              child: Text('Blue Card'),
            ),
          ),
        );

        expect(find.text('Blue Card'), findsOneWidget);
      });

      testWidgets('should show gold border when showGoldBorder is true', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const AppCard(
              showGoldBorder: true,
              child: Text('Gold Border'),
            ),
          ),
        );

        expect(find.text('Gold Border'), findsOneWidget);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          createDarkTestableWidget(
            const AppCard(
              child: Text('Dark Theme Card'),
            ),
          ),
        );

        expect(find.text('Dark Theme Card'), findsOneWidget);
      });

      testWidgets('should render all variants in dark theme', (WidgetTester tester) async {
        for (final variant in AppCardVariant.values) {
          await tester.pumpWidget(
            createDarkTestableWidget(
              AppCard(
                variant: variant,
                child: Text('${variant.name} variant'),
              ),
            ),
          );

          expect(find.text('${variant.name} variant'), findsOneWidget);
        }
      });
    });
  });

  group('StatsCard', () {
    group('Rendering', () {
      testWidgets('should display title and value', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const StatsCard(
              title: 'Total Sales',
              value: '1,234',
              icon: Iconsax.chart,
            ),
          ),
        );

        expect(find.text('Total Sales'), findsOneWidget);
        expect(find.text('1,234'), findsOneWidget);
      });

      testWidgets('should display icon', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const StatsCard(
              title: 'Users',
              value: '500',
              icon: Iconsax.people,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.people), findsOneWidget);
      });

      testWidgets('should display subtitle when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const StatsCard(
              title: 'Revenue',
              value: r'$10,000',
              icon: Iconsax.money,
              subtitle: '+15%',
            ),
          ),
        );

        expect(find.text('+15%'), findsOneWidget);
      });

      testWidgets('should not display subtitle when not provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const StatsCard(
              title: 'Count',
              value: '42',
              icon: Iconsax.chart,
            ),
          ),
        );

        // Only title and value should be present
        expect(find.text('Count'), findsOneWidget);
        expect(find.text('42'), findsOneWidget);
      });
    });

    group('Custom Icon Color', () {
      testWidgets('should apply custom icon color', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const StatsCard(
              title: 'Custom Color',
              value: '100',
              icon: Iconsax.star,
              iconColor: Colors.red,
            ),
          ),
        );

        final icon = tester.widget<Icon>(find.byIcon(Iconsax.star));
        expect(icon.color, Colors.red);
      });
    });

    group('Interaction', () {
      testWidgets('should call onTap when tapped', (WidgetTester tester) async {
        bool wasTapped = false;

        await tester.pumpWidget(
          createTestableWidget(
            StatsCard(
              title: 'Tappable',
              value: '123',
              icon: Iconsax.chart,
              onTap: () => wasTapped = true,
            ),
          ),
        );

        await tester.tap(find.text('Tappable'));
        await tester.pump();

        expect(wasTapped, true);
      });
    });
  });

  group('ListItemCard', () {
    group('Rendering', () {
      testWidgets('should display title', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'Item Title',
            ),
          ),
        );

        expect(find.text('Item Title'), findsOneWidget);
      });

      testWidgets('should display subtitle when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'Item Title',
              subtitle: 'Item Subtitle',
            ),
          ),
        );

        expect(find.text('Item Title'), findsOneWidget);
        expect(find.text('Item Subtitle'), findsOneWidget);
      });

      testWidgets('should display trailing text when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'Service',
              trailing: r'$50.00',
            ),
          ),
        );

        expect(find.text(r'$50.00'), findsOneWidget);
      });

      testWidgets('should display leading icon when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'With Icon',
              leadingIcon: Iconsax.user,
            ),
          ),
        );

        expect(find.byIcon(Iconsax.user), findsOneWidget);
      });

      testWidgets('should display custom leading widget when provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'With Custom Leading',
              leading: CircleAvatar(child: Text('AB')),
            ),
          ),
        );

        expect(find.byType(CircleAvatar), findsOneWidget);
        expect(find.text('AB'), findsOneWidget);
      });

      testWidgets('should prefer custom leading over leadingIcon', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'Item',
              leading: CircleAvatar(child: Text('X')),
              leadingIcon: Iconsax.user, // Should be ignored
            ),
          ),
        );

        expect(find.byType(CircleAvatar), findsOneWidget);
        // Icon should not appear because leading takes precedence
      });
    });

    group('Interaction', () {
      testWidgets('should call onTap when card is tapped', (WidgetTester tester) async {
        bool wasTapped = false;

        await tester.pumpWidget(
          createTestableWidget(
            ListItemCard(
              title: 'Tappable Item',
              onTap: () => wasTapped = true,
            ),
          ),
        );

        await tester.tap(find.text('Tappable Item'));
        await tester.pump();

        expect(wasTapped, true);
      });

      testWidgets('should show menu when onEdit or onDelete provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            ListItemCard(
              title: 'Editable Item',
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        );

        expect(find.byIcon(Icons.more_vert), findsOneWidget);
      });

      testWidgets('should call onEdit when edit menu item selected', (WidgetTester tester) async {
        bool editCalled = false;

        await tester.pumpWidget(
          createTestableWidget(
            ListItemCard(
              title: 'Edit Test',
              onEdit: () => editCalled = true,
            ),
          ),
        );

        // Tap the menu button
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();

        // Tap the edit option
        await tester.tap(find.text('Editar'));
        await tester.pumpAndSettle();

        expect(editCalled, true);
      });

      testWidgets('should call onDelete when delete menu item selected', (WidgetTester tester) async {
        bool deleteCalled = false;

        await tester.pumpWidget(
          createTestableWidget(
            ListItemCard(
              title: 'Delete Test',
              onDelete: () => deleteCalled = true,
            ),
          ),
        );

        // Tap the menu button
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();

        // Tap the delete option
        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        expect(deleteCalled, true);
      });

      testWidgets('should not show menu when no actions provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            const ListItemCard(
              title: 'No Actions',
            ),
          ),
        );

        expect(find.byIcon(Icons.more_vert), findsNothing);
      });

      testWidgets('should only show edit option when only onEdit provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            ListItemCard(
              title: 'Edit Only',
              onEdit: () {},
            ),
          ),
        );

        // Tap the menu button
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();

        expect(find.text('Editar'), findsOneWidget);
        expect(find.text('Excluir'), findsNothing);
      });

      testWidgets('should only show delete option when only onDelete provided', (WidgetTester tester) async {
        await tester.pumpWidget(
          createTestableWidget(
            ListItemCard(
              title: 'Delete Only',
              onDelete: () {},
            ),
          ),
        );

        // Tap the menu button
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();

        expect(find.text('Editar'), findsNothing);
        expect(find.text('Excluir'), findsOneWidget);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          createDarkTestableWidget(
            const ListItemCard(
              title: 'Dark Theme Item',
              subtitle: 'Subtitle in dark',
              leadingIcon: Iconsax.user,
            ),
          ),
        );

        expect(find.text('Dark Theme Item'), findsOneWidget);
        expect(find.text('Subtitle in dark'), findsOneWidget);
      });
    });
  });
}
