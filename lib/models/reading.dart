/// One CO reading from a device.
///
/// [time] is when the device took the reading (in replay mode it is shifted to
/// the simulated clock). [ppm] is the integer value the ZE03-CO reported.
class Reading {
  const Reading({required this.deviceId, required this.time, required this.ppm});

  final String deviceId;
  final DateTime time;
  final int ppm;

  @override
  String toString() => 'Reading($deviceId, ${time.toIso8601String()}, $ppm ppm)';
}

/// A monitoring device. [name] and [locationName] are null when the data has no
/// record for them; the UI then shows the id and a dash, never a made-up name.
class Device {
  const Device({required this.id, this.name, this.locationName});

  final String id;
  final String? name;
  final String? locationName;

  String get displayName => (name == null || name!.trim().isEmpty) ? id : name!;
}
