import 'package:flutter/material.dart';
import 'package:dairymate/services/auth_service.dart';
import 'package:dairymate/screens/auth/login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _villageController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  
  final AuthService _authService = AuthService();
  bool _obscurePassword = true;
  bool _isLoading = false;

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await _authService.register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        village: _villageController.text.trim(),
        password: _passwordController.text,
      );

      // Registration is complete, but let's logout as per the previous flow 
      // where user goes back to LoginScreen.
      await _authService.logout();

      if (!mounted) return;
      setState(() => _isLoading = false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful! Please login.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _villageController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(), // Disable user scrolling
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Reduced Icon Size
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.pets, size: 40, color: colorScheme.primary),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Reduced Headline and Subtitle
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'Create Account',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Join DairyMate today.',
                                style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.outline),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Compact Fields
                        _buildField(_nameController, 'Full Name', Icons.person_outline, validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          return null;
                        }),
                        _buildField(_emailController, 'Email Address', Icons.email_outlined, keyboardType: TextInputType.emailAddress, validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (!v.contains('@')) return 'Invalid email';
                          return null;
                        }),
                        _buildField(_phoneController, 'Mobile Number', Icons.phone_android_outlined, maxLength: 10, keyboardType: TextInputType.phone, validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (v.length != 10) return 'Must be 10 digits';
                          return null;
                        }),
                        _buildField(_villageController, 'Village', Icons.location_on_outlined, validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
                        
                        // Password with visibility toggle
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              isDense: true,
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                              contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off, size: 20),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            enabled: !_isLoading,
                            validator: (v) => (v == null || v.length < 6) ? 'Min 6 chars' : null,
                          ),
                        ),
                        
                        _buildField(_confirmPasswordController, 'Confirm Password', Icons.lock_reset_outlined, obscureText: _obscurePassword, validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (v != _passwordController.text) return 'Mismatch';
                          return null;
                        }),

                        const SizedBox(height: 16),

                        // Register Button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: colorScheme.onPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                            child: _isLoading 
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text(
                                  'CREATE ACCOUNT',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1),
                                ),
                          ),
                        ),
                        
                        const SizedBox(height: 8),

                        // Footer
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Already have an account? ', style: TextStyle(color: colorScheme.outline, fontSize: 13)),
                            TextButton(
                              onPressed: _isLoading ? null : () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                                );
                              },
                              child: const Text('Login', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController controller, 
    String label, 
    IconData icon, {
    int? maxLength,
    TextInputType? keyboardType,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        maxLength: maxLength,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          counterText: '',
          prefixIcon: Icon(icon, size: 20),
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
        enabled: !_isLoading,
        validator: validator,
      ),
    );
  }
}
