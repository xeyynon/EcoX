import '../../models/reading.dart';

/// Everything the screens need at one moment: the devices and, per device, its
/// recent readings in ascending time order.
class MonitorSnapshot {
  const MonitorSnapshot({
    required this.devices,
    required this.readingsByDevice,
    this.skippedReadings = 0,
    this.readingLimit,
  });

  final List<Device> devices;
  final Map<String, List<Reading>> readingsByDevice;

  /// Stored readings that could not be read (missing or malformed fields).
  final int skippedReadings;

  /// When set, only the newest [readingLimit] readings were fetched (the UI says so).
  final int? readingLimit;

  List<Reading> readingsFor(String deviceId) => readingsByDevice[deviceId] ?? const [];
}

/// Where the data comes from, in the user's words.
class DataSourceInfo {
  const DataSourceInfo({required this.simulated, required this.label});

  final bool simulated;
  final String label;
}

/// The only way screens get data. Implementations: Firestore (live) and replay
/// (simulated). Screens never call Firestore directly.
abstract class MonitorRepository {
  DataSourceInfo get info;

  /// Emits the latest snapshot to every new listener, then each change.
  /// Errors (no permission, no network) come through as stream errors.
  Stream<MonitorSnapshot> get snapshots;

  /// The clock the data lives on: wall time for live data, the simulated
  /// clock for a replay. Freshness and "x ago" are measured against this.
  DateTime now();

  void dispose();
}
