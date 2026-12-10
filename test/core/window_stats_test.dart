import 'dart:io';

import 'package:eco_x/core/data/replay_monitor_repository.dart';
import 'package:eco_x/core/window_stats.dart';
import 'package:eco_x/models/reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty window: no numbers, zero coverage (shown as a dash, not 0 ppm)', () {
    final s = WindowStats.of(const [],
        now: DateTime.utc(2025), window: const Duration(minutes: 10), interval: const Duration(seconds: 5));
    expect(s.count, 0);
    expect(s.minPpm, isNull);
    expect(s.avgPpm, isNull);
    expect(s.maxPpm, isNull);
    expect(s.coverage, 0);
  });

  test('readings exactly at the window start and at now are both counted', () {
    final now = DateTime.utc(2025, 1, 1, 0, 10);
    final r = [
      Reading(deviceId: 'd', time: now.subtract(const Duration(minutes: 10)), ppm: 7),
      Reading(deviceId: 'd', time: now, ppm: 9),
      Reading(deviceId: 'd', time: now.subtract(const Duration(minutes: 10, seconds: 1)), ppm: 99), // outside
    ];
    final s = WindowStats.of(r, now: now, window: const Duration(minutes: 10), interval: const Duration(seconds: 5));
    expect(s.count, 2);
    expect(s.maxPpm, 9);
  });

  test('coverage is capped at 100%', () {
    final now = DateTime.utc(2025, 1, 1, 0, 1);
    final r = [for (var i = 0; i < 100; i++) Reading(deviceId: 'd', time: now.subtract(Duration(seconds: i)), ppm: 1)];
    final s = WindowStats.of(r, now: now, window: const Duration(minutes: 1), interval: const Duration(seconds: 5));
    expect(s.coverage, 1);
  });

  test('real recording 09:40-09:50 UTC: hand-computed in Python (n 113, min 4, max 1000, avg 190.009, cover 94.17%)', () {
    final recording = Recording.parse(File(Recording.assetPath).readAsStringSync());
    final pi = recording.readings.where((r) => r.deviceId == 'SN-PI-001').toList();
    final s = WindowStats.of(pi,
        now: DateTime.utc(2025, 9, 30, 9, 50),
        window: const Duration(minutes: 10),
        interval: const Duration(seconds: 5));
    expect(s.count, 113);
    expect(s.minPpm, 4);
    expect(s.maxPpm, 1000);
    expect(s.avgPpm, closeTo(190.009, 0.001));
    expect(s.coverage, closeTo(0.9417, 0.0001));
  });
}
