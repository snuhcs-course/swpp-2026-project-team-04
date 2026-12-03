import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

// ignore: avoid_relative_lib_imports
import '../../../../server/lib/simulated_names.dart';

/// A21: the made-up nicknames of simulated opponents.
void main() {
  bool free(String _) => false;

  test('every pair of words fits a nickname, also with a number', () {
    for (final first in SimulatedNames.firstWords) {
      for (final last in SimulatedNames.lastWords) {
        // Four digits are the most a name can end with.
        expect(
          '$first${last}9999'.length,
          lessThanOrEqualTo(SimulatedNames.maxLength),
          reason: '$first$last',
        );
      }
    }
  });

  test('no word is listed twice', () {
    for (final words in [SimulatedNames.firstWords, SimulatedNames.lastWords]) {
      expect(words.toSet().length, words.length);
    }
  });

  test('names vary, and only some end with a number', () {
    final random = Random(1);
    final names = [
      for (var i = 0; i < 500; i++) SimulatedNames.next(random, isTaken: free),
    ];
    expect(names.toSet().length, greaterThan(300));
    final numbered = names.where((n) => RegExp(r'\d$').hasMatch(n)).length;
    expect(numbered, inInclusiveRange(100, 250));
  });

  test('a taken name is passed over', () {
    final first = SimulatedNames.next(Random(2), isTaken: free);
    final other = SimulatedNames.next(Random(2), isTaken: (n) => n == first);
    expect(other, isNot(first));
  });

  test('with every usual name taken it counts up to a free one', () {
    final name = SimulatedNames.next(
      Random(3),
      isTaken: (n) => !n.endsWith('103'),
    );
    expect(name, endsWith('103'));
    expect(name.length, lessThanOrEqualTo(SimulatedNames.maxLength));
  });

  test('it ends even when every name is refused', () {
    final name = SimulatedNames.next(Random(4), isTaken: (_) => true);
    expect(name, endsWith('9999'));
  });

  test('names are compared without spaces and case', () {
    expect(SimulatedNames.key(' Rep Bot '), 'repbot');
    expect(SimulatedNames.key('새벽 다람쥐'), SimulatedNames.key('새벽다람쥐'));
  });
}
