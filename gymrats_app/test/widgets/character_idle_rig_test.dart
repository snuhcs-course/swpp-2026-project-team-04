import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/character_rig.dart';
import 'package:gymrats_app/widgets/character_idle_rig.dart';
import 'package:gymrats_app/widgets/character_idle_rig_data.dart';

/// The design bundle's values (`idle_golden.json`): for each character,
/// kind and time, each pose key's chain as its numbers in order.
final _golden = jsonDecode(
  File('test/widgets/character_idle_rig_golden.json').readAsStringSync(),
) as Map<String, dynamic>;

const _ids = ['mouse', 'kangaroo', 'bear', 'penguin'];

final _rig = CharacterIdleRig.standard;

/// The numbers of [key]'s chain in [table], without the letters.
List<double> _numbers(RigPoseTable table, String key) =>
    table.transforms.containsKey(key)
    ? [for (final move in table.transform(key)) ...move.values]
    : [for (final step in table.path(key)) ...step.values];

/// [point] moved by [moves] as the painter moves the canvas (the first move
/// outermost).
Offset _moved(List<RigTransform> moves, Offset point) {
  var p = point;
  for (final move in moves.reversed) {
    final v = move.values;
    switch (move.kind) {
      case RigTransformKind.translate:
        p = p.translate(v[0], v[1]);
      case RigTransformKind.scale:
        p = Offset(p.dx * v[0], p.dy * v[1]);
      case RigTransformKind.rotate:
        final a = v[0] * math.pi / 180;
        final d = p - Offset(v[1], v[2]);
        p = Offset(
          v[1] + d.dx * math.cos(a) - d.dy * math.sin(a),
          v[2] + d.dx * math.sin(a) + d.dy * math.cos(a),
        );
    }
  }
  return p;
}

/// Each eye's centre in the box under the head (W3 rig, idle pose: the
/// shape's centre moved by its own step after the head's chain).
const _eyes = {
  'mouse': [Offset(76, 65), Offset(93, 65)],
  'kangaroo': [Offset(77, 62), Offset(90, 61)],
  'bear': [Offset(79, 57), Offset(91, 56)],
  'penguin': [Offset(75, 61), Offset(88, 61)],
};

void main() {
  group('CharacterIdleRig.standard', () {
    test('is idle-rig-1 on w3-rig-2', () {
      expect(_rig.version, 'idle-rig-1');
      expect(_rig.extendsVersion, 'w3-rig-2');
      expect(_rig.motions.keys, unorderedEquals(_ids));
    });

    test('every character of it has both motions, and they pass '
        'checkKeyPoses', () {
      for (final id in _ids) {
        for (final kind in IdleKind.values) {
          final motion = _rig.motionOf(id, kind);
          expect(motion, isNotNull, reason: '$id ${kind.name}');
          expect(motion!.characterId, id);
          expect(motion.kind, kind);
          expect(motion.motion.loop, isTrue);
          expect(
            () => motion.motion.checkKeyPoses(motion.keyPoses),
            returnsNormally,
          );
        }
      }
    });

    test('물렁범, RepBot and an unknown id have none', () {
      for (final kind in IdleKind.values) {
        expect(_rig.motionOf('seal', kind), isNull);
        expect(_rig.motionOf(CharacterRig.botId, kind), isNull);
        expect(_rig.motionOf('nobody', kind), isNull);
      }
    });

    test('motionFor draws an unknown id as the default character', () {
      expect(
        _rig.motionFor('nobody', IdleKind.select),
        same(_rig.motionOf(CharacterRig.defaultId, IdleKind.select)),
      );
      for (final kind in IdleKind.values) {
        expect(_rig.motionFor('seal', kind), isNull);
        expect(_rig.motionFor(CharacterRig.botId, kind), isNull);
      }
      expect(
        _rig.motionFor('kangaroo', IdleKind.stage),
        same(_rig.motionOf('kangaroo', IdleKind.stage)),
      );
    });

    test('the times of spec 2: the one-two only where a character stands '
        'alone', () {
      double ms(String id, IdleKind kind) =>
          _rig.motionOf(id, kind)!.motion.durMs;
      expect(ms('mouse', IdleKind.select), 1480);
      expect(ms('mouse', IdleKind.stage), 800);
      expect(ms('kangaroo', IdleKind.select), 1720);
      expect(ms('kangaroo', IdleKind.stage), 1000);
      expect(ms('bear', IdleKind.select), 3000);
      expect(ms('bear', IdleKind.stage), 3000);
      expect(ms('penguin', IdleKind.select), 1100);
      expect(ms('penguin', IdleKind.stage), 1100);
      for (final id in ['mouse', 'kangaroo']) {
        expect(_rig.motionOf(id, IdleKind.select)!.keyPoses, contains('jab'));
        expect(
          _rig.motionOf(id, IdleKind.stage)!.keyPoses,
          isNot(contains('jab')),
        );
      }
    });

    test('a frame carries the motion\'s expression and flags, and the rest '
        'is the rest key pose', () {
      for (final id in _ids) {
        for (final kind in IdleKind.values) {
          final motion = _rig.motionOf(id, kind)!;
          final frame = motion.frameAt(123);
          expect(frame.expression, 'idle');
          expect(frame.flags, motion.motion.flags);
          expect(
            motion.rest.pose,
            same(motion.keyPoses[motion.motion.restKey]),
          );
          expect(motion.rest.expression, motion.motion.restExpression);
          expect(motion.rest.flags, motion.motion.flags);
        }
      }
    });
  });

  group('the design\'s values (idle_golden.json)', () {
    final tolerance = (_golden['tolerance'] as num).toDouble();
    final cases = _golden['cases'] as List;

    test('covers four characters, both kinds and six times each', () {
      expect(cases, hasLength(_ids.length * IdleKind.values.length * 6));
    });

    for (final raw in cases) {
      final c = raw as Map<String, dynamic>;
      final id = c['character'] as String;
      final kind = IdleKind.values.byName(c['motion'] as String);
      final t = (c['t'] as num).toDouble();
      test('$id ${kind.name} at $t ms', () {
        final pose = _rig.motionOf(id, kind)!.frameAt(t).pose;
        final values = c['values'] as Map<String, dynamic>;
        expect(
          values.keys,
          unorderedEquals(['torso', 'head', 'l1', 'a2', 'g1', 'g2', 's1']),
        );
        for (final MapEntry(:key, :value) in values.entries) {
          final want = [for (final v in value as List) (v as num).toDouble()];
          final got = _numbers(pose, key);
          expect(got, hasLength(want.length), reason: key);
          for (var i = 0; i < want.length; i++) {
            expect(
              got[i],
              closeTo(want[i], tolerance),
              reason: '$id ${kind.name} $t $key[$i]',
            );
          }
        }
      });
    }
  });

  test('every eye stays at or under y 56 of the box in every frame, '
      '10 ms apart (W3 stage rule)', () {
    for (final id in _ids) {
      for (final kind in IdleKind.values) {
        final motion = _rig.motionOf(id, kind)!;
        for (var t = 0.0; t < motion.motion.durMs; t += 10) {
          final head = motion.frameAt(t).pose.transform('head');
          for (final eye in _eyes[id]!) {
            expect(
              _moved(head, eye).dy,
              greaterThanOrEqualTo(56 - 1e-9),
              reason: '$id ${kind.name} at $t',
            );
          }
        }
      }
    }
  });

  group('CharacterIdleRig.parse', () {
    test('reads the app\'s data as the standard rig does', () {
      final rig = CharacterIdleRig.parse(characterIdleRigJson);
      expect(rig.motions.keys, unorderedEquals(_ids));
    });

    test('throws a FormatException for anything malformed', () {
      expect(() => CharacterIdleRig.parse('[]'), throwsFormatException);
      expect(
        () => CharacterIdleRig.parse('{"version":"v","extends":"w"}'),
        throwsFormatException,
      );
      final data = jsonDecode(characterIdleRigJson) as Map<String, dynamic>;
      final mouse =
          (data['characters'] as Map<String, dynamic>)['mouse']
              as Map<String, dynamic>;
      mouse['walk'] = mouse['select'];
      expect(
        () => CharacterIdleRig.parse(jsonEncode(data)),
        throwsFormatException,
        reason: 'an unknown kind',
      );
      mouse.remove('walk');
      final stage = mouse['stage'] as Map<String, dynamic>;
      (stage['motion'] as Map<String, dynamic>)['global'] = [
        {'k': 'hop', 'amp': 3, 'ms': 400},
      ];
      expect(
        () => CharacterIdleRig.parse(jsonEncode(data)),
        throwsFormatException,
        reason: 'a move of the whole picture',
      );
      (stage['motion'] as Map<String, dynamic>)['global'] = <Object>[];
      final select = mouse['select'] as Map<String, dynamic>;
      (select['keyposes'] as Map<String, dynamic>).remove('jab');
      expect(
        () => CharacterIdleRig.parse(jsonEncode(data)),
        throwsFormatException,
        reason: 'a key pose the timetable names is missing',
      );
    });
  });
}
