import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/screens/home_screen.dart';
import 'package:dairymate/screens/milk_screen.dart';
import 'package:dairymate/screens/bills_screen.dart';
import 'package:dairymate/screens/breeding_screen.dart';
import 'package:dairymate/screens/settings_screen.dart';

class MainNavigation extends StatelessWidget {
  const MainNavigation({super.key});

  final List<Widget> _screens = const [
    HomeScreen(),
    MilkScreen(),
    BillsScreen(),
    BreedingScreen(),
  ];

  final List<String> _titles = const [
    'DairyMate',
    'Milk Records',
    'Billing Periods',
    'Breeding Records',
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<DairyProvider>(
      builder: (context, provider, child) {
        final currentIndex = provider.currentTab.index;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[currentIndex]),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SettingsScreen()),
                  );
                },
              ),
            ],
          ),
          body: IndexedStack(
            index: currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: (index) {
              provider.setTab(MainTab.values[index]);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.water_drop_outlined),
                selectedIcon: Icon(Icons.water_drop),
                label: 'Milk',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Bills',
              ),
              NavigationDestination(
                icon: Icon(Icons.pets_outlined),
                selectedIcon: Icon(Icons.pets),
                label: 'Breeding',
              ),
            ],
          ),
        );
      },
    );
  }
}
