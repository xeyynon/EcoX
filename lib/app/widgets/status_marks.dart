import 'package:flutter/material.dart';

import '../../core/co_levels.dart';
import '../../core/device_status.dart';
import '../../core/freshness.dart';
import '../theme/theme.dart';
import '../theme/tokens.dart';

/// Level word, with a shape only for abnormal levels (playbook UI-22, UI-153, UI-155):
/// Normal = muted word, no icon · Warning = triangle · Danger = octagon ·
/// At sensor maximum = octagon with "!". Colour only on the icon and word.
class LevelMark extends StatelessWidget {
  const LevelMark(this.level, {super.key, this.style = TextStyles.label1});

  final CoLevel level;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (IconData? icon, Color mark, Color ink) = switch (level) {
      CoLevel.normal => (null, c.inkMuted, c.inkMuted),
      CoLevel.warning => (Icons.warning_amber_rounded, c.warningMark, c.warningInk),
      CoLevel.danger => (Icons.dangerous_outlined, c.dangerMark, c.dangerInk),
      CoLevel.overRange => (Icons.report_outlined, c.dangerMark, c.dangerInk),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[
        ExcludeSemantics(child: Icon(icon, size: (style.fontSize ?? 14) + 4, color: mark)),
        const SizedBox(width: Space.xs),
      ],
      Flexible(
        child: Text(level.label,
            style: style.copyWith(color: ink, fontWeight: level.isAlarm ? FontWeight.w600 : FontWeight.w400)),
      ),
    ]);
  }
}

/// "updated 8 s ago" when live; otherwise a shape + words that say the value
/// is not current. A stale value is never presented as live (R6).
class FreshnessLine extends StatelessWidget {
  const FreshnessLine({super.key, required this.status, required this.now, this.style = TextStyles.body2});

  final DeviceStatus status;
  final DateTime now;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final last = status.latest;
    final age = last == null ? null : describeAge(last.time, now);
    final (IconData? icon, Color color, String text) = switch (status.freshness) {
      Freshness.live => (null, c.inkMuted, 'Updated $age'),
      Freshness.stale => (Icons.schedule, c.warningInk, 'Not reporting · last reading $age'),
      Freshness.offline => (Icons.link_off, c.ink, 'Offline · last reading $age'),
      Freshness.noData => (Icons.pending_outlined, c.inkMuted, 'No readings yet'),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (icon != null) ...[
        ExcludeSemantics(child: Icon(icon, size: (style.fontSize ?? 14) + 2, color: color)),
        const SizedBox(width: Space.xs),
      ],
      Flexible(child: Text(text, style: style.copyWith(color: color))),
    ]);
  }
}

/// Fixed wording shown wherever readings are shown (P0-7, pain R5).
class SensorCaveat extends StatelessWidget {
  const SensorCaveat({super.key});

  static const text = 'Indicative readings from a ZE03-CO module, which its maker says is not for '
      'safety-critical use. This is not a certified gas detector. The device\'s own alarm comes first; '
      'this app can be late or miss an alert.';

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyles.caption1.copyWith(color: context.colors.inkMuted));
}
