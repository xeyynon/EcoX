import '../models/reading.dart';

/// Summary of the readings inside a time window, with how much of the window
/// the readings actually cover (gaps are shown, never counted as zero).
class WindowStats {
  const WindowStats({
    required this.count,
    required this.minPpm,
    required this.avgPpm,
    required this.maxPpm,
    required this.coverage,
  });

  final int count;
  final int? minPpm;
  final double? avgPpm;
  final int? maxPpm;

  /// 0..1: readings x expected interval / window length.
  final double coverage;

  static WindowStats of(
    List<Reading> readings, {
    required DateTime now,
    required Duration window,
    required Duration interval,
  }) {
    final from = now.subtract(window);
    final inWindow = readings.where((r) => !r.time.isBefore(from) && !r.time.isAfter(now)).toList();
    if (inWindow.isEmpty) {
      return const WindowStats(count: 0, minPpm: null, avgPpm: null, maxPpm: null, coverage: 0);
    }
    var min = inWindow.first.ppm, max = inWindow.first.ppm, sum = 0;
    for (final r in inWindow) {
      if (r.ppm < min) min = r.ppm;
      if (r.ppm > max) max = r.ppm;
      sum += r.ppm;
    }
    final covered = interval.inMilliseconds * inWindow.length / window.inMilliseconds;
    return WindowStats(
      count: inWindow.length,
      minPpm: min,
      avgPpm: sum / inWindow.length,
      maxPpm: max,
      coverage: covered > 1 ? 1 : covered,
    );
  }
}
