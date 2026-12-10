import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:eco_x/core/data/firestore_monitor_repository.dart';
import 'package:eco_x/core/data/replay_monitor_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Recording asset', () {
    test('parses the bundled recording: 1,124 readings, 2 devices, ascending, CO only', () {
      final rec = Recording.parse(File(Recording.assetPath).readAsStringSync());
      expect(rec.readings.length, 1124);
      expect(rec.devices.map((d) => d.id), containsAll(['SN-PI-001', 'device_001']));
      for (var i = 1; i < rec.readings.length; i++) {
        expect(rec.readings[i].time.isBefore(rec.readings[i - 1].time), isFalse);
      }
      expect(rec.readings.map((r) => r.ppm).reduce((a, b) => a > b ? a : b), 1000);
      // device_001 has no device record: name stays null, never invented.
      expect(rec.devices.firstWhere((d) => d.id == 'device_001').name, isNull);
    });
  });

  group('ReplayMonitorRepository', () {
    late Recording rec;
    setUp(() => rec = Recording.parse(File(Recording.assetPath).readAsStringSync()));

    test('simulated clock runs at speed x and only releases readings up to it', () {
      var wall = DateTime.utc(2026, 12, 9, 12);
      final start = DateTime.utc(2025, 9, 30, 9, 28); // just before an alarm cluster
      final repo = ReplayMonitorRepository(
          recording: rec, startAt: start, speed: 10, wallClock: () => wall, autoTick: false);
      addTearDown(repo.dispose);

      expect(repo.info.simulated, isTrue);
      expect(repo.recordingNow, start);
      final before = repo.latest!.readingsFor('SN-PI-001');
      expect(before.last.time.isAfter(repo.now()), isFalse);
      // readings carry shifted (today's) times, not 2025 ones
      expect(before.last.time.year, 2026);

      wall = wall.add(const Duration(minutes: 1)); // = 10 min of recording
      repo.tick();
      expect(repo.recordingNow, DateTime.utc(2025, 9, 30, 9, 38));
      final after = repo.latest!.readingsFor('SN-PI-001');
      expect(after.length, greaterThan(before.length));
      expect(after.any((r) => r.ppm >= 1000), isTrue); // 09:28:51 reached the sensor maximum
      expect(after.last.time.isAfter(repo.now()), isFalse);
    });

    test('finished after the last reading; nothing new is invented', () {
      var wall = DateTime.utc(2026, 12, 9, 12);
      final repo = ReplayMonitorRepository(
          recording: rec, startAt: rec.lastTime, speed: 1, wallClock: () => wall, autoTick: false);
      addTearDown(repo.dispose);
      final total = repo.latest!.readingsByDevice.values.fold<int>(0, (n, l) => n + l.length);
      expect(total, 1124);
      wall = wall.add(const Duration(hours: 1));
      repo.tick();
      expect(repo.finished, isTrue);
      expect(repo.latest!.readingsByDevice.values.fold<int>(0, (n, l) => n + l.length), 1124);
    });

    test('a new listener gets the current snapshot immediately', () async {
      final repo = ReplayMonitorRepository(recording: rec, startAt: rec.lastTime, autoTick: false);
      addTearDown(repo.dispose);
      final first = await repo.snapshots.first.timeout(const Duration(seconds: 2));
      expect(first.readingsFor('SN-PI-001'), isNotEmpty);
    });
  });

  group('Firestore parsing (real document shapes from the export)', () {
    test('accepts ISO-string and Timestamp times, skips malformed docs and counts them', () {
      final snap = FirestoreMonitorRepository.parseSnapshot(
        deviceDocs: [
          ('SN-PI-001', {'name': 'Miner Safety Monitor - Main Room', 'location': {'name': 'Main Room', 'lat': 1, 'lng': 2}})
        ],
        readingDocs: [
          {'deviceId': 'SN-PI-001', 'coLevel': 12, 'timestamp': '2025-09-30T17:08:20.512602Z', 'status': 'Normal'},
          {'deviceId': 'SN-PI-001', 'coLevel': 1000, 'timestamp': Timestamp.fromDate(DateTime.utc(2025, 9, 30, 9, 30))},
          {'deviceId': 'device_001', 'coLevel': 44, 'timestamp': '2025-09-29T18:21:25.253211Z'},
          {'deviceId': 'SN-PI-001', 'timestamp': '2025-09-30T10:00:00Z'}, // no coLevel
          {'coLevel': 3, 'timestamp': '2025-09-30T10:00:00Z'}, // no deviceId
          {'deviceId': 'SN-PI-001', 'coLevel': 3, 'timestamp': 'yesterday'}, // bad time
        ],
      );
      expect(snap.skippedReadings, 3);
      final pi = snap.readingsFor('SN-PI-001');
      expect(pi.length, 2);
      expect(pi.first.ppm, 1000); // sorted ascending: 09:30 before 17:08
      expect(snap.devices.map((d) => d.id), containsAll(['SN-PI-001', 'device_001']));
      expect(snap.devices.firstWhere((d) => d.id == 'SN-PI-001').locationName, 'Main Room');
      expect(snap.devices.firstWhere((d) => d.id == 'device_001').displayName, 'device_001');
    });
  });
}
