import 'package:intl/intl.dart';

/// Whether a device's latest reading can be trusted as "now".
/// A stale or offline value is never shown as live (MD/research/lane3).
enum Freshness { live, stale, offline, noData }

extension FreshnessText on Freshness {
  String get label => switch (this) {
        Freshness.live => 'Live',
        Freshness.stale => 'Not reporting',
        Freshness.offline => 'Offline',
        Freshness.noData => 'No readings yet',
      };
}

class FreshnessPolicy {
  const FreshnessPolicy._();

  static const Duration defaultInterval = Duration(seconds: 5);
  static const Duration _minStale = Duration(seconds: 15);
  static const Duration _minOffline = Duration(minutes: 5);

  /// Typical gap between readings: median of the last (up to) 20 gaps,
  /// ignoring gaps longer than 10 minutes (those are outages, not cadence).
  static Duration expectedInterval(List<DateTime> ascendingTimes) {
    final gaps = <int>[];
    for (var i = ascendingTimes.length - 1; i > 0 && gaps.length < 20; i--) {
      final ms = ascendingTimes[i].difference(ascendingTimes[i - 1]).inMilliseconds;
      if (ms > 0 && ms <= const Duration(minutes: 10).inMilliseconds) gaps.add(ms);
    }
    if (gaps.isEmpty) return defaultInterval;
    gaps.sort();
    return Duration(milliseconds: gaps[gaps.length ~/ 2]);
  }

  /// Stale after 3 missed readings (at least 15 s).
  static Duration staleAfter(Duration interval) => _max(interval * 3, _minStale);

  /// Offline after 10 missed readings (at least 5 min).
  static Duration offlineAfter(Duration interval) => _max(interval * 10, _minOffline);

  static Freshness classify({
    required DateTime? lastReading,
    required DateTime now,
    required Duration interval,
  }) {
    if (lastReading == null) return Freshness.noData;
    final age = now.difference(lastReading);
    if (age >= offlineAfter(interval)) return Freshness.offline;
    if (age >= staleAfter(interval)) return Freshness.stale;
    return Freshness.live;
  }

  static Duration _max(Duration a, Duration b) => a > b ? a : b;
}

/// "8 s ago", "4 min ago", "3 h ago", "2 d ago"; older than 7 days gives an
/// absolute date. Seconds are kept (not "just now") because a 5-second sensor
/// stream makes them meaningful (deviation from playbook UI-151, DEC-007).
String describeAge(DateTime time, DateTime now) {
  final age = now.difference(time);
  if (age.isNegative || age.inSeconds < 1) return 'now';
  if (age.inSeconds < 60) return '${age.inSeconds} s ago';
  if (age.inMinutes < 60) return '${age.inMinutes} min ago';
  if (age.inHours < 24) return '${age.inHours} h ago';
  if (age.inDays < 7) return '${age.inDays} d ago';
  return 'on ${DateFormat('d MMM y, HH:mm').format(time)}';
}
