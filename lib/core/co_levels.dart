/// CO alarm levels - the ONE place thresholds are defined in the app (DEC-005).
///
/// Normal < 25 ppm · Warning >= 25 · Danger >= 50 · At sensor maximum >= 1000.
/// Sources (MD/research/lane3_domain_co_limits.md, read 2026-12-09):
/// - 50 ppm: India Factories Act 1948 Second Schedule 8-h TWA; OSHA PEL.
/// - 25 ppm: OSHA action level (half the PEL), ACGIH TLV, Cal/OSHA PEL, MSA factory low alarm.
/// - 1000 ppm: Winsen ZE03-CO full scale; the true level may be higher.
/// These are indicative levels for a sensor that is not safety-rated, not
/// certified alarm set points.
enum CoLevel { normal, warning, danger, overRange }

class CoThresholds {
  const CoThresholds({
    required this.warningPpm,
    required this.dangerPpm,
    required this.sensorMaxPpm,
  }) : assert(warningPpm < dangerPpm && dangerPpm < sensorMaxPpm);

  final int warningPpm;
  final int dangerPpm;
  final int sensorMaxPpm;

  static const standard = CoThresholds(warningPpm: 25, dangerPpm: 50, sensorMaxPpm: 1000);

  CoLevel classify(num ppm) {
    if (ppm >= sensorMaxPpm) return CoLevel.overRange;
    if (ppm >= dangerPpm) return CoLevel.danger;
    if (ppm >= warningPpm) return CoLevel.warning;
    return CoLevel.normal;
  }
}

extension CoLevelText on CoLevel {
  /// Warning or worse.
  bool get isAlarm => this != CoLevel.normal;

  /// Danger or worse.
  bool get isDanger => this == CoLevel.danger || this == CoLevel.overRange;

  String get label => switch (this) {
        CoLevel.normal => 'Normal',
        CoLevel.warning => 'Warning',
        CoLevel.danger => 'Danger',
        CoLevel.overRange => 'At sensor maximum',
      };

  /// What to do, worded after OSHA's 2026 CO alarm bulletin (lane 3, R28).
  String? get advice => switch (this) {
        CoLevel.normal => null,
        CoLevel.warning => 'CO is rising. Tell your supervisor, find and control the source, keep monitoring.',
        CoLevel.danger => 'Leave the area now and move to fresh air. Do not re-enter until a supervisor checks it.',
        CoLevel.overRange => 'Reading is at the sensor maximum, so the true level may be higher. Evacuate now.',
      };
}
