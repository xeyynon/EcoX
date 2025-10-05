import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firestore_monitor_repository.dart';
import 'monitor_repository.dart';
import 'replay_monitor_repository.dart';

enum DataMode { live, simulation }

enum ReplayStart {
  beginning('Start of recording', '29 Sep 2025, 18:21 UTC'),
  beforeAlarms('Just before the alarms', '30 Sep 2025, 09:25 UTC');

  const ReplayStart(this.label, this.detail);
  final String label;
  final String detail;

  DateTime timeIn(Recording r) => switch (this) {
        ReplayStart.beginning => r.firstTime,
        ReplayStart.beforeAlarms => DateTime.utc(2025, 9, 30, 9, 25),
      };
}

class DataSourceConfig {
  const DataSourceConfig({required this.mode, this.speed = 10, this.start = ReplayStart.beforeAlarms, this.run = 0});

  final DataMode mode;
  final double speed;
  final ReplayStart start;

  /// Bumped to restart the replay from [start].
  final int run;

  DataSourceConfig copyWith({DataMode? mode, double? speed, ReplayStart? start, int? run}) => DataSourceConfig(
        mode: mode ?? this.mode,
        speed: speed ?? this.speed,
        start: start ?? this.start,
        run: run ?? this.run,
      );
}

/// Whether Firebase started. Overridden in main(); false in tests and when
/// initialisation failed (then live mode explains why instead of hanging).
final firebaseReadyProvider = Provider<bool>((ref) => false);

/// The reason Firebase did not start, if it did not.
final firebaseErrorProvider = Provider<String?>((ref) => null);

class DataSourceNotifier extends Notifier<DataSourceConfig> {
  @override
  DataSourceConfig build() => DataSourceConfig(
        mode: ref.read(firebaseReadyProvider) ? DataMode.live : DataMode.simulation,
      );

  void setMode(DataMode mode) => state = state.copyWith(mode: mode);
  void setSpeed(double speed) => state = state.copyWith(speed: speed, run: state.run + 1);
  void setStart(ReplayStart start) => state = state.copyWith(start: start, run: state.run + 1);
  void restart() => state = state.copyWith(run: state.run + 1);
}

final dataSourceProvider = NotifierProvider<DataSourceNotifier, DataSourceConfig>(DataSourceNotifier.new);

/// Loads the bundled recording. Overridable in tests.
final recordingProvider = FutureProvider<Recording>((ref) async {
  return Recording.parse(await rootBundle.loadString(Recording.assetPath));
});

class LiveDataUnavailable implements Exception {
  const LiveDataUnavailable(this.reason);
  final String reason;
  @override
  String toString() => reason;
}

final repositoryProvider = FutureProvider<MonitorRepository>((ref) async {
  final config = ref.watch(dataSourceProvider);
  final MonitorRepository repo;
  if (config.mode == DataMode.simulation) {
    final recording = await ref.watch(recordingProvider.future);
    repo = ReplayMonitorRepository(
      recording: recording,
      startAt: config.start.timeIn(recording),
      speed: config.speed,
    );
  } else {
    if (!ref.watch(firebaseReadyProvider)) {
      throw LiveDataUnavailable(
          'Firebase did not start on this device${_suffix(ref.watch(firebaseErrorProvider))}');
    }
    repo = FirestoreMonitorRepository(FirebaseFirestore.instance);
  }
  ref.onDispose(repo.dispose);
  return repo;
});

String _suffix(String? e) => e == null ? '' : ' ($e)';

final snapshotProvider = StreamProvider<MonitorSnapshot>((ref) async* {
  final repo = await ref.watch(repositoryProvider.future);
  yield* repo.snapshots;
});

/// Rebuilds "x ago" and freshness once a second, on the data's own clock.
final clockProvider = StreamProvider<DateTime>((ref) async* {
  final repo = await ref.watch(repositoryProvider.future);
  yield repo.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => repo.now());
});

/// Plain words for a stream error, e.g. Firestore permission-denied.
String describeDataError(Object error) {
  if (error is LiveDataUnavailable) return error.reason;
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' => 'The database refused access. Its security rules do not allow this app to read readings',
      'unavailable' => 'No connection to the database. Check the internet connection',
      _ => 'The database returned an error (${error.code})',
    };
  }
  return 'Could not load data ($error)';
}
