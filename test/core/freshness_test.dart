import 'package:eco_x/core/freshness.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime.utc(2025, 9, 30, 9, 0, 0);

  group('expectedInterval', () {
    test('median of recent gaps, ignoring outages longer than 10 min', () {
      final times = [
        t0,
        t0.add(const Duration(seconds: 5)),
        t0.add(const Duration(seconds: 10)),
        t0.add(const Duration(minutes: 30)), // outage gap, ignored
        t0.add(const Duration(minutes: 30, seconds: 5)),
      ];
      expect(FreshnessPolicy.expectedInterval(times), const Duration(seconds: 5));
    });

    test('defaults to 5 s with fewer than two readings', () {
      expect(FreshnessPolicy.expectedInterval([t0]), const Duration(seconds: 5));
      expect(FreshnessPolicy.expectedInterval([]), const Duration(seconds: 5));
    });
  });

  group('classify (5 s cadence: stale at 15 s, offline at 5 min)', () {
    const interval = Duration(seconds: 5);
    Freshness at(Duration age) =>
        FreshnessPolicy.classify(lastReading: t0, now: t0.add(age), interval: interval);

    test('boundaries', () {
      expect(at(const Duration(seconds: 14)), Freshness.live);
      expect(at(const Duration(seconds: 15)), Freshness.stale);
      expect(at(const Duration(minutes: 4, seconds: 59)), Freshness.stale);
      expect(at(const Duration(minutes: 5)), Freshness.offline);
    });

    test('no reading at all is its own state, not "offline"', () {
      expect(FreshnessPolicy.classify(lastReading: null, now: t0, interval: interval), Freshness.noData);
    });

    test('slow cadence scales the limits (1 reading/min: stale 3 min, offline 10 min)', () {
      const slow = Duration(minutes: 1);
      expect(FreshnessPolicy.classify(lastReading: t0, now: t0.add(const Duration(minutes: 2)), interval: slow),
          Freshness.live);
      expect(FreshnessPolicy.classify(lastReading: t0, now: t0.add(const Duration(minutes: 3)), interval: slow),
          Freshness.stale);
      expect(FreshnessPolicy.classify(lastReading: t0, now: t0.add(const Duration(minutes: 10)), interval: slow),
          Freshness.offline);
    });
  });

  test('describeAge keeps seconds and switches to a date after 7 days', () {
    expect(describeAge(t0, t0), 'now');
    expect(describeAge(t0, t0.add(const Duration(seconds: 8))), '8 s ago');
    expect(describeAge(t0, t0.add(const Duration(minutes: 4, seconds: 30))), '4 min ago');
    expect(describeAge(t0, t0.add(const Duration(hours: 3))), '3 h ago');
    expect(describeAge(t0, t0.add(const Duration(days: 2))), '2 d ago');
    expect(describeAge(t0, t0.add(const Duration(days: 400))), 'on 30 Sep 2025, 09:00');
  });
}
