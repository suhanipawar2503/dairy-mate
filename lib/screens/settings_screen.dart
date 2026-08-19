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
    final authService = AuthService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- APP INFORMATION ---
          _buildSectionHeader(context, 'App Information', Icons.info_outline),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About'),
                  subtitle: const Text('Learn more about DairyMate'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'DairyMate',
                      applicationVersion: '1.0.0',
                      applicationIcon: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Icon(Icons.pets, size: 48, color: colorScheme.primary),
                      ),
                      children: const [
                        Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'DairyMate is designed for dairy farmers to track daily milk production, '
                            'manage billing periods, monitor breeding cycles, and maintain livestock records. '
                            '\n\nBuilt with modern tools to ensure your farm data is always safe and accessible.',
                          ),
                        ),
                      ],
                    );
                  },
                ),
                Divider(indent: 16, endIndent: 16, height: 1, color: colorScheme.outlineVariant),
                const ListTile(
                  leading: Icon(Icons.system_update),
                  title: Text('Version'),
                  subtitle: Text('1.0.0 (Build 1)'),
                  trailing: Text('Up to date', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // --- APPEARANCE ---
          _buildSectionHeader(context, 'Appearance', Icons.palette_outlined),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text('Theme Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'system',
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto),
                        ),
                        ButtonSegment(
                          value: 'light',
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode),
                        ),
                        ButtonSegment(
                          value: 'dark',
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode),
                        ),
                      ],
                      selected: {provider.settings.themeMode},
                      onSelectionChanged: (Set<String> newSelection) {
                        final newMode = newSelection.first;
                        provider.updateSettings(
                          provider.settings.copyWith(themeMode: newMode),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // --- ACCOUNT ---
          _buildSectionHeader(context, 'Account', Icons.person_outline),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.orange),
              title: const Text('Logout'),
              subtitle: const Text('Sign out from your account'),
              onTap: () => _confirmLogout(context, authService),
            ),
          ),
          const SizedBox(height: 24),

          // --- DATA MANAGEMENT ---
          _buildSectionHeader(context, 'Data Management', Icons.storage_outlined),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.refresh, color: Colors.blue),
                  title: const Text('Reset Local Cache'),
                  subtitle: const Text('Clears local temporary data and re-syncs'),
                  onTap: () => _confirmResetCache(context, provider),
                ),
                Divider(indent: 16, endIndent: 16, height: 1, color: colorScheme.outlineVariant),
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: const Text('Reset All Data', style: TextStyle(color: Colors.red)),
                  subtitle: const Text('Permanently delete all records from cloud'),
                  onTap: () => _confirmReset(context, provider),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // --- SUPPORT ---
          _buildSectionHeader(context, 'Support', Icons.support_agent_outlined),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Help & FAQs'),
                  subtitle: const Text('Guides and assistance'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _launchUrl('https://example.com/help'),
                ),
                Divider(indent: 16, endIndent: 16, height: 1, color: colorScheme.outlineVariant),
                ListTile(
                  leading: const Icon(Icons.mail_outline),
                  title: const Text('Contact Us'),
                  subtitle: const Text('support@dairymate.com'),
                  onTap: () => _launchUrl('mailto:support@dairymate.com'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, IconData icon) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  void _confirmLogout(BuildContext context, AuthService authService) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text('Are you sure you want to logout from your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          TextButton(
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
            child: const Text('LOGOUT'),
          ),
        ],
      ),
    );
  }

  void _confirmResetCache(BuildContext context, DairyProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Local Cache?'),
        content: const Text(
          'This will clear your local temporary files and force a re-sync with the server. '
          'Your farm data will NOT be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.resetLocalCache();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Local cache cleared and re-synced.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('RESET CACHE'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, DairyProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
          'This will permanently delete all milk records, breeding data, and billing periods from the cloud. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.resetAllData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('All cloud data has been reset.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('RESET'),
          ),
        ],
      ),
    );
  }
}
