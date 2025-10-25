import 'package:flutter/material.dart';
import 'package:eco_x/routes/app_routes.dart';
import 'package:eco_x/pages/live_data/live_data_page.dart';
import 'package:eco_x/pages/analytics/analytics_page.dart';
import 'package:eco_x/pages/alert/alerts_page.dart';
import 'package:eco_x/pages/setting/setting_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _alertController;
  bool _hasAlert = true; // toggle true if threshold exceeded from API
  int latestPpm =0 ; // replace with live API data
  int alertCount = 0; // replace with live API data

  final List<Map<String, dynamic>> dashboardItems = [];

  @override
  void initState() {
    super.initState();

    _alertController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // Start alert animation if alerts exist
    if (_hasAlert) {
      _alertController.repeat(reverse: true);
    }

    // Initialize dashboard items
    dashboardItems.addAll([
      {
        "title": "Live Data",
        "icon": Icons.show_chart,
        "color": Colors.green,
        "page": const LiveDataPage(),
        "value": latestPpm,
      },
      {
        "title": "Analytics",
        "icon": Icons.bar_chart,
        "color": Colors.blue,
        "page": const AnalyticsPage(),
      },
      {
        "title": "Alerts",
        "icon": Icons.warning,
        "color": Colors.red,
        "page": const AlertsPage(),
        "value": alertCount,
      },
      {
        "title": "Settings",
        "icon": Icons.settings,
        "color": Colors.orange,
        "page": const SettingPage(),
      },
    ]);
  }

  @override
  void dispose() {
    _alertController.dispose();
    super.dispose();
  }

  void _navigate(BuildContext context, Widget page) {
    Navigator.pop(context); // close drawer
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("EcoX Dashboard"),
        centerTitle: true,
        backgroundColor: Colors.green,
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.green),
              child: Text(
                'EcoX Menu',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
            ...dashboardItems.map(
              (item) => ListTile(
                leading: Icon(item['icon']),
                title: Text(item['title']),
                onTap: () => _navigate(context, item['page']),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              },
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          itemCount: dashboardItems.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final item = dashboardItems[index];
            return _DashboardCard(
              title: item['title'],
              icon: item['icon'],
              color: item['color'],
              onTap: () => _navigate(context, item['page']),
              hasAlert: item['title'] == "Alerts" ? _hasAlert : false,
              controller: _alertController,
              value: item['value'],
            );
          },
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool hasAlert;
  final AnimationController? controller;
  final int? value;

  const _DashboardCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    this.hasAlert = false,
    this.controller,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.7), color.withOpacity(0.4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.topRight,
              children: [
                hasAlert && controller != null
                    ? AnimatedBuilder(
                        animation: controller!,
                        builder: (context, child) {
                          double scale = 1 + 0.15 * controller!.value;
                          return Transform.scale(
                            scale: scale,
                            child: Icon(icon, size: 50, color: Colors.white),
                          );
                        },
                      )
                    : Icon(icon, size: 50, color: Colors.white),
                if (value != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "$value",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
