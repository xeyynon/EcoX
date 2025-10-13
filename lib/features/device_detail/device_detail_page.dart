import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/tokens.dart';
import '../../app/widgets/source_notices.dart';
import '../../app/widgets/status_marks.dart';
import '../../core/alarm_episodes.dart';
import '../../core/co_levels.dart';
import '../../core/data/providers.dart';
import '../../core/device_status.dart';
import '../../core/freshness.dart';
import '../../core/window_stats.dart';
import '../../models/reading.dart';
import '../alarms/episode_row.dart';
import 'co_chart.dart';
import 'co_scale.dart';

enum ChartWindow {
  tenMinutes('10 min', Duration(minutes: 10)),
  oneHour('1 h', Duration(hours: 1)),
  sixHours('6 h', Duration(hours: 6));

  const ChartWindow(this.label, this.duration);
  final String label;
  final Duration duration;
}

class DeviceDetailPage extends ConsumerStatefulWidget {
  const DeviceDetailPage({super.key, required this.deviceId});

  final String deviceId;

  @override
  ConsumerState<DeviceDetailPage> createState() => _DeviceDetailPageState();
}

class _DeviceDetailPageState extends ConsumerState<DeviceDetailPage> {
  ChartWindow _window = ChartWindow.tenMinutes;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(snapshotProvider);
    final now = ref.watch(clockProvider).value;
    final device = snapshot.value?.devices.where((d) => d.id == widget.deviceId).firstOrNull;
    return MonitorScaffold(
      title: 'Device',
      body: snapshot.when(
        loading: () => const SectionLoading(label: 'Loading readings'),
        error: (e, _) => DataErrorView(error: e),
        data: (snap) {
          if (now == null) return const SectionLoading(label: 'Loading readings');
          if (device == null) return _NotFound(id: widget.deviceId);
          final readings = snap.readingsFor(device.id).where((r) => !r.time.isAfter(now)).toList();
          final status = DeviceStatus.of(device, readings, now: now);
          return _Body(
            status: status,
            readings: readings,
            now: now,
            window: _window,
            onWindow: (w) => setState(() => _window = w),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.status,
    required this.readings,
    required this.now,
    required this.window,
    required this.onWindow,
  });

  final DeviceStatus status;
  final List<Reading> readings;
  final DateTime now;
  final ChartWindow window;
  final ValueChanged<ChartWindow> onWindow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final latest = status.latest;
    final current = latest != null && status.isLive;
    final stats = WindowStats.of(readings,
        now: now, window: window.duration, interval: status.interval);
    final episodes = deriveEpisodes(readings,
            thresholds: CoThresholds.standard,
            maxGap: FreshnessPolicy.offlineAfter(status.interval),
            deviceLive: status.isLive)
        .reversed
        .toList();

    return ListView(padding: const EdgeInsets.symmetric(vertical: Space.lg), children: [
      // Full name here (wraps); the app bar would cut it off (UI-139).
      _pad(Semantics(
        header: true,
        child: Text(status.device.displayName, style: TextStyles.title1.copyWith(color: c.ink)),
      )),
      const SizedBox(height: Space.xs),
      _pad(Text(
        [status.device.locationName ?? 'Location not recorded', status.device.id].join(' · '),
        style: TextStyles.body2.copyWith(color: c.inkMuted),
      )),
      const SizedBox(height: Space.lg),
      // The one big moment: the reading.
      _pad(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (latest != null && !current)
          Text('Last reading', style: TextStyles.label1.copyWith(color: c.inkMuted)),
        Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: Space.md, runSpacing: Space.sm, children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: latest == null ? '—' : '${latest.ppm}',
                  style: TextStyles.readout.copyWith(color: current ? c.ink : c.inkMuted)),
              if (latest != null) TextSpan(text: ' ppm', style: TextStyles.readoutUnit.copyWith(color: c.inkMuted)),
            ]),
            semanticsLabel: latest == null ? 'No reading' : '${latest.ppm} parts per million',
          ),
          if (status.level != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: LevelMark(status.level!, style: TextStyles.title2),
            ),
        ]),
        const SizedBox(height: Space.sm),
        FreshnessLine(status: status, now: now),
      ])),
      const SizedBox(height: Space.lg),
      _pad(CoScale(ppm: latest?.ppm, current: current)),
      if (status.level?.advice != null) ...[
        const SizedBox(height: Space.md),
        _pad(Semantics(
          liveRegion: true,
          child: Text(status.level!.advice!, style: TextStyles.body1.copyWith(color: c.ink)),
        )),
      ],
      const SizedBox(height: Space.xxl),
      _pad(Semantics(
        header: true,
        child: Text('Readings', style: TextStyles.title2.copyWith(color: c.ink)),
      )),
      const SizedBox(height: Space.sm),
      _pad(SegmentedButton<ChartWindow>(
        showSelectedIcon: false,
        segments: [for (final w in ChartWindow.values) ButtonSegment(value: w, label: Text('Last ${w.label}'))],
        selected: {window},
        onSelectionChanged: (s) => onWindow(s.first),
      )),
      const SizedBox(height: Space.md),
      Padding(
        padding: const EdgeInsets.only(right: Space.lg, left: Space.sm),
        child: CoChart(readings: readings, now: now, window: window.duration, interval: status.interval),
      ),
      if (stats.count > 0) ...[
        const SizedBox(height: Space.sm),
        _pad(Text(_statsLine(stats, window), style: TextStyles.number3.copyWith(color: c.inkMuted))),
      ],
      const SizedBox(height: Space.xxl),
      _pad(Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Space.md,
        children: [
          Semantics(
            header: true,
            child: Text('Alarms  ${episodes.length}', style: TextStyles.title2.copyWith(color: c.ink)),
          ),
          TextButton(onPressed: () => context.push('/alarms'), child: const Text('All devices')),
        ],
      )),
      const SizedBox(height: Space.sm),
      if (episodes.isEmpty)
        _pad(Text('No Warning or Danger readings from this device in the loaded data.',
            style: TextStyles.body2.copyWith(color: c.inkMuted)))
      else ...[
        for (final e in episodes.take(5)) EpisodeRow(episode: e),
        if (episodes.length > 5)
          _pad(Text('Showing the newest 5 of ${episodes.length}. All are under Alarm history.',
              style: TextStyles.caption1.copyWith(color: c.inkMuted))),
      ],
      const SizedBox(height: Space.xl),
      _pad(const SensorCaveat()),
    ]);
  }

  static String _statsLine(WindowStats s, ChartWindow w) {
    final cover = (s.coverage * 100).floor();
    return 'Last ${w.label}: min ${s.minPpm} · avg ${s.avgPpm!.round()} · max ${s.maxPpm} ppm · '
        '${s.count} readings, $cover% of the window covered';
  }

  static Widget _pad(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: Space.lg), child: child);
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('No device called $id', style: TextStyles.title2.copyWith(color: c.ink)),
        const SizedBox(height: Space.sm),
        Text('It is not in the current data source. Switching between live and simulated data changes the device list.',
            style: TextStyles.body1.copyWith(color: c.inkMuted)),
        const SizedBox(height: Space.lg),
        FilledButton(onPressed: () => context.go('/'), child: const Text('Show all devices')),
      ]),
    );
  }
}
