import 'package:flutter/material.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/tokens.dart';
import '../../core/co_levels.dart';

/// Signature detail (DEC-007): a scale like the one printed on a detector
/// housing, with ticks at the alarm levels and a pointer at the reading.
/// The scale is NOT linear - each zone gets a fixed share of the width and the
/// tick labels say where each zone starts.
class CoScale extends StatelessWidget {
  const CoScale({super.key, required this.ppm, required this.current, this.thresholds = CoThresholds.standard});

  /// Reading to point at; null draws the scale without a pointer.
  final int? ppm;

  /// False draws a hollow pointer: the value is the last one, not a live one.
  final bool current;
  final CoThresholds thresholds;

  static const _normalShare = 0.30, _warningShare = 0.25;

  /// 0..1 position of [ppm] on the scale.
  static double position(num ppm, CoThresholds t) {
    if (ppm <= 0) return 0;
    if (ppm < t.warningPpm) return _normalShare * ppm / t.warningPpm;
    if (ppm < t.dangerPpm) {
      return _normalShare + _warningShare * (ppm - t.warningPpm) / (t.dangerPpm - t.warningPpm);
    }
    if (ppm < t.sensorMaxPpm) {
      return _normalShare + _warningShare + (1 - _normalShare - _warningShare) *
          (ppm - t.dangerPpm) / (t.sensorMaxPpm - t.dangerPpm);
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final level = ppm == null ? null : thresholds.classify(ppm!);
    final zone = switch (level) {
      null => 'no reading',
      CoLevel.normal => 'below ${thresholds.warningPpm} ppm',
      CoLevel.warning => 'the Warning zone, ${thresholds.warningPpm} to ${thresholds.dangerPpm} ppm',
      CoLevel.danger => 'the Danger zone, ${thresholds.dangerPpm} to ${thresholds.sensorMaxPpm} ppm',
      CoLevel.overRange => 'at the sensor maximum of ${thresholds.sensorMaxPpm} ppm',
    };
    return Semantics(
      label: 'Scale. Warning from ${thresholds.warningPpm}, Danger from ${thresholds.dangerPpm}, '
          'sensor maximum ${thresholds.sensorMaxPpm} ppm. Reading is $zone.',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: CustomPaint(
            painter: _ScalePainter(
              colors: context.colors,
              thresholds: thresholds,
              pointer: ppm == null ? null : position(ppm!, thresholds),
              hollow: !current,
              labelStyle: TextStyles.number3,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  _ScalePainter({
    required this.colors,
    required this.thresholds,
    required this.pointer,
    required this.hollow,
    required this.labelStyle,
  });

  final EcoxColors colors;
  final CoThresholds thresholds;
  final double? pointer;
  final bool hollow;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    const trackY = 18.0;
    final w = size.width;
    double x(num ppm) => CoScale.position(ppm, thresholds) * w;

    void zone(num from, num to, Color color, double stroke) {
      canvas.drawLine(Offset(x(from), trackY), Offset(x(to), trackY),
          Paint()
            ..color = color
            ..strokeWidth = stroke);
    }

    zone(0, thresholds.warningPpm, colors.lineStrong, 2);
    zone(thresholds.warningPpm, thresholds.dangerPpm, colors.warningMark, 4);
    zone(thresholds.dangerPpm, thresholds.sensorMaxPpm, colors.dangerMark, 4);

    final tickPaint = Paint()
      ..color = colors.lineStrong
      ..strokeWidth = 1.5;
    final ticks = <(num, String)>[
      (0, '0'),
      (thresholds.warningPpm, '${thresholds.warningPpm}'),
      (thresholds.dangerPpm, '${thresholds.dangerPpm}'),
      (thresholds.sensorMaxPpm, '${thresholds.sensorMaxPpm} max'),
    ];
    for (final (value, text) in ticks) {
      final tx = x(value).clamp(0.75, w - 0.75);
      canvas.drawLine(Offset(tx, trackY - 6), Offset(tx, trackY + 6), tickPaint);
      final tp = TextPainter(
        text: TextSpan(text: text, style: labelStyle.copyWith(color: colors.inkMuted)),
        textDirection: TextDirection.ltr,
      )..layout();
      final left = (tx - tp.width / 2).clamp(0.0, w - tp.width);
      tp.paint(canvas, Offset(left, trackY + 10));
    }

    if (pointer != null) {
      final px = (pointer! * w).clamp(5.0, w - 5.0);
      final path = Path()
        ..moveTo(px - 6, trackY - 14)
        ..lineTo(px + 6, trackY - 14)
        ..lineTo(px, trackY - 4)
        ..close();
      canvas.drawPath(
          path,
          Paint()
            ..color = colors.ink
            ..style = hollow ? PaintingStyle.stroke : PaintingStyle.fill
            ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.pointer != pointer || old.hollow != hollow || old.colors != colors;
}
