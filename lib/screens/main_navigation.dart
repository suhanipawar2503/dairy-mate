import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/screens/home_screen.dart';
import 'package:dairymate/screens/milk_screen.dart';
import 'package:dairymate/screens/bills_screen.dart';
import 'package:dairymate/screens/breeding_screen.dart';

class MainNavigation extends StatelessWidget {
  const MainNavigation({super.key});

  final List<Widget> _screens = const [
    HomeScreen(),
    MilkScreen(),
    BillsScreen(),
    BreedingScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        final currentIndex = provider.currentTab.index;

        return Scaffold(
          body: IndexedStack(
            index: currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: currentIndex,
            elevation: 8,
            onDestinationSelected: (index) {
              final newTab = MainTab.values[index];
              provider.setTab(newTab);
              
              if (newTab == MainTab.home) {
                provider.backgroundRefresh();
              }
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.water_drop_outlined),
                selectedIcon: Icon(Icons.water_drop_rounded),
                label: 'Milk',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Bills',
              ),
              NavigationDestination(
                icon: Icon(Icons.pets_outlined),
                selectedIcon: Icon(Icons.pets_rounded),
                label: 'Breeding',
              ),
            ],
          ),
        );
      },
    );
  }
}
