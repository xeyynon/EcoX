import 'dart:io';

import 'package:eco_x/core/alarm_episodes.dart';
import 'package:eco_x/core/co_levels.dart';
import 'package:eco_x/core/data/replay_monitor_repository.dart';
import 'package:eco_x/models/reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime.utc(2025, 9, 30, 9, 0, 0);
  List<Reading> series(List<int> ppm, {Duration step = const Duration(seconds: 5)}) => [
        for (var i = 0; i < ppm.length; i++) Reading(deviceId: 'd', time: t0.add(step * i), ppm: ppm[i]),
      ];
  List<AlarmEpisode> derive(List<Reading> r, {bool live = true}) => deriveEpisodes(r,
      thresholds: CoThresholds.standard, maxGap: const Duration(minutes: 5), deviceLive: live);

  test('one episode per run of alarm readings, with peak and level', () {
    final eps = derive(series([5, 30, 80, 40, 10, 10, 26, 3]));
    expect(eps.length, 2);
    expect(eps[0].peakPpm, 80);
    expect(eps[0].peakLevel, CoLevel.danger);
    expect(eps[0].readingCount, 3);
    expect(eps[0].end, EpisodeEnd.cleared);
    expect(eps[0].clearedAt, t0.add(const Duration(seconds: 20))); // the 10 ppm reading
    expect(eps[1].peakLevel, CoLevel.warning);
  });

  test('still in alarm at the newest reading: ongoing if live, unknown if not reporting', () {
    expect(derive(series([5, 60, 70]), live: true).single.end, EpisodeEnd.ongoing);
    expect(derive(series([5, 60, 70]), live: false).single.end, EpisodeEnd.unknown);
  });

  test('a gap longer than maxGap ends the episode as unknown, never as cleared', () {
    final r = [
      Reading(deviceId: 'd', time: t0, ppm: 90),
      Reading(deviceId: 'd', time: t0.add(const Duration(minutes: 20)), ppm: 90),
      Reading(deviceId: 'd', time: t0.add(const Duration(minutes: 20, seconds: 5)), ppm: 2),
    ];
    final eps = derive(r);
    expect(eps.length, 2);
    expect(eps[0].end, EpisodeEnd.unknown);
    expect(eps[0].clearedAt, isNull);
    expect(eps[1].end, EpisodeEnd.cleared);
  });

  test('no alarm readings -> no episodes', () {
    expect(derive(series([0, 3, 24, 1])), isEmpty);
  });

  test('real recording: expected counts computed independently in Python (MD/simulation.md)', () {
    final recording = Recording.parse(File(Recording.assetPath).readAsStringSync());
    List<Reading> of(String id) => recording.readings.where((r) => r.deviceId == id).toList();

    final pi = derive(of('SN-PI-001'), live: false);
    expect(pi.length, 10);
    expect(pi.where((e) => e.peakPpm >= 50).length, 9);
    expect(pi.where((e) => e.peakLevel == CoLevel.overRange).length, 4);
    expect(pi.first.peakPpm, 316);
    expect(pi.first.start, DateTime.utc(2025, 9, 30, 8, 53, 42, 112, 813));

    final other = derive(of('device_001'), live: false);
    expect(other.length, 4);
    expect(other[1].end, EpisodeEnd.unknown); // followed by a 101-minute gap
  });
}
