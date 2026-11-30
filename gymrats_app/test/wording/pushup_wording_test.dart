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
    // The earlier word is 푸 + 쉬 (initial ㅅ, vowel ㅟ) + 업, so its middle
    // syllable is decoded here from its jamo, independently of the list.
    const base = 0xAC00, siot = 9, wi = 16, vowels = 21, finals = 28;
    final swi = String.fromCharCode(base + (siot * vowels + wi) * finals);
    expect(earlier, '푸$swi업');
    expect(earlier, isNot('푸시업'));
  });
}
