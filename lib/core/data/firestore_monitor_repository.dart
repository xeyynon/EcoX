import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/reading.dart';
import 'monitor_repository.dart';

/// Live data from Firestore, matching what the Pi actually wrote
/// (MD/research/lane1_data_contract.md):
/// - `readings/{auto}`: deviceId, coLevel (int ppm), timestamp (ISO string today;
///   a Firestore Timestamp is also accepted).
/// - `devices/{id}`: name, location{name}.
///
/// Bounded: only the newest [limit] readings are listened to, never the whole
/// collection (free-plan read quota, MD/cost.md).
class FirestoreMonitorRepository implements MonitorRepository {
  FirestoreMonitorRepository(this._db, {this.limit = 500});

  final FirebaseFirestore _db;
  final int limit;

  @override
  DataSourceInfo get info => const DataSourceInfo(simulated: false, label: 'Live data from Firestore');

  @override
  DateTime now() => DateTime.now();

  @override
  Stream<MonitorSnapshot> get snapshots {
    final devices = _db.collection('devices').snapshots();
    final readings = _db
        .collection('readings')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots();
    return _combine(devices, readings);
  }

  Stream<MonitorSnapshot> _combine(
    Stream<QuerySnapshot<Map<String, dynamic>>> devicesStream,
    Stream<QuerySnapshot<Map<String, dynamic>>> readingsStream,
  ) {
    late StreamController<MonitorSnapshot> controller;
    StreamSubscription? a, b;
    QuerySnapshot<Map<String, dynamic>>? lastDevices, lastReadings;

    void emit() {
      if (lastReadings == null) return; // devices alone are not enough to draw anything
      controller.add(parseSnapshot(
        deviceDocs: [for (final d in lastDevices?.docs ?? const []) (d.id, d.data())],
        readingDocs: [for (final d in lastReadings!.docs) d.data()],
        readingLimit: limit,
      ));
    }

    controller = StreamController<MonitorSnapshot>(
      onListen: () {
        a = devicesStream.listen((s) {
          lastDevices = s;
          emit();
        }, onError: controller.addError);
        b = readingsStream.listen((s) {
          lastReadings = s;
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await a?.cancel();
        await b?.cancel();
      },
    );
    return controller.stream;
  }

  /// Pure parsing, kept static so tests can feed it real document shapes.
  static MonitorSnapshot parseSnapshot({
    required List<(String, Map<String, dynamic>)> deviceDocs,
    required List<Map<String, dynamic>> readingDocs,
    int? readingLimit,
  }) {
    final devices = <String, Device>{
      for (final (id, data) in deviceDocs)
        id: Device(
          id: id,
          name: data['name'] as String?,
          locationName: (data['location'] is Map) ? (data['location'] as Map)['name'] as String? : null,
        ),
    };
    final byDevice = <String, List<Reading>>{};
    var skipped = 0;
    for (final data in readingDocs) {
      final reading = parseReading(data);
      if (reading == null) {
        skipped++;
        continue;
      }
      byDevice.putIfAbsent(reading.deviceId, () => []).add(reading);
      devices.putIfAbsent(reading.deviceId, () => Device(id: reading.deviceId));
    }
    for (final list in byDevice.values) {
      list.sort((x, y) => x.time.compareTo(y.time));
    }
    return MonitorSnapshot(
      devices: devices.values.toList(),
      readingsByDevice: byDevice,
      skippedReadings: skipped,
      readingLimit: readingLimit,
    );
  }

  static Reading? parseReading(Map<String, dynamic> data) {
    final id = data['deviceId'];
    final ppm = data['coLevel'];
    final ts = data['timestamp'];
    if (id is! String || id.isEmpty || ppm is! num) return null;
    DateTime? time;
    if (ts is Timestamp) time = ts.toDate().toUtc();
    if (ts is String) time = DateTime.tryParse(ts)?.toUtc();
    if (time == null) return null;
    return Reading(deviceId: id, time: time, ppm: ppm.round());
  }

  @override
  void dispose() {}
}
