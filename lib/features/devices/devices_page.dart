import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/tokens.dart';
import '../../app/widgets/source_notices.dart';
import '../../app/widgets/status_marks.dart';
import '../../core/data/monitor_repository.dart';
import '../../core/data/providers.dart';
import '../../core/device_status.dart';

/// Home: every device, trouble first (playbook UI-172).
class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(snapshotProvider);
    final now = ref.watch(clockProvider).value;
    return MonitorScaffold(
      title: 'EcoX devices',
      body: snapshot.when(
        loading: () => const SectionLoading(label: 'Loading readings'),
        error: (e, _) => DataErrorView(error: e),
        data: (snap) => now == null
            ? const SectionLoading(label: 'Loading readings')
            : _DeviceList(snapshot: snap, now: now),
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList({required this.snapshot, required this.now});

  final MonitorSnapshot snapshot;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final statuses = [
      for (final d in snapshot.devices) DeviceStatus.of(d, snapshot.readingsFor(d.id), now: now),
    ]..sort(DeviceStatus.compare);

    if (statuses.isEmpty) {
      return ListView(padding: const EdgeInsets.all(Space.xl), children: [
        Text('No devices yet', style: TextStyles.title2.copyWith(color: c.ink)),
        const SizedBox(height: Space.sm),
        Text('Devices appear here once one sends a reading to the database.',
            style: TextStyles.body1.copyWith(color: c.inkMuted)),
      ]);
    }

    final groups = {
      for (final g in DeviceGroup.values) g: statuses.where((s) => s.group == g).toList(),
    };
    final children = <Widget>[];
    void section(DeviceGroup g, String title) {
      final list = groups[g]!;
      if (list.isEmpty) return;
      children.add(_GroupHeader(title: title, count: list.length));
      for (final s in list) {
        children.add(_DeviceRow(status: s, now: now));
      }
    }

    section(DeviceGroup.needsAttention, 'Needs attention');
    section(DeviceGroup.notReporting, 'Not reporting');
    section(DeviceGroup.reporting, 'Reporting normally');

    final limit = snapshot.readingLimit;
    children.add(Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (limit != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: Text('Based on the newest $limit readings in the database.',
                style: TextStyles.caption1.copyWith(color: c.inkMuted)),
          ),
        if (snapshot.skippedReadings > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.sm),
            child: Text(
                '${snapshot.skippedReadings} stored ${snapshot.skippedReadings == 1 ? 'reading was' : 'readings were'} '
                'left out because a field was missing or unreadable.',
                style: TextStyles.caption1.copyWith(color: c.inkMuted)),
          ),
        const SensorCaveat(),
      ]),
    ));

    return ListView(children: children);
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.sm),
          child: Text('$title  $count', style: TextStyles.title2.copyWith(color: context.colors.ink)),
        ),
      );
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.status, required this.now});

  final DeviceStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final latest = status.latest;
    final location = status.device.locationName;
    final current = latest != null && status.isLive;
    // Separated by tone and a 4 dp gap, not a hairline under every row (UI-19, UI-21).
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: Material(
      color: c.surface,
      child: InkWell(
        onTap: () => context.push('/device/${Uri.encodeComponent(status.device.id)}'),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
          // Name + reading on top, level and freshness below and allowed to wrap:
          // at 2x text a right-hand column squeezed the name to nothing (UI-72 sweep).
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(status.device.displayName, style: TextStyles.body1.copyWith(color: c.ink))),
              const SizedBox(width: Space.md),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                    text: latest == null ? '—' : '${latest.ppm}',
                    style: TextStyles.number1.copyWith(color: current ? c.ink : c.inkMuted),
                  ),
                  if (latest != null) TextSpan(text: ' ppm', style: TextStyles.number3.copyWith(color: c.inkMuted)),
                ]),
                semanticsLabel: latest == null
                    ? 'No reading'
                    : '${current ? '' : 'Last reading '}${latest.ppm} parts per million',
              ),
            ]),
            Text(location ?? 'Location not recorded', style: TextStyles.body2.copyWith(color: c.inkMuted)),
            const SizedBox(height: Space.xs),
            Wrap(spacing: Space.md, runSpacing: Space.xs, children: [
              if (status.level != null) LevelMark(status.level!, style: TextStyles.body2),
              FreshnessLine(status: status, now: now),
            ]),
          ]),
        ),
      ),
      ),
    );
  }
}
