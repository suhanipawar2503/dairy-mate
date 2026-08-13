import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.palette),
            title: const Text('Theme'),
            subtitle: const Text('System Default'),
            onTap: () {
              // TODO: Implement theme selection in later phases
            },
          ),
          ListTile(
            leading: const Icon(Icons.currency_rupee),
            title: const Text('Milk Prices'),
            subtitle: const Text('Configure Cow and Buffalo rates'),
            onTap: () {
              // TODO: Implement milk prices settings
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'DairyMate',
                applicationVersion: '1.0.0',
              );
            },
          ),
        ],
      ),
    );
  }
}
