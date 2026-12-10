import 'dart:io';

import 'package:eco_x/app/version.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rule tests on the source (playbook testing ladder step 2). Each rule names
/// where it comes from. A hit is a bug unless MD/decisions.md records an exception.
void main() {
  final appFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !_legacy(f.path))
      .toList();

  List<String> hits(RegExp pattern, {bool Function(String path)? skip}) => [
        for (final f in appFiles)
          if (skip == null || !skip(f.path))
            for (final (i, line) in f.readAsLinesSync().indexed)
              if (pattern.hasMatch(line) && !line.trimLeft().startsWith('//')) '${f.path}:${i + 1}: ${line.trim()}',
      ];

  test('guard finds the files it is meant to scan', () {
    expect(appFiles.length, greaterThan(15));
  });

  test('UI-15 no gradients, glass or glows', () {
    expect(hits(RegExp(r'LinearGradient|RadialGradient|SweepGradient|BackdropFilter|ImageFilter\.blur|BoxShadow')),
        isEmpty);
  });

  test('UI-28 colour literals only in the tokens file', () {
    expect(
        hits(RegExp(r'Color\(0x|\bColors\.(?!transparent\b)\w+|\.withOpacity\(|\.withValues\('),
            skip: (p) => p.endsWith('tokens.dart')),
        isEmpty);
  });

  test('UI-19 no looping animation', () {
    expect(hits(RegExp(r'\.repeat\(')), isEmpty);
  });

  test('UI-180 no emoji in UI strings', () {
    expect(hits(RegExp('[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true)), isEmpty);
  });

  test('screens never talk to Firestore directly (only lib/core/data does)', () {
    expect(hits(RegExp(r"import 'package:cloud_firestore"), skip: (p) => p.replaceAll('\\', '/').contains('lib/core/data/')),
        isEmpty);
  });

  test('UI-62 in-app version matches pubspec.yaml', () {
    final m = RegExp(r'^version:\s*(\S+)\+(\d+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())!;
    expect(appVersionName, m.group(1));
    expect(appBuildNumber, int.parse(m.group(2)!));
  });
}

/// Old demo screens kept until the owner decides about deleting them
/// (MD/open_questions.md Q-17). Not reachable from main.dart.
bool _legacy(String path) {
  final p = path.replaceAll('\\', '/');
  return p.contains('lib/pages/') ||
      p.contains('lib/routes/') ||
      p.contains('lib/theme/') ||
      p.contains('lib/widgets/') ||
      p.endsWith('lib/models/alert.dart') ||
      p.endsWith('lib/models/device.dart') ||
      p.endsWith('lib/firebase_options.dart');
}
