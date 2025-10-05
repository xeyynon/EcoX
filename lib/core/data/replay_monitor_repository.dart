import 'dart:async';
import 'dart:convert';

import '../../models/reading.dart';
import 'monitor_repository.dart';

/// The bundled recording (assets/sim/recording_2025-09-30.json).
class Recording {
  const Recording({required this.devices, required this.readings});

  final List<Device> devices;

  /// Ascending by time, recorded (unshifted) times in UTC.
  final List<Reading> readings;

  static const assetPath = 'assets/sim/recording_2025-09-30.json';

  factory Recording.parse(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final devices = [
      for (final d in json['devices'] as List)
        Device(
          id: d['id'] as String,
          name: d['name'] as String?,
          locationName: d['locationName'] as String?,
        ),
    ];
    final readings = [
      for (final r in json['readings'] as List)
        Reading(
          deviceId: r[0] as String,
          time: DateTime.parse(r[1] as String).toUtc(),
          ppm: (r[2] as num).toInt(),
        ),
    ]..sort((a, b) => a.time.compareTo(b.time));
    return Recording(devices: devices, readings: readings);
  }

  DateTime get firstTime => readings.first.time;
  DateTime get lastTime => readings.last.time;
}

/// Replays the recording as if it were happening now.
///
/// The simulated clock starts at [startAt] (a time inside the recording) and
/// runs [speed] times faster than the wall clock. Reading times are shifted so
/// the simulated "now" lines up with today, which keeps freshness and
/// "x ago" honest relative to the replay. Gaps in the recording stay gaps.
class ReplayMonitorRepository implements MonitorRepository {
  ReplayMonitorRepository({
    required this.recording,
    DateTime? startAt,
    this.speed = 1,
    DateTime Function()? wallClock,
    Duration tickEvery = const Duration(milliseconds: 250),
    bool autoTick = true,
  })  : _wallClock = wallClock ?? DateTime.now,
        startAt = startAt ?? recording.firstTime {
    _wallStart = _wallClock();
    _shift = _wallStart.difference(this.startAt);
    _shifted = [
      for (final r in recording.readings)
        Reading(deviceId: r.deviceId, time: r.time.add(_shift), ppm: r.ppm),
    ];
    _controller = StreamController<MonitorSnapshot>.broadcast(onListen: () {
      if (_latest != null) scheduleMicrotask(() => _controller.add(_latest!));
    });
    tick();
    if (autoTick) _timer = Timer.periodic(tickEvery, (_) => tick());
  }

  final Recording recording;
  final DateTime startAt;
  final double speed;
  final DateTime Function() _wallClock;

  late final DateTime _wallStart;
  late final Duration _shift;
  late final List<Reading> _shifted;
  late final StreamController<MonitorSnapshot> _controller;
  Timer? _timer;
  MonitorSnapshot? _latest;
  int _visible = -1;

  @override
  DataSourceInfo get info => DataSourceInfo(
        simulated: true,
        label: 'Replay of the 29-30 Sep 2025 recording at ${_speedLabel(speed)}',
      );

  @override
  Stream<MonitorSnapshot> get snapshots => _controller.stream;

  @override
  DateTime now() => _wallStart.add(_wallClock().difference(_wallStart) * speed);

  /// The simulated time expressed on the recording's own clock (UTC).
  DateTime get recordingNow => now().subtract(_shift);

  /// True once the simulated clock has passed the last recorded reading.
  bool get finished => now().isAfter(_shifted.last.time);

  MonitorSnapshot? get latest => _latest;

  /// Advances the replay; called by the timer, or by tests directly.
  void tick() {
    final n = _countUpTo(now());
    if (n == _visible) return;
    _visible = n;
    final byDevice = <String, List<Reading>>{};
    for (var i = 0; i < n; i++) {
      byDevice.putIfAbsent(_shifted[i].deviceId, () => []).add(_shifted[i]);
    }
    _latest = MonitorSnapshot(devices: recording.devices, readingsByDevice: byDevice);
    if (!_controller.isClosed) _controller.add(_latest!);
  }

  int _countUpTo(DateTime t) {
    var lo = 0, hi = _shifted.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_shifted[mid].time.isAfter(t)) {
        hi = mid;
      } else {
        lo = mid + 1;
      }
    }
    return lo;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.close();
  }

  static String _speedLabel(double s) =>
      s == s.roundToDouble() ? '${s.toInt()}x speed' : '${s}x speed';
}
