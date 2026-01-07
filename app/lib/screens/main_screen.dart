import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../widgets/navigation/bottom_nav_bar.dart';
import 'home_screen.dart';
import 'appointment_list_screen.dart';
import 'barber_list_screen.dart';
import 'service_list_screen.dart';
import 'customer_list_screen.dart';
import 'notifications_screen.dart';
import 'settings/settings_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final _authService = AuthService();
  final _notificationService = NotificationService();
  int _currentIndex = 0;
  User? _currentUser;
  bool _isLoading = true;
  int _unreadNotificationCount = 0;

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
        // Load notification count after user is loaded
        _loadUnreadCount();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await _notificationService.getUnreadCount();
      if (mounted) {
        setState(() {
          _unreadNotificationCount = count;
        });
      }
    } catch (e) {
      // Silently fail - badge just won't show
    }
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    ).then((_) {
      // Refresh count when returning from notifications
      _loadUnreadCount();
    });
  }

  void _setupScreensAndNav() {
    final role = _currentUser?.role ?? 'customer';

    if (role == 'customer') {
      // Customer: Home, Appointments, Barbers, Services, Settings
      _screens = [
        const HomeScreen(),
        const AppointmentListScreen(),
        const BarberListScreen(),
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
          icon: Iconsax.user_octagon,
          activeIcon: Iconsax.user_octagon5,
          label: 'Barbeiros',
          index: 2,
        ),
        const NavItem(
          icon: Iconsax.scissor,
          activeIcon: Iconsax.scissor5,
          label: 'Servicos',
          index: 3,
        ),
        const NavItem(
          icon: Iconsax.setting_2,
          activeIcon: Iconsax.setting5,
          label: 'Config',
          index: 4,
        ),
      ];
    } else {
      // Admin and Barber: All tabs including Customers
      _screens = [
        const HomeScreen(),
        const AppointmentListScreen(),
        const BarberListScreen(),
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
          icon: Iconsax.user_octagon,
          activeIcon: Iconsax.user_octagon5,
          label: 'Barbeiros',
          index: 2,
        ),
        const NavItem(
          icon: Iconsax.scissor,
          activeIcon: Iconsax.scissor5,
          label: 'Servicos',
          index: 3,
        ),
        const NavItem(
          icon: Iconsax.people,
          activeIcon: Iconsax.people5,
          label: 'Clientes',
          index: 4,
        ),
        const NavItem(
          icon: Iconsax.setting_2,
          activeIcon: Iconsax.setting5,
          label: 'Config',
          index: 5,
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
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          // Notification FAB
          Positioned(
            top: MediaQuery.of(context).padding.top + AppSpacing.sm,
            right: AppSpacing.md,
            child: _NotificationButton(
              unreadCount: _unreadNotificationCount,
              onPressed: _openNotifications,
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
        items: _navItems,
      ),
    );
  }
}

/// Notification button with badge
class _NotificationButton extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onPressed;

  const _NotificationButton({
    required this.unreadCount,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppSpacing.borderRadiusFull,
        child: Container(
          padding: AppSpacing.paddingSm,
          decoration: BoxDecoration(
            color: (isDark ? AppColors.darkCard : AppColors.lightCard)
                .withOpacity(0.9),
            borderRadius: AppSpacing.borderRadiusFull,
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                Iconsax.notification,
                color: isDark ? AppColors.iconDark : AppColors.iconLight,
                size: 24,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
