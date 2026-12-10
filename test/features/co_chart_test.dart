import 'package:eco_x/features/device_detail/co_chart.dart';
import 'package:eco_x/features/device_detail/co_scale.dart';
import 'package:eco_x/core/co_levels.dart';
import 'package:eco_x/models/reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('y axis: 60 minimum, 1100 when the sensor maximum is reached, round steps otherwise', () {
    expect(CoChart.niceMaxY(0), 60);
    expect(CoChart.niceMaxY(30), 60);
    expect(CoChart.niceMaxY(80), 100); // 92 -> next 50
    expect(CoChart.niceMaxY(316), 400); // 363 -> next 200
    expect(CoChart.niceMaxY(1000), 1100);
    for (final peak in [0, 30, 80, 316, 700]) {
      final top = CoChart.niceMaxY(peak);
      expect(top % CoChart.yInterval(top), 0, reason: 'top $top must be a labelled step');
      expect(top, greaterThan(peak));
    }
  });

  test('gaps longer than the stale limit break the line instead of joining it', () {
    final t0 = DateTime.utc(2025, 9, 30, 9);
    final r = [
      Reading(deviceId: 'd', time: t0, ppm: 1),
      Reading(deviceId: 'd', time: t0.add(const Duration(seconds: 5)), ppm: 2),
      Reading(deviceId: 'd', time: t0.add(const Duration(minutes: 3)), ppm: 3), // 175 s gap
      Reading(deviceId: 'd', time: t0.add(const Duration(minutes: 3, seconds: 5)), ppm: 4),
    ];
    final segs = CoChart.segments(r, t0.add(const Duration(minutes: 5)), const Duration(minutes: 10),
        const Duration(seconds: 5));
    expect(segs.length, 2);
    expect(segs.first.length, 2);
  });

  test('downsampling keeps the peak', () {
    final t0 = DateTime.utc(2025, 9, 30, 9);
    final r = [
      for (var i = 0; i < 2000; i++)
        Reading(deviceId: 'd', time: t0.add(Duration(seconds: i)), ppm: i == 1234 ? 1000 : 3),
    ];
    final segs = CoChart.segments(
        r, t0.add(const Duration(seconds: 2000)), const Duration(seconds: 2000), const Duration(seconds: 1));
    final points = segs.expand((s) => s).toList();
    expect(points.length, lessThanOrEqualTo(CoChart.maxPoints));
    expect(points.map((p) => p.ppm), contains(1000));
  });

  test('scale positions: zone boundaries at fixed shares, clamped at the ends', () {
    const t = CoThresholds.standard;
    expect(CoScale.position(0, t), 0);
    expect(CoScale.position(25, t), closeTo(0.30, 1e-9));
    expect(CoScale.position(50, t), closeTo(0.55, 1e-9));
    expect(CoScale.position(1000, t), 1);
    expect(CoScale.position(5000, t), 1);
    expect(CoScale.position(-3, t), 0);
  });
}
