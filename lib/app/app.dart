import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/alarms/alarms_page.dart';
import '../features/device_detail/device_detail_page.dart';
import '../features/devices/devices_page.dart';
import '../features/settings/settings_page.dart';
import 'theme/theme.dart';
import 'theme/theme_mode.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const DevicesPage(),
      routes: [
        GoRoute(
          path: 'device/:id',
          builder: (_, state) => DeviceDetailPage(deviceId: state.pathParameters['id']!),
        ),
        GoRoute(path: 'alarms', builder: (_, _) => const AlarmsPage()),
        GoRoute(path: 'settings', builder: (_, _) => const SettingsPage()),
      ],
    ),
  ]);
  ref.onDispose(router.dispose);
  return router;
});

class EcoxApp extends ConsumerWidget {
  const EcoxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'EcoX',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
