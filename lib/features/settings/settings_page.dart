import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/theme.dart';
import '../../app/theme/theme_mode.dart';
import '../../app/theme/tokens.dart';
import '../../app/version.dart';
import '../../app/widgets/source_notices.dart';
import '../../app/widgets/status_marks.dart';
import '../../core/co_levels.dart';
import '../../core/data/providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final config = ref.watch(dataSourceProvider);
    final notifier = ref.read(dataSourceProvider.notifier);
    final liveReady = ref.watch(firebaseReadyProvider);
    const t = CoThresholds.standard;

    Widget header(String text) => Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.sm),
            child: Text(text, style: TextStyles.title2.copyWith(color: c.ink)),
          ),
        );
    Widget pad(Widget w) => Padding(padding: const EdgeInsets.symmetric(horizontal: Space.lg), child: w);
    Widget note(String s) => pad(Text(s, style: TextStyles.body2.copyWith(color: c.inkMuted)));

    return MonitorScaffold(
      title: 'Settings',
      showMenu: false,
      body: ListView(children: [
        header('Data source'),
        pad(SegmentedButton<DataMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: DataMode.live, label: const Text('Live'), enabled: liveReady),
            const ButtonSegment(value: DataMode.simulation, label: Text('Simulation')),
          ],
          selected: {config.mode},
          onSelectionChanged: (s) => notifier.setMode(s.first),
        )),
        const SizedBox(height: Space.sm),
        if (!liveReady)
          note('Live data is off: ${describeDataError(LiveDataUnavailable('Firebase did not start on this device${ref.watch(firebaseErrorProvider) == null ? '' : ' (${ref.watch(firebaseErrorProvider)})'}'))}.')
        else if (config.mode == DataMode.live)
          note('Reads the newest 500 readings from the team\'s Firestore database. '
              'The demo device last sent data on 30 Sep 2025, so it shows as offline.'),
        if (config.mode == DataMode.simulation) ...[
          note('Replays the readings the demo device stored on 29-30 Sep 2025, with today\'s times. '
              'Gaps in the recording stay gaps. Every screen is marked Simulated.'),
          header('Replay speed'),
          pad(SegmentedButton<double>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 1, label: Text('1x real time')),
              ButtonSegment(value: 10, label: Text('10x')),
              ButtonSegment(value: 60, label: Text('60x')),
            ],
            selected: {config.speed},
            onSelectionChanged: (s) => notifier.setSpeed(s.first),
          )),
          header('Start from'),
          RadioGroup<ReplayStart>(
            groupValue: config.start,
            onChanged: (v) => v == null ? null : notifier.setStart(v),
            child: Column(children: [
              for (final s in ReplayStart.values)
                RadioListTile<ReplayStart>(
                  value: s,
                  title: Text(s.label),
                  subtitle: Text(s.detail, style: TextStyles.number3.copyWith(color: c.inkMuted)),
                ),
            ]),
          ),
          pad(Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: notifier.restart, child: const Text('Restart the replay')),
          )),
        ],
        header('Alarm levels'),
        _LevelRow(level: CoLevel.warning, from: '${t.warningPpm} ppm',
            why: 'OSHA action level; ACGIH and Cal/OSHA 8-hour limit'),
        _LevelRow(level: CoLevel.danger, from: '${t.dangerPpm} ppm',
            why: 'Indian Factories Act 1948, 8-hour limit; OSHA limit'),
        _LevelRow(level: CoLevel.overRange, from: '${t.sensorMaxPpm} ppm',
            why: 'Top of the ZE03-CO range; the true level may be higher'),
        header('Theme'),
        pad(SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('System')),
            ButtonSegment(value: ThemeMode.light, label: Text('Light')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
          ],
          selected: {ref.watch(themeModeProvider)},
          onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
        )),
        header('About'),
        pad(Text('EcoX $appVersionName (build $appBuildNumber)', style: TextStyles.number2.copyWith(color: c.ink))),
        const SizedBox(height: Space.sm),
        pad(const SensorCaveat()),
        const SizedBox(height: Space.xxl),
      ]),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({required this.level, required this.from, required this.why});

  final CoLevel level;
  final String from;
  final String why;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 170, child: LevelMark(level, style: TextStyles.body2)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: 'From ', style: TextStyles.body2.copyWith(color: c.ink)),
              TextSpan(text: from, style: TextStyles.number2.copyWith(color: c.ink)),
            ])),
            Text(why, style: TextStyles.body2.copyWith(color: c.inkMuted)),
          ]),
        ),
      ]),
    );
  }
}
