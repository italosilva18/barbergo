import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../widgets/navigation/bottom_nav_bar.dart';
import 'home_screen.dart';
import 'appointment_list_screen.dart';
import 'service_list_screen.dart';
import 'customer_list_screen.dart';
import 'settings/settings_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _authService = AuthService();
  int _currentIndex = 0;
  User? _currentUser;
  bool _isLoading = true;

  List<Widget> _screens = [];
  List<NavItem> _navItems = [];

  @override
  void initState() {
    super.initState();
    _loadUserAndSetupScreens();
  }

  Future<void> _loadUserAndSetupScreens() async {
    try {
      final user = await _authService.getCurrentUser();
      if (mounted) {
        setState(() {
          _currentUser = user;
          _setupScreensAndNav();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _setupScreensAndNav() {
    final role = _currentUser?.role ?? 'customer';

    if (role == 'customer') {
      // Customer: Home, Appointments, Services, Settings (no Customers tab)
      _screens = [
        const HomeScreen(),
        const AppointmentListScreen(),
        const ServiceListScreen(),
        const SettingsScreen(),
      ];

      _navItems = [
        const NavItem(
          icon: Iconsax.home_2,
          activeIcon: Iconsax.home_25,
          label: 'Home',
          index: 0,
        ),
        const NavItem(
          icon: Iconsax.calendar_1,
          activeIcon: Iconsax.calendar5,
          label: 'Agenda',
          index: 1,
        ),
        const NavItem(
          icon: Iconsax.scissor,
          activeIcon: Iconsax.scissor5,
          label: 'Servicos',
          index: 2,
        ),
        const NavItem(
          icon: Iconsax.setting_2,
          activeIcon: Iconsax.setting5,
          label: 'Config',
          index: 3,
        ),
      ];
    } else {
      // Admin and Barber: All 5 tabs
      _screens = [
        const HomeScreen(),
        const AppointmentListScreen(),
        const ServiceListScreen(),
        const CustomerListScreen(),
        const SettingsScreen(),
      ];

      _navItems = [
        const NavItem(
          icon: Iconsax.home_2,
          activeIcon: Iconsax.home_25,
          label: 'Home',
          index: 0,
        ),
        const NavItem(
          icon: Iconsax.calendar_1,
          activeIcon: Iconsax.calendar5,
          label: 'Agenda',
          index: 1,
        ),
        const NavItem(
          icon: Iconsax.scissor,
          activeIcon: Iconsax.scissor5,
          label: 'Servicos',
          index: 2,
        ),
        const NavItem(
          icon: Iconsax.people,
          activeIcon: Iconsax.people5,
          label: 'Clientes',
          index: 3,
        ),
        const NavItem(
          icon: Iconsax.setting_2,
          activeIcon: Iconsax.setting5,
          label: 'Config',
          index: 4,
        ),
      ];
    }
  }

  void _onNavTap(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
        items: _navItems,
      ),
    );
  }
}
