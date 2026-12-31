import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dairymate/providers/dairy_provider.dart';
import 'package:dairymate/services/auth_service.dart';
import 'package:dairymate/screens/auth/login_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = Provider.of<DairyProvider>(context);
    final authService = Provider.of<AuthService>(context, listen: false);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(
                child: Image.asset('assets/logo.jpeg', height: 28, width: 28, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // --- PROFILE HERO SECTION ---
          FutureBuilder<Map<String, dynamic>?>(
            future: authService.getUserData(),
            builder: (context, snapshot) {
              final userData = snapshot.data;
              final name = userData?['name'] ?? 'User';
              final email = userData?['email'] ?? 'email@example.com';
              final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'U';

              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colorScheme.primaryContainer.withValues(alpha: 0.2), colorScheme.surfaceContainer],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: colorScheme.primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: colorScheme.primary,
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: colorScheme.onPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.outline,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 32),

          // --- ACCOUNT SETTINGS ---
          _buildSectionHeader(context, 'Account & Profile'),
          const SizedBox(height: 12),
          _buildSettingsGroup(context, [
            _buildSettingsTile(
              context,
              icon: Icons.person_outline_rounded,
              title: 'Edit Profile',
              subtitle: 'Update name, phone, and village',
              onTap: () => _showEditProfileDialog(context, authService, provider),
            ),
            _buildSettingsTile(
              context,
              icon: Icons.lock_outline_rounded,
              title: 'Security',
              subtitle: 'Change your account password',
              onTap: () => _showChangePasswordDialog(context, authService),
            ),
            _buildSettingsTile(
              context,
              icon: Icons.logout_rounded,
              title: 'Logout',
              titleColor: Colors.orange,
              onTap: () => _confirmLogout(context, authService),
              showDivider: false,
            ),
          ]),

          const SizedBox(height: 32),
          // --- PREFERENCES ---
          _buildSectionHeader(context, 'Preferences'),
          const SizedBox(height: 12),
          _buildSettingsGroup(context, [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.palette_outlined, size: 20, color: colorScheme.primary),
                      const SizedBox(width: 12),
                      Text(
                        'Theme Mode',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'system',
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto_rounded, size: 18),
                        ),
                        ButtonSegment(
                          value: 'light',
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_rounded, size: 18),
                        ),
                        ButtonSegment(
                          value: 'dark',
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_rounded, size: 18),
                        ),
                      ],
                      selected: {provider.settings.themeMode},
                      onSelectionChanged: (Set<String> newSelection) {
                        provider.updateSettings(
                          provider.settings.copyWith(themeMode: newSelection.first),
                        );
                      },
                      style: SegmentedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ]),

          const SizedBox(height: 32),
          // --- ABOUT & SUPPORT ---
          _buildSectionHeader(context, 'Help & Information'),
          const SizedBox(height: 12),
          _buildSettingsGroup(context, [
            _buildSettingsTile(
              context,
              icon: Icons.info_outline_rounded,
              title: 'About DairyMate',
              subtitle: 'Version 1.0.0 (Build 1)',
              onTap: () => _showAppAboutDialog(context, colorScheme),
            ),
            _buildSettingsTile(
              context,
              icon: Icons.help_outline_rounded,
              title: 'Help Center',
              onTap: () => _launchUrl('https://example.com/help'),
            ),
            _buildSettingsTile(
              context,
              icon: Icons.mail_outline_rounded,
              title: 'Contact Support',
              subtitle: 'support@dairymate.com',
              onTap: () => _launchUrl('mailto:support@dairymate.com'),
              showDivider: false,
            ),
          ]),

          const SizedBox(height: 32),
          // --- DATA & CLOUD --- (At the very bottom)
          _buildSectionHeader(context, 'Data & Cloud'),
          const SizedBox(height: 12),
          _buildSettingsGroup(context, [
            _buildSettingsTile(
              context,
              icon: Icons.cloud_sync_rounded,
              title: 'Sync Status',
              subtitle: 'All data is backed up to cloud',
              trailing: const Text('ACTIVE', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 10)),
            ),
            _buildSettingsTile(
              context,
              icon: Icons.delete_sweep_rounded,
              title: 'Reset All Data',
              titleColor: Colors.red,
              onTap: () => _confirmReset(context, provider, authService),
            ),
            _buildSettingsTile(
              context,
              icon: Icons.person_remove_rounded,
              title: 'Delete Account',
              titleColor: colorScheme.error,
              onTap: () => _confirmDeleteAccount(context, authService),
              showDivider: false,
            ),
          ]),
          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
        color: Theme.of(context).colorScheme.outline,
      ),
    );
  }

  Widget _buildSettingsGroup(BuildContext context, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? titleColor,
    bool showDivider = true,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      children: [
        ListTile(
          onTap: onTap,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (titleColor ?? colorScheme.primary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: titleColor ?? colorScheme.primary, size: 20),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: titleColor ?? colorScheme.onSurface,
            ),
          ),
          subtitle: subtitle != null
              ? Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.outline, fontWeight: FontWeight.bold),
                )
              : null,
          trailing: trailing ?? const Icon(Icons.chevron_right_rounded, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        ),
        if (showDivider)
          Divider(indent: 56, endIndent: 16, height: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
      ],
    );
  }

  void _showAppAboutDialog(BuildContext context, ColorScheme colorScheme) {
    showAboutDialog(
      context: context,
      applicationName: 'DairyMate',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/logo.jpeg',
            width: 48,
            height: 48,
            fit: BoxFit.cover,
          ),
        ),
      ),
      children: const [
        Padding(
          padding: EdgeInsets.only(top: 16),
          child: Text(
            'The complete companion for modern dairy farm management. Track milk collection, manage billing cycles, and monitor animal health with ease.',
          ),
        ),
      ],
    );
  }

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  void _showEditProfileDialog(BuildContext context, AuthService authService, DairyProvider provider) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final userData = await authService.getUserData();
    if (userData == null) return;

    final nameController = TextEditingController(text: userData['name']);
    final phoneController = TextEditingController(text: userData['phone']);
    final villageController = TextEditingController(text: userData['village']);

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: colorScheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                      child: Icon(Icons.edit_rounded, color: colorScheme.primary, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Text('Edit Profile', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  ],
                ),
                const SizedBox(height: 24),
                _buildField(nameController, 'Full Name', Icons.person_outline_rounded, colorScheme),
                const SizedBox(height: 16),
                _buildField(phoneController, 'Phone Number', Icons.phone_android_rounded, colorScheme, keyboardType: TextInputType.phone),
                const SizedBox(height: 16),
                _buildField(villageController, 'Village', Icons.location_on_outlined, colorScheme),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: const Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await authService.updateUserProfile(
                            name: nameController.text.trim(),
                            phone: phoneController.text.trim(),
                            village: villageController.text.trim(),
                          );
                          await provider.loadUserName();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('SAVE'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController controller, String label, IconData icon, ColorScheme colorScheme, {TextInputType? keyboardType}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthService authService) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.lock_reset_rounded, color: Colors.orange, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Text('Security', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 24),
              _buildField(currentPasswordController, 'Current Password', Icons.lock_open_rounded, colorScheme),
              const SizedBox(height: 16),
              _buildField(newPasswordController, 'New Password', Icons.lock_outline_rounded, colorScheme),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('CANCEL'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          await authService.reauthenticate(currentPasswordController.text);
                          await authService.updatePassword(newPasswordController.text);
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Password updated'), behavior: SnackBarBehavior.floating),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Verification failed'), backgroundColor: colorScheme.error),
                            );
                          }
                        }
                      },
                      child: const Text('UPDATE'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthService authService) {
    final colorScheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.logout_rounded, color: Colors.orange, size: 32),
              ),
              const SizedBox(height: 20),
              const Text('Logout?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
              const SizedBox(height: 12),
              Text(
                'Are you sure you want to sign out of your account?',
                textAlign: TextAlign.center,
                style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await authService.logout();
                        if (context.mounted) {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
                      child: const Text('LOGOUT'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmReset(BuildContext context, DairyProvider provider, AuthService authService) {
    final colorScheme = Theme.of(context).colorScheme;
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: colorScheme.error.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: Icon(Icons.delete_sweep_rounded, color: colorScheme.error, size: 32),
                ),
                const SizedBox(height: 20),
                const Text('Reset Data?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                const SizedBox(height: 12),
                Text(
                  'This will permanently delete all farm records from the cloud. This cannot be undone.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    errorText: errorMessage,
                    prefixIcon: const Icon(Icons.lock_outline),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: isLoading ? null : () => Navigator.pop(ctx),
                        child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isLoading ? null : () async {
                          setState(() {
                            isLoading = true;
                            errorMessage = null;
                          });
                          try {
                            await authService.reauthenticate(passwordController.text);
                            await provider.resetAllData();
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('All data has been reset'), behavior: SnackBarBehavior.floating),
                              );
                            }
                          } catch (e) {
                            setState(() {
                              isLoading = false;
                              errorMessage = 'Incorrect password';
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: colorScheme.error, foregroundColor: Colors.white),
                        child: isLoading 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('RESET ALL'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteAccount(BuildContext context, AuthService authService) {
    final colorScheme = Theme.of(context).colorScheme;
    final passwordController = TextEditingController();
    bool isLoading = false;
    String? errorMessage;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: colorScheme.error.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: Icon(Icons.person_remove_rounded, color: colorScheme.error, size: 32),
                ),
                const SizedBox(height: 20),
                const Text('Delete Account?', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                const SizedBox(height: 12),
                Text(
                  'Your account and all farm data will be permanently removed. Irreversible action.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorScheme.outline, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    errorText: errorMessage,
                    prefixIcon: const Icon(Icons.lock_outline),
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: isLoading ? null : () => Navigator.pop(ctx),
                        child: Text('CANCEL', style: TextStyle(fontWeight: FontWeight.w900, color: colorScheme.outline)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: isLoading ? null : () async {
                          setState(() {
                            isLoading = true;
                            errorMessage = null;
                          });
                          try {
                            await authService.reauthenticate(passwordController.text);
                            await authService.deleteAccount();
                            if (ctx.mounted) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                                (route) => false,
                              );
                            }
                          } catch (e) {
                            setState(() {
                              isLoading = false;
                              errorMessage = 'Incorrect password';
                            });
                          }
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: colorScheme.error, foregroundColor: Colors.white),
                        child: isLoading 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('DELETE'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
