import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/tokens.dart';
import '../../core/co_levels.dart';
import '../../core/freshness.dart';
import '../../models/reading.dart';

/// CO over a time window on a real time axis. Gaps longer than the stale limit
/// are drawn as breaks, never joined (honest data). One neutral line; colour
/// only on the alarm-level guide lines (UI-31, UI-142).
class CoChart extends StatelessWidget {
  const CoChart({
    super.key,
    required this.readings,
    required this.now,
    required this.window,
    required this.interval,
    this.thresholds = CoThresholds.standard,
  });

  final List<Reading> readings; // ascending
  final DateTime now;
  final Duration window;
  final Duration interval;
  final CoThresholds thresholds;

  static const maxPoints = 400;

  /// Readings inside the window, split at gaps, each segment downsampled to at
  /// most [maxPoints] in total by keeping the highest value per time bucket (peaks survive).
  static List<List<Reading>> segments(List<Reading> readings, DateTime now, Duration window, Duration interval) {
    final from = now.subtract(window);
    final inWindow = readings.where((r) => !r.time.isBefore(from) && !r.time.isAfter(now)).toList();
    final breakAfter = FreshnessPolicy.staleAfter(interval);
    final out = <List<Reading>>[];
    for (final r in inWindow) {
      if (out.isEmpty || r.time.difference(out.last.last.time) > breakAfter) {
        out.add([r]);
      } else {
        out.last.add(r);
      }
    }
    final total = inWindow.length;
    if (total <= maxPoints) return out;
    final bucketMs = window.inMilliseconds / maxPoints;
    return [
      for (final seg in out)
        () {
          final buckets = <int, Reading>{};
          for (final r in seg) {
            final b = (r.time.difference(from).inMilliseconds / bucketMs).floor();
            final kept = buckets[b];
            if (kept == null || r.ppm > kept.ppm) buckets[b] = r;
          }
          return buckets.values.toList()..sort((a, b) => a.time.compareTo(b.time));
        }(),
    ];
  }

  /// Top of the y axis: room above the peak, never below 60 (so 25/50 show),
  /// 1100 when the sensor maximum is reached (so "sensor max" fits).
  static double niceMaxY(int peak) {
    if (peak < 55) return 60;
    if (peak >= 950) return 1100;
    final raw = peak * 1.15;
    final step = yInterval(raw);
    return (raw / step).ceil() * step;
  }

  static double yInterval(double maxY) => maxY <= 60 ? 10 : maxY <= 300 ? 50 : 200;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final segs = segments(readings, now, window, interval);
    if (segs.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text('No readings in this window', style: TextStyles.body2.copyWith(color: c.inkMuted)),
        ),
      );
    }
    final from = now.subtract(window);
    double xOf(DateTime t) => t.difference(from).inMilliseconds / 60000.0;
    final peak = segs.expand((s) => s).map((r) => r.ppm).reduce(math.max);
    final maxY = niceMaxY(peak);
    final yStep = yInterval(maxY);
    // Guide labels 25 and 50 sit too close to read apart on tall scales: one label for both.
    final guidesApart = maxY <= 350;
    final minutes = window.inMinutes.toDouble();
    final timeFormat = DateFormat(window.inMinutes <= 10 ? 'HH:mm:ss' : 'HH:mm');

    HorizontalLine guide(num y, Color color, String? text, {bool below = false}) => HorizontalLine(
          y: y.toDouble(),
          color: color,
          strokeWidth: 1.5,
          dashArray: [6, 4],
          label: HorizontalLineLabel(
            show: text != null,
            alignment: below ? Alignment.bottomRight : Alignment.topRight,
            padding: EdgeInsets.only(right: 4, bottom: below ? 0 : 2, top: below ? 2 : 0),
            style: TextStyles.number3.copyWith(color: c.inkMuted),
            labelResolver: (_) => text ?? '',
          ),
        );

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: minutes,
          minY: 0,
          maxY: maxY,
          clipData: const FlClipData.all(),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(color: c.line, strokeWidth: 1),
          ),
          extraLinesData: ExtraLinesData(horizontalLines: [
            if (maxY > thresholds.warningPpm)
              guide(thresholds.warningPpm, c.warningMark, guidesApart ? '${thresholds.warningPpm}' : null),
            if (maxY > thresholds.dangerPpm)
              guide(thresholds.dangerPpm, c.dangerMark,
                  guidesApart ? '${thresholds.dangerPpm}' : '${thresholds.warningPpm} · ${thresholds.dangerPpm}'),
            if (maxY >= thresholds.sensorMaxPpm)
              guide(thresholds.sensorMaxPpm, c.lineStrong, 'sensor max', below: true),
          ]),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: yStep,
                getTitlesWidget: (v, meta) => v % yStep != 0
                    ? const SizedBox.shrink() // e.g. the 1100 top edge: not a step, no label
                    : Text(v.toInt().toString(), style: TextStyles.number3.copyWith(color: c.inkMuted)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: minutes / 3,
                getTitlesWidget: (v, meta) {
                  final t = from.add(Duration(milliseconds: (v * 60000).round())).toLocal();
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                    child: Text(timeFormat.format(t), style: TextStyles.number3.copyWith(color: c.inkMuted)),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            getTouchedSpotIndicator: (bar, indexes) => [
              for (final _ in indexes)
                TouchedSpotIndicatorData(
                  FlLine(color: c.lineStrong, strokeWidth: 1),
                  FlDotData(
                    getDotPainter: (_, _, _, _) =>
                        FlDotCirclePainter(radius: 3, color: c.ink, strokeWidth: 0, strokeColor: c.ink),
                  ),
                ),
            ],
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => c.sunken,
              tooltipRoundedRadius: Radii.sm,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${DateFormat('HH:mm:ss').format(from.add(Duration(milliseconds: (s.x * 60000).round())).toLocal())}'
                    '\n${s.y.toInt()} ppm',
                    TextStyles.number3.copyWith(color: c.ink),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            for (final seg in segs)
              LineChartBarData(
                spots: [for (final r in seg) FlSpot(xOf(r.time), r.ppm.toDouble())],
                color: c.ink,
                barWidth: 2,
                isCurved: false,
                dotData: FlDotData(show: seg.length == 1),
              ),
          ],
        ),
        duration: Duration.zero, // live data: no tweening between snapshots
      ),
    );
  }
}
