import '../models/reading.dart';
import 'co_levels.dart';

/// How an alarm episode ended.
enum EpisodeEnd {
  /// A normal reading followed.
  cleared,

  /// Still in alarm and the device is still reporting.
  ongoing,

  /// The device stopped reporting while in alarm - we do not know if it cleared.
  unknown,
}

/// A run of consecutive Warning-or-worse readings from one device.
///
/// Derived from readings in the app because the device does not yet write
/// alarm records (MD/research/lane1_data_contract.md).
class AlarmEpisode {
  const AlarmEpisode({
    required this.deviceId,
    required this.start,
    required this.lastAlarmReading,
    required this.peakPpm,
    required this.peakLevel,
    required this.readingCount,
    required this.end,
    this.clearedAt,
  });

  final String deviceId;
  final DateTime start;
  final DateTime lastAlarmReading;
  final int peakPpm;
  final CoLevel peakLevel;
  final int readingCount;
  final EpisodeEnd end;

  /// Time of the first normal reading after the alarm (only when [end] is cleared).
  final DateTime? clearedAt;

  Duration get duration => lastAlarmReading.difference(start);
}

/// Splits one device's readings (ascending by time) into alarm episodes.
/// A gap longer than [maxGap] ends an episode with [EpisodeEnd.unknown].
/// [deviceLive] says whether the device is still reporting now.
List<AlarmEpisode> deriveEpisodes(
  List<Reading> ascending, {
  required CoThresholds thresholds,
  required Duration maxGap,
  required bool deviceLive,
}) {
  final episodes = <AlarmEpisode>[];
  Reading? first;
  Reading? last;
  var peak = 0;
  var count = 0;

  void close(EpisodeEnd end, {DateTime? clearedAt}) {
    episodes.add(AlarmEpisode(
      deviceId: first!.deviceId,
      start: first!.time,
      lastAlarmReading: last!.time,
      peakPpm: peak,
      peakLevel: thresholds.classify(peak),
      readingCount: count,
      end: end,
      clearedAt: clearedAt,
    ));
    first = null;
    last = null;
    peak = 0;
    count = 0;
  }

  Reading? previous;
  for (final r in ascending) {
    final gapTooLong = previous != null && r.time.difference(previous.time) > maxGap;
    if (first != null && gapTooLong) close(EpisodeEnd.unknown);
    if (thresholds.classify(r.ppm).isAlarm) {
      first ??= r;
      last = r;
      if (r.ppm > peak) peak = r.ppm;
      count++;
    } else if (first != null) {
      close(EpisodeEnd.cleared, clearedAt: r.time);
    }
    previous = r;
  }
  if (first != null) close(deviceLive ? EpisodeEnd.ongoing : EpisodeEnd.unknown);
  return episodes;
}
