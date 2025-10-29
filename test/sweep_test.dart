import 'dart:io';

import 'package:eco_x/app/app.dart';
import 'package:eco_x/core/data/providers.dart';
import 'package:eco_x/core/data/replay_monitor_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Playbook UI-72: every screen at 1.3x and 2.0x text on a 320 dp phone, both
/// themes. Any RenderFlex overflow fails the test. Data: the replay positioned
/// inside the 09:46 alarm (reading at the sensor maximum), the busiest state.
void main() {
  final recording = Recording.parse(File(Recording.assetPath).readAsStringSync());

  for (final brightness in Brightness.values) {
    for (final scale in [1.3, 2.0]) {
      testWidgets('no overflow: 320 dp, ${scale}x text, ${brightness.name}', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(ProviderScope(
          retry: (_, _) => null,
          overrides: [
            recordingProvider.overrideWith((ref) async => recording),
            repositoryProvider.overrideWith((ref) async {
              final repo = ReplayMonitorRepository(
                  recording: recording, startAt: DateTime.utc(2025, 9, 30, 9, 47), autoTick: false);
              ref.onDispose(repo.dispose);
              return repo;
            }),
          ],
          child: const EcoxApp(),
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
        for (final path in ['/', '/device/SN-PI-001', '/device/device_001', '/alarms', '/settings']) {
          router.go(path);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 600));
          // Scroll through the whole screen so lazily built rows are laid out too.
          final list = find.byType(Scrollable);
          if (list.evaluate().isNotEmpty) {
            for (var i = 0; i < 8; i++) {
              await tester.drag(list.first, const Offset(0, -400));
              await tester.pump(const Duration(milliseconds: 100));
            }
          }
          expect(tester.takeException(), isNull, reason: 'overflow or error on $path');
        }

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
