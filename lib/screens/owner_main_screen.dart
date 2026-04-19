import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'owner_dashboard_screen.dart';
import 'owner_manage_menu_screen.dart';
import 'owner_bookings_screen.dart';
import 'owner_account_screen.dart';
import 'owner_reviews_screen.dart';

class OwnerMainScreen extends StatefulWidget {
  const OwnerMainScreen({super.key});

  @override
  State<OwnerMainScreen> createState() => _OwnerMainScreenState();
}

class _OwnerMainScreenState extends State<OwnerMainScreen> {
  int _currentIndex = 0;
  int _homeReloadKey = 0;
  int _bookingsTab = 0;

  void _goHome() {
    setState(() {
      _homeReloadKey++;
      _currentIndex = 0;
    });
  }

  void _switchToBookings({int subTab = 0}) {
    setState(() {
      _currentIndex = 2;
      _bookingsTab = subTab;
    });
  }

  List<Widget> get _tabs => [
    OwnerDashboardScreen(
      onTabSwitch: (i) => setState(() => _currentIndex = i),
      onSwitchBookingsTab: _switchToBookings,
      reloadKey: _homeReloadKey,
    ),
    const OwnerManageMenuScreen(),
    OwnerBookingsScreen(initialTab: _bookingsTab),
    OwnerAccountScreen(onGoHome: _goHome),
    const OwnerReviewsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() {
            if (i == 0 && _currentIndex != 0) _homeReloadKey++;
            _currentIndex = i;
          }),
          backgroundColor: AppColors.cardBackground,
          selectedItemColor: AppColors.sageDark,
          unselectedItemColor: AppColors.iconGray,
          selectedLabelStyle: const TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.restaurant_menu_outlined),
              activeIcon: Icon(Icons.restaurant_menu),
              label: 'Menu',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.calendar_today),
              label: 'Bookings',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Account',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.star_outline),
              activeIcon: Icon(Icons.star),
              label: 'Reviews',
            ),
          ],
        ),
      ),
    );
  }
}
