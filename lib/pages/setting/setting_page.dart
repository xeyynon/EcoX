import 'package:flutter/material.dart';
import 'package:eco_x/routes/app_routes.dart';
import '../../widgets/app_logo.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // App Logo
            const AppLogo(size: 120, circular: true),
            const SizedBox(height: 24),

            // Section: Preferences
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text("Enable Notifications"),
                      value: _notificationsEnabled,
                      onChanged: (val) {
                        setState(() {
                          _notificationsEnabled = val;
                        });
                      },
                      secondary: const Icon(Icons.notifications),
                    ),
                    const Divider(),
                    SwitchListTile(
                      title: const Text("Enable Dark Mode"),
                      value: _darkModeEnabled,
                      onChanged: (val) {
                        setState(() {
                          _darkModeEnabled = val;
                        });
                      },
                      secondary: const Icon(Icons.dark_mode),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Section: Data & Account
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.lock_reset),
                      title: const Text("Reset Data"),
                      subtitle: const Text("Clear cached data and logs"),
                      onTap: () {
                        // Add reset functionality here
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text("Confirm Reset"),
                            content: const Text(
                              "Are you sure you want to reset all data?",
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text("Cancel"),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  // Reset logic
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Data has been reset!"),
                                    ),
                                  );
                                },
                                child: const Text("Reset"),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: const Text("About"),
                      subtitle: const Text("Version 0.0.0"),
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
