import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/exercise_type_korean.dart';

/// The app writes push-ups one way, '푸시업' (A17, user decision 2026-12-01).
void main() {
  // The earlier spelling, built from its code points so this file does not
  // hold the word it looks for.
  final earlier = String.fromCharCodes(const [0xD478, 0xC26C, 0xC5C5]);

  test('no Dart file under lib/ spells push-ups the earlier way', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].contains(earlier)) {
          offenders.add('${entity.path.replaceAll('\\', '/')}:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'write 푸시업 instead');
  });

  test('the push-up name on screen is 푸시업', () {
    expect(ExerciseType.pushUp.koreanName, '푸시업');
  });

  test('the search word is the earlier spelling, not the current one', () {
    // Guards the code points above: a typo would make the scan find nothing.
    expect(earlier, isNot('푸시업'));
    expect(earlier.length, 3);
    expect(earlier.substring(0, 1), '푸');
    expect(earlier.substring(2), '업');
  });
}
