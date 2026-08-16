import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dairymate/screens/main_navigation.dart';
import 'package:dairymate/theme/app_theme.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/repositories/local_dairy_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DairyMateApp());
}

class DairyMateApp extends StatelessWidget {
  final DairyRepository? repository;
  
  const DairyMateApp({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DairyProvider(repository ?? LocalDairyRepository()),
      child: Consumer<DairyProvider>(
        builder: (context, provider, child) {
          final themeModeStr = provider.settings.themeMode;
          ThemeMode themeMode;
          switch (themeModeStr) {
            case 'light':
              themeMode = ThemeMode.light;
              break;
            case 'dark':
              themeMode = ThemeMode.dark;
              break;
            default:
              themeMode = ThemeMode.system;
          }

          return MaterialApp(
            title: 'DairyMate',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme(),
            darkTheme: AppTheme.darkTheme(),
            themeMode: themeMode,
            home: const MainNavigation(),
          );
        },
      ),
    );
  }
}
