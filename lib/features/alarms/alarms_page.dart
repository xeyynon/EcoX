import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/tokens.dart';
import '../../app/widgets/source_notices.dart';
import '../../core/alarm_episodes.dart';
import '../../core/co_levels.dart';
import '../../core/data/monitor_repository.dart';
import '../../core/data/providers.dart';
import '../../core/device_status.dart';
import '../../core/freshness.dart';
import 'episode_row.dart';

/// Every alarm episode in the loaded readings, newest first, grouped by day.
/// No pop-up dialogs (the old screen opened one per alarm on every update).
class AlarmsPage extends ConsumerWidget {
  const AlarmsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(snapshotProvider);
    final now = ref.watch(clockProvider).value;
    return MonitorScaffold(
      title: 'Alarm history',
      showMenu: false,
      body: snapshot.when(
        loading: () => const SectionLoading(label: 'Loading readings'),
        error: (e, _) => DataErrorView(error: e),
        data: (snap) => now == null ? const SectionLoading(label: 'Loading readings') : _List(snap: snap, now: now),
      ),
    );
  }
}

/// All episodes across devices, newest first. Exposed for tests.
List<(AlarmEpisode, String)> allEpisodes(MonitorSnapshot snap, DateTime now) {
  final out = <(AlarmEpisode, String)>[];
  for (final d in snap.devices) {
    final readings = snap.readingsFor(d.id).where((r) => !r.time.isAfter(now)).toList();
    final status = DeviceStatus.of(d, readings, now: now);
    for (final e in deriveEpisodes(readings,
        thresholds: CoThresholds.standard,
        maxGap: FreshnessPolicy.offlineAfter(status.interval),
        deviceLive: status.isLive)) {
      out.add((e, d.displayName));
    }
  }
  out.sort((a, b) => b.$1.start.compareTo(a.$1.start));
  return out;
}

class _List extends StatelessWidget {
  const _List({required this.snap, required this.now});

  final MonitorSnapshot snap;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final episodes = allEpisodes(snap, now);
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, 0),
        child: Text(
          episodes.isEmpty
              ? 'No Warning or Danger readings in the loaded data.'
              : '${episodes.length} ${episodes.length == 1 ? 'alarm' : 'alarms'} in the loaded data.',
          style: TextStyles.body1.copyWith(color: c.ink),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, 0),
        child: Text(
          'Worked out from the readings: an alarm starts at the first reading of ${CoThresholds.standard.warningPpm} ppm '
          'or more and ends at the next normal reading. The device does not send alarm records yet.'
          '${snap.readingLimit != null ? ' Only the newest ${snap.readingLimit} readings are checked, so older alarms are not listed.' : ''}',
          style: TextStyles.body2.copyWith(color: c.inkMuted),
        ),
      ),
    ];
    String? day;
    for (final (e, name) in episodes) {
      final d = _dayLabel(e.start, now);
      if (d != day) {
        day = d;
        children.add(Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.sm),
            child: Text(d, style: TextStyles.title2.copyWith(color: c.ink)),
          ),
        ));
      }
      children.add(EpisodeRow(episode: e, deviceName: name));
    }
    children.add(const SizedBox(height: Space.xl));
    return ListView(children: children);
  }

  static String _dayLabel(DateTime t, DateTime now) {
    final a = t.toLocal(), b = now.toLocal();
    if (a.year == b.year && a.month == b.month && a.day == b.day) return 'Today';
    final y = b.subtract(const Duration(days: 1));
    if (a.year == y.year && a.month == y.month && a.day == y.day) return 'Yesterday';
    return DateFormat('EEE d MMM y').format(a);
  }
}
