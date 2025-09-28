import '../models/reading.dart';
import 'co_levels.dart';
import 'freshness.dart';

/// Where a device is listed on the home screen (playbook UI-172: trouble first).
enum DeviceGroup { needsAttention, notReporting, reporting }

/// A device's state right now, computed from its readings and the data clock.
class DeviceStatus {
  const DeviceStatus({
    required this.device,
    required this.latest,
    required this.level,
    required this.freshness,
    required this.interval,
  });

  final Device device;
  final Reading? latest;

  /// Level of the latest reading; null when there is none.
  final CoLevel? level;
  final Freshness freshness;
  final Duration interval;

  bool get isLive => freshness == Freshness.live;

  /// An alarm is never downgraded because the device went quiet: a device whose
  /// last reading was Danger stays under "Needs attention" (MD/research/lane3).
  DeviceGroup get group {
    if (level?.isAlarm ?? false) return DeviceGroup.needsAttention;
    if (!isLive) return DeviceGroup.notReporting;
    return DeviceGroup.reporting;
  }

  static DeviceStatus of(
    Device device,
    List<Reading> ascending, {
    required DateTime now,
    CoThresholds thresholds = CoThresholds.standard,
  }) {
    // Only readings up to "now" count (a replay never shows the future).
    final visible = ascending.where((r) => !r.time.isAfter(now)).toList();
    final latest = visible.isEmpty ? null : visible.last;
    final interval = FreshnessPolicy.expectedInterval([for (final r in visible) r.time]);
    return DeviceStatus(
      device: device,
      latest: latest,
      level: latest == null ? null : thresholds.classify(latest.ppm),
      freshness: FreshnessPolicy.classify(lastReading: latest?.time, now: now, interval: interval),
      interval: interval,
    );
  }

  /// Sort: worst level first, then name.
  static int compare(DeviceStatus a, DeviceStatus b) {
    final byLevel = (b.level?.index ?? -1).compareTo(a.level?.index ?? -1);
    if (byLevel != 0) return byLevel;
    return a.device.displayName.toLowerCase().compareTo(b.device.displayName.toLowerCase());
  }
}
