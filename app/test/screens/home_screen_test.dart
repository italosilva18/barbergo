import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/screens/home_screen.dart';
import 'package:app/widgets/common/app_card.dart';
import 'package:iconsax/iconsax.dart';
import '../helpers/test_helpers.dart';

void main() {
  setUpAll(() {
    registerFallbackValues();
  });

  setUp(() async {
    await clearSharedPreferences();
  });

  group('HomeScreen', () {
    group('Rendering', () {
      testWidgets('should display app name', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('BarberGo'), findsOneWidget);
      });

      testWidgets('should display greeting text', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.textContaining('Ola'), findsOneWidget);
      });

      testWidgets('should display scissor icon', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.byIcon(Iconsax.scissor), findsOneWidget);
      });

      testWidgets('should display summary section title', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('Resumo'), findsOneWidget);
      });

      testWidgets('should display quick actions section', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Acoes Rapidas'), findsOneWidget);
      });
    });

    group('Stats Cards', () {
      testWidgets('should show loading shimmer initially', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        // Should show shimmer loading cards
        expect(find.byType(ShimmerStatsCard), findsWidgets);
      });

      testWidgets('should show stats cards after loading', (WidgetTester tester) async {
        // Setup user as admin to view analytics
        await setupSharedPreferences(
          userId: 1,
          userName: 'Admin',
          userEmail: 'admin@test.com',
          userRole: 'admin',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );

        // Wait for initial load
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        // Should show stats cards with icons
        expect(find.byIcon(Iconsax.calendar_1), findsWidgets);
        expect(find.byIcon(Iconsax.people), findsWidgets);
        expect(find.byIcon(Iconsax.money_recive), findsWidgets);
      });
    });

    group('Quick Actions', () {
      testWidgets('should display new appointment action', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Novo Agendamento'), findsOneWidget);
        expect(find.byIcon(Iconsax.calendar_add), findsOneWidget);
      });

      testWidgets('should display new customer action', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Novo Cliente'), findsOneWidget);
        expect(find.byIcon(Iconsax.user_add), findsOneWidget);
      });

      testWidgets('should display new service action', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Novo Servico'), findsOneWidget);
        expect(find.byIcon(Iconsax.add_circle), findsOneWidget);
      });
    });

    group('Refresh Indicator', () {
      testWidgets('should have RefreshIndicator', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.byType(RefreshIndicator), findsOneWidget);
      });

      testWidgets('should be scrollable', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });
    });

    group('User Role Based Content', () {
      testWidgets('should load analytics for admin user', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 1,
          userName: 'Admin User',
          userEmail: 'admin@test.com',
          userRole: 'admin',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        // Admin should see stats cards
        expect(find.text('Resumo'), findsOneWidget);
      });

      testWidgets('should load analytics for barber user', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 2,
          userName: 'Barber User',
          userEmail: 'barber@test.com',
          userRole: 'barber',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        // Barber should also see stats
        expect(find.text('Resumo'), findsOneWidget);
      });

      testWidgets('should handle customer user', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 3,
          userName: 'Customer User',
          userEmail: 'customer@test.com',
          userRole: 'customer',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        // Customer should see limited view (no analytics, no shimmer)
        expect(find.text('BarberGo'), findsOneWidget);
      });
    });

    group('Loading State', () {
      testWidgets('should show loading state initially', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        // Should show loading indicators
        expect(find.byType(ShimmerStatsCard), findsWidgets);
      });
    });

    group('Dark Theme', () {
      testWidgets('should render correctly in dark theme', (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: const HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('BarberGo'), findsOneWidget);
        expect(find.text('Resumo'), findsOneWidget);
      });
    });

    group('Layout', () {
      testWidgets('should have proper spacing between sections', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        // Check for Column widget containing the layout
        expect(find.byType(Column), findsWidgets);
      });

      testWidgets('should display stats in row layout', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 1,
          userName: 'Admin',
          userEmail: 'admin@test.com',
          userRole: 'admin',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        // Should have Row widgets for stats layout
        expect(find.byType(Row), findsWidgets);
      });
    });

    group('Animations', () {
      testWidgets('should have animated content', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );

        // Let animations start
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pumpAndSettle();

        // Elements should be visible after animations
        expect(find.text('BarberGo'), findsOneWidget);
      });
    });

    group('Safe Area', () {
      testWidgets('should wrap content in SafeArea', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.byType(SafeArea), findsOneWidget);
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
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('BarberGo'), findsOneWidget);
      });

      testWidgets('should display correctly on tablet', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(768, 1024);
        tester.view.devicePixelRatio = 1.0;

        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();

        expect(find.text('BarberGo'), findsOneWidget);
      });
    });

    group('Quick Action Cards', () {
      testWidgets('should be tappable', (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        // Quick action cards should be present
        expect(find.byType(AppCard), findsWidgets);
      });
    });

    group('Error Handling', () {
      testWidgets('should handle missing user data gracefully', (WidgetTester tester) async {
        // Clear all preferences to simulate missing user data
        await clearSharedPreferences();

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        // Should still render without crashing
        expect(find.text('BarberGo'), findsOneWidget);
      });
    });

    group('Stats Display', () {
      testWidgets('should show appointments stat', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 1,
          userName: 'Admin',
          userEmail: 'admin@test.com',
          userRole: 'admin',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));

        expect(find.text('Agendamentos'), findsOneWidget);
      });

      testWidgets('should show customers stat', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 1,
          userName: 'Admin',
          userEmail: 'admin@test.com',
          userRole: 'admin',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));

        expect(find.text('Clientes'), findsOneWidget);
      });

      testWidgets('should show revenue stat', (WidgetTester tester) async {
        await setupSharedPreferences(
          userId: 1,
          userName: 'Admin',
          userEmail: 'admin@test.com',
          userRole: 'admin',
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HomeScreen(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));

        expect(find.text('Receita Total'), findsOneWidget);
      });
    });
  });
}
