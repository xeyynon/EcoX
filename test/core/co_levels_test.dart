import 'package:eco_x/core/co_levels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const t = CoThresholds.standard;

  test('DEC-005 boundaries: Warning 25, Danger 50, sensor maximum 1000', () {
    final cases = <num, CoLevel>{
      0: CoLevel.normal,
      24: CoLevel.normal,
      24.9: CoLevel.normal,
      25: CoLevel.warning,
      49: CoLevel.warning,
      50: CoLevel.danger,
      999: CoLevel.danger,
      1000: CoLevel.overRange,
      1200: CoLevel.overRange,
    };
    cases.forEach((ppm, level) => expect(t.classify(ppm), level, reason: '$ppm ppm'));
  });

  test('old demo thresholds would have called 300 ppm safe - the new ones call it Danger', () {
    // eco_x coloured < 300 green; the Pi's FasterMiningSafety.py called < 100 "Normal".
    expect(t.classify(299), CoLevel.danger);
    expect(t.classify(99), CoLevel.danger);
  });

  test('every alarm level has advice and a label; normal has no advice', () {
    for (final level in CoLevel.values) {
      expect(level.label, isNotEmpty);
      expect(level.advice == null, level == CoLevel.normal);
    }
    expect(CoLevel.warning.isAlarm, isTrue);
    expect(CoLevel.warning.isDanger, isFalse);
    expect(CoLevel.overRange.isDanger, isTrue);
  });
}
