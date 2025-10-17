import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/tokens.dart';
import '../../app/widgets/status_marks.dart';
import '../../core/alarm_episodes.dart';

/// "3 min 5 s", "17 s", "1 h 2 min"; a single reading has no duration.
String formatSpan(AlarmEpisode e) {
  if (e.readingCount == 1) return '1 reading';
  final d = e.duration;
  if (d.inHours > 0) return '${d.inHours} h ${d.inMinutes % 60} min';
  if (d.inMinutes > 0) return '${d.inMinutes} min ${d.inSeconds % 60} s';
  return '${d.inSeconds} s';
}

String describeEnd(AlarmEpisode e) => switch (e.end) {
      EpisodeEnd.cleared => 'Cleared at ${DateFormat('HH:mm:ss').format(e.clearedAt!.toLocal())}',
      EpisodeEnd.ongoing => 'Still in alarm',
      EpisodeEnd.unknown => 'Device stopped reporting, so it is not known if this cleared',
    };

class EpisodeRow extends StatelessWidget {
  const EpisodeRow({super.key, required this.episode, this.deviceName});

  final AlarmEpisode episode;

  /// Shown on the all-devices list; omitted on a device's own screen.
  final String? deviceName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final e = episode;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: ColoredBox(
        color: c.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
          // Time and level on the first line, facts below: long level words
          // ("At sensor maximum") no longer squeeze the details at 390 px.
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: Space.md, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(DateFormat('HH:mm:ss').format(e.start.toLocal()), style: TextStyles.number2.copyWith(color: c.ink)),
              LevelMark(e.peakLevel, style: TextStyles.body2),
              if (deviceName != null) Text(deviceName!, style: TextStyles.body2.copyWith(color: c.inkMuted)),
            ]),
            const SizedBox(height: Space.xs),
            Text('Peak ${e.peakPpm} ppm · ${formatSpan(e)}', style: TextStyles.number2.copyWith(color: c.ink)),
            const SizedBox(height: 2),
            Text(describeEnd(e),
                style: TextStyles.body2.copyWith(color: e.end == EpisodeEnd.cleared ? c.inkMuted : c.ink)),
          ]),
        ),
      ),
    );
  }
}
