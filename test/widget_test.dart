import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:eco_x/app/app.dart';
import 'package:eco_x/core/data/monitor_repository.dart';
import 'package:eco_x/core/data/providers.dart';
import 'package:eco_x/core/data/replay_monitor_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget tests run the real app shell against the bundled recording.
/// Firebase is not started in tests, so the app opens in simulation mode.
void main() {
  late Recording recording;
  setUpAll(() => recording = Recording.parse(File(Recording.assetPath).readAsStringSync()));

  Future<void> pumpApp(WidgetTester tester, {List overrides = const []}) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [
        recordingProvider.overrideWith((ref) async => recording),
        ...overrides,
      ],
      child: const EcoxApp(),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> unmount(WidgetTester tester) async {
    // Dispose providers so the replay and clock timers stop.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('opens on simulated data, says so, and shows the real devices', (tester) async {
    await pumpApp(tester);
    expect(find.textContaining('Simulated  Replay of the 29-30 Sep 2025 recording'), findsOneWidget);
    expect(find.text('Miner Safety Monitor - Main Room'), findsOneWidget);
    expect(find.text('device_001'), findsOneWidget); // no invented name
    // device_001 stopped 13 h before 09:25 in the recording: never shown as live.
    expect(find.textContaining('Not reporting'), findsWidgets);
    // Old fake values are gone.
    expect(find.text('CO2 Avg'), findsNothing);
    expect(find.text('EcoX Dashboard'), findsNothing);
    await unmount(tester);
  });

  testWidgets('device screen shows the reading, its freshness, the scale and the caveat', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Miner Safety Monitor - Main Room'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Readings'), findsOneWidget);
    expect(find.textContaining('Updated'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Scale\. Warning from 25, Danger from 50')), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('not a certified gas detector'), 300);
    expect(find.textContaining('not a certified gas detector'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a database permission error is explained with a way forward, not a spinner', (tester) async {
    await pumpApp(tester, overrides: [
      snapshotProvider.overrideWith((ref) => Stream<MonitorSnapshot>.error(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'))),
    ]);
    expect(find.text("Couldn't load live data"), findsOneWidget);
    expect(find.textContaining('security rules do not allow'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Open the simulation'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await unmount(tester);
  });

  testWidgets('alarm history lists derived alarms without pop-up dialogs', (tester) async {
    await pumpApp(tester, overrides: [
      // Replay positioned after the last reading, so every alarm is in the past.
      repositoryProvider.overrideWith((ref) async {
        final repo = ReplayMonitorRepository(
            recording: recording, startAt: recording.lastTime.add(const Duration(minutes: 1)), autoTick: false);
        ref.onDispose(repo.dispose);
        return repo;
      }),
    ]);
    await tester.tap(find.byTooltip('Alarm history'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('14 alarms in the loaded data.'), findsOneWidget); // 10 + 4, MD/simulation.md
    expect(find.byType(AlertDialog), findsNothing);
    await unmount(tester);
  });
}
