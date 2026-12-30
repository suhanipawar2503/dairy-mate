import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dairymate/firebase_options.dart';
import 'package:dairymate/screens/splash_screen.dart';
import 'package:dairymate/theme/app_theme.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/repositories/dairy_repository.dart';
import 'package:dairymate/repositories/firebase_dairy_repository.dart';
import 'package:dairymate/services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  runApp(const DairyMateApp());
}

class DairyMateApp extends StatelessWidget {
  final AuthService? authService;
  final DairyRepository? repository;
  
  const DairyMateApp({
    super.key,
    this.authService,
    this.repository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(
          create: (_) => authService ?? AuthService(),
        ),
        StreamProvider<User?>(
          create: (context) => context.read<AuthService>().authStateChanges,
          initialData: null,
        ),
        ChangeNotifierProxyProvider<User?, DairyProvider>(
          create: (_) => DairyProvider(repository ?? FirebaseDairyRepository()),
          update: (_, user, previous) {
            // Recreate the provider with the current UID to ensure data isolation
            return DairyProvider(
              repository ?? FirebaseDairyRepository(),
              user?.uid ?? '',
            );
          },
        ),
      ],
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
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
