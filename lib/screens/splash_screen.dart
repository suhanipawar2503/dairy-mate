import 'package:flutter/material.dart';
import 'package:dairymate/services/auth_service.dart';
import 'package:dairymate/screens/main_navigation.dart';
import 'package:dairymate/screens/auth/register_screen.dart';
import 'package:dairymate/screens/auth/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);

    _controller.forward();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    // 2-second delay for the animation
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    final bool registered = await _authService.isRegistered();
    final bool loggedIn = await _authService.isLoggedIn();

    if (!registered) {
      // Not registered -> Register
      _goTo(const RegisterScreen());
    } else if (!loggedIn) {
      // Registered but logged out -> Login
      _goTo(const LoginScreen());
    } else {
      // Logged in -> Home / Dashboard
      _goTo(const MainNavigation());
    }
  }

  void _goTo(Widget screen) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.primary, // Emerald green theme primary
      body: Center(
        child: FadeTransition(
          opacity: _animation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Milk drop logo
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colorScheme.onPrimary.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.water_drop,
                  size: 80,
                  color: colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 24),
              // App name
              Text(
                'DairyMate',
                style: theme.textTheme.headlineLarge?.copyWith(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Smart Dairy Management',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onPrimary.withValues(alpha: 0.8),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
