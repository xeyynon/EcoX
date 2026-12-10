import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/data/providers.dart';
import '../theme/theme.dart';
import '../theme/tokens.dart';

/// Flat one-line notice at the top of every screen while simulated data is
/// shown, with the way back to live data (playbook UI-04, UI-24). Neutral, not
/// tinted, and not part of the app bar.
class SimulatedStrip extends ConsumerWidget {
  const SimulatedStrip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final liveAvailable = ref.watch(firebaseReadyProvider);
    return Semantics(
      container: true,
      label: 'Simulated data. $label',
      child: ColoredBox(
        color: c.sunken,
        child: Padding(
          padding: const EdgeInsets.only(left: Space.lg, right: Space.xs),
          child: Row(children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: 'Simulated  ', style: TextStyles.label1.copyWith(color: c.ink)),
                    TextSpan(text: label, style: TextStyles.body2.copyWith(color: c.inkMuted)),
                  ]),
                ),
              ),
            ),
            if (liveAvailable)
              TextButton(
                onPressed: () => ref.read(dataSourceProvider.notifier).setMode(DataMode.live),
                child: const Text('Use live data'),
              )
            else
              const SizedBox(height: minTouchTarget),
          ]),
        ),
      ),
    );
  }
}

/// Error state: plain cause + Retry + the way to simulated data (UI-04, UI-150).
class DataErrorView extends ConsumerWidget {
  const DataErrorView({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ExcludeSemantics(child: Icon(Icons.warning_amber_rounded, color: c.dangerMark)),
              const SizedBox(width: Space.sm),
              Expanded(child: Text("Couldn't load live data", style: TextStyles.title2.copyWith(color: c.ink))),
            ]),
            const SizedBox(height: Space.sm),
            Text(describeDataError(error), style: TextStyles.body1.copyWith(color: c.ink)),
            const SizedBox(height: Space.lg),
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              FilledButton(
                onPressed: () => ref.invalidate(repositoryProvider),
                child: const Text('Try again'),
              ),
              TextButton(
                onPressed: () => ref.read(dataSourceProvider.notifier).setMode(DataMode.simulation),
                child: const Text('Open the simulation'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Shared chrome for every screen (playbook UI-51): one app bar, the simulated
/// strip when it applies, then the body. Loading and error states are handled
/// here so every screen behaves the same.
class MonitorScaffold extends ConsumerWidget {
  const MonitorScaffold({super.key, required this.title, required this.body, this.showMenu = true});

  final String title;
  final Widget body;
  final bool showMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(repositoryProvider);
    final info = repo.value?.info;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (showMenu)
            IconButton(
              tooltip: 'Alarm history',
              icon: const Icon(Icons.history),
              onPressed: () => context.push('/alarms'),
            ),
          if (showMenu)
            IconButton(
              tooltip: 'Settings and data source',
              icon: const Icon(Icons.tune),
              onPressed: () => context.push('/settings'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (info != null && info.simulated) SimulatedStrip(label: info.label),
          Expanded(child: body),
        ]),
      ),
    );
  }
}

/// Loading indicator for a whole section (UI-64): announced, centred.
class SectionLoading extends StatelessWidget {
  const SectionLoading({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
        child: Semantics(
          liveRegion: true,
          label: label,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),
            const SizedBox(height: Space.md),
            ExcludeSemantics(child: Text(label, style: TextStyles.body2.copyWith(color: context.colors.inkMuted))),
          ]),
        ),
      );
}
