import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/character_rig.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/safe_warning_picture.dart';

import 'battle_test_support.dart';

/// The SPEC 2 table (A25, from `SfFChars`): t, sc, ox, oy, drop, small
/// drop, shakes (left x, right x, y).
const _table = {
  'mouse': (
    800.0,
    1.08,
    48.0,
    -34.0,
    (116.0, 60.0),
    (52.0, 70.0),
    (4.0, 138.0, 112.0),
  ),
  'kangaroo': (
    800.0,
    1.08,
    48.0,
    -34.0,
    (90.0, 72.0),
    (140.0, 80.0),
    (2.0, 140.0, 112.0),
  ),
  'bear': (
    0.0,
    0.95,
    58.0,
    -15.0,
    (104.0, 44.0),
    (34.0, 58.0),
    (18.0, 120.0, 100.0),
  ),
  'penguin': (
    1300.0,
    0.95,
    58.0,
    -15.0,
    (102.0, 50.0),
    (40.0, 56.0),
    (24.0, 116.0, 100.0),
  ),
  'seal': (
    600.0,
    0.95,
    58.0,
    -15.0,
    (108.0, 60.0),
    (30.0, 66.0),
    (0.0, 142.0, 96.0),
  ),
};

const _names = {
  'mouse': 'GYM마우스가',
  'kangaroo': '그루가',
  'bear': '곰탱이가',
  'penguin': '펭뚱이가',
  'seal': '물렁범이',
};

void main() {
  /// [characterId]'s picture in a box [width] wide, on the dialog's white.
  Future<PaintedPicture> paint(
    WidgetTester tester,
    String? characterId, {
    double width = 248,
  }) {
    final height = 150 * SafeWarningScene.fit(width);
    return paintPicture(
      tester,
      SizedBox(
        width: width,
        child: SafeWarningPicture(characterId: characterId),
      ),
      size: Size(width, height),
    );
  }

  /// Whether the darkest pixel within 1 of ([x], [y]) is near ink.
  bool inkAt(PaintedPicture painted, double x, double y) {
    var darkest = 1.0;
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        final luminance = painted.at(x + dx, y + dy).computeLuminance();
        if (luminance < darkest) darkest = luminance;
      }
    }
    return darkest < 0.1;
  }

  group('the scenes', () {
    test("are the SPEC's table, character by character", () {
      expect(SafeWarningScene.scenes.keys, _table.keys);
      for (final MapEntry(key: id, value: row) in _table.entries) {
        final scene = SafeWarningScene.scenes[id]!;
        final (t, sc, ox, oy, drop, small, shake) = row;
        expect(scene.timeMs, t, reason: id);
        expect(scene.scale, sc, reason: id);
        expect(scene.origin, Offset(ox, oy), reason: id);
        expect(scene.drop, Offset(drop.$1, drop.$2), reason: id);
        expect(scene.smallDrop, Offset(small.$1, small.$2), reason: id);
        expect(
          (scene.shakeLeftX, scene.shakeRightX, scene.shakeY),
          shake,
          reason: id,
        );
      }
    });

    test('every character a person can pick has one', () {
      expect(SafeWarningScene.scenes.keys.toSet(), {
        for (final art in CharacterRig.standard.selectable) art.id,
      });
    });

    test('the sizes and shapes are the originals\'', () {
      expect(SafeWarningScene.size, const Size(248, 150));
      expect(SafeWarningScene.floorInset, 16);
      expect(SafeWarningScene.floorTop, 128);
      expect(SafeWarningScene.floorWidth, 3);
      expect(SafeWarningScene.dropSize, const Size(12, 16));
      expect(SafeWarningScene.dropEdge, 1.6);
      expect(SafeWarningScene.smallDropScale, 0.8);
      expect(SafeWarningScene.shakeSize, const Size(12, 18));
      expect(SafeWarningScene.shakeWidth, 2);
      // `M6 1C6 1 1 7.5 1 10.5A5 5 0 0 0 11 10.5C11 7.5 6 1 6 1Z`: from the
      // tip at the top to a round bottom 5 wide either side of x 6.
      final drop = SafeWarningScene.dropPath().getBounds();
      expect(drop.left, moreOrLessEquals(1, epsilon: 0.01));
      expect(drop.right, moreOrLessEquals(11, epsilon: 0.01));
      expect(drop.top, moreOrLessEquals(1, epsilon: 0.01));
      expect(drop.bottom, moreOrLessEquals(15.5, epsilon: 0.01));
      expect(SafeWarningScene.dropPath().contains(const Offset(6, 14)), isTrue);
    });

    test('a box point goes to origin + point x scale', () {
      final mouse = SafeWarningScene.scenes['mouse']!;
      final point = mouse.place(const Offset(116, 60));
      expect(point.dx, moreOrLessEquals(48 + 1.08 * 116));
      expect(point.dy, moreOrLessEquals(-34 + 1.08 * 60));
    });

    test('a narrow box shrinks the scene, a wide one does not grow it', () {
      expect(SafeWarningScene.fit(248), 1);
      expect(SafeWarningScene.fit(268), 1);
      expect(SafeWarningScene.fit(208), moreOrLessEquals(208 / 248));
    });
  });

  group('the character drawn', () {
    test('is the one asked for, or GYM마우스 for none, RepBot or an unknown '
        'id', () {
      for (final id in _table.keys) {
        expect(SafeWarningScene.drawnId(id), id);
      }
      for (final id in [null, CharacterRig.botId, 'dragon', '']) {
        expect(SafeWarningScene.drawnId(id), 'mouse', reason: '$id');
      }
    });

    test('a screen reader names it with the right particle', () {
      for (final MapEntry(key: id, value: name) in _names.entries) {
        expect(SafeWarningPicture.labelFor(id), '$name 운동하다 힘들어 땀을 흘리는 모습');
      }
      expect(
        SafeWarningPicture.labelFor('dragon'),
        'GYM마우스가 운동하다 힘들어 땀을 흘리는 모습',
      );
      expect(
        SafeWarningPicture.labelFor(null),
        SafeWarningPicture.labelFor('mouse'),
      );
    });
  });

  for (final id in _table.keys) {
    testWidgets('$id: drawn with its sweat by its face, its shakes and the '
        'floor', (tester) async {
      final painted = await paint(tester, id);
      final scene = SafeWarningScene.scenes[id]!;
      for (final (drop, size) in [
        (scene.drop, 1.0),
        (scene.smallDrop, SafeWarningScene.smallDropScale),
      ]) {
        final middle = scene.place(drop);
        // The drop's fill a little under its middle (its round part).
        expect(
          painted.at(middle.dx, middle.dy + 2 * size),
          AppColors.fever,
          reason: '$id drop at $middle',
        );
        // By the character, not in the air: around the drop's box, within
        // 8, something other than the box's own color.
        final box = Rect.fromCenter(
          center: middle,
          width: 12 * size,
          height: 16 * size,
        );
        var near = 0;
        for (var x = box.left - 8; x <= box.right + 8; x++) {
          for (var y = box.top - 8; y <= box.bottom + 8; y++) {
            if (box.inflate(1).contains(Offset(x, y))) continue;
            if (x < 0 || y < 0 || x >= 248 || y >= 150) continue;
            if (painted.at(x, y) != AppColors.cardHigh) near++;
          }
        }
        expect(near, greaterThan(10), reason: '$id drop at $middle');
      }
      // The shakes' outer arcs at their middle: x 0 of the left box (its
      // curve's furthest point), x 12 of the right one.
      final top = scene.place(Offset(0, scene.shakeY)).dy;
      final left = scene.place(Offset(scene.shakeLeftX, 0)).dx - 12;
      final right = scene.place(Offset(scene.shakeRightX, 0)).dx;
      expect(inkAt(painted, left, top + 9), isTrue, reason: '$id left');
      expect(inkAt(painted, right + 12, top + 9), isTrue, reason: '$id right');
      // The floor, end to end: 16 in from each side.
      for (final x in [18.0, 124.0, 230.0]) {
        expect(painted.at(x, 129.5), AppColors.pictogramFloor);
      }
      expect(painted.at(10, 129.5), AppColors.cardHigh);
      expect(painted.at(238, 129.5), AppColors.cardHigh);
      // The character in its team lime.
      var lime = 0;
      for (var x = 0.0; x < 248; x += 2) {
        for (var y = 0.0; y < 150; y += 2) {
          if (painted.at(x, y) == AppColors.accent) lime++;
        }
      }
      expect(lime, greaterThan(20), reason: id);
    });
  }

  testWidgets('different characters draw different pictures', (tester) async {
    Future<List<Color>> samples(String id) async {
      final painted = await paint(tester, id);
      return [
        for (var x = 40.0; x < 210; x += 6)
          for (var y = 10.0; y < 125; y += 6) painted.at(x, y),
      ];
    }

    final pictures = [for (final id in _table.keys) await samples(id)];
    for (var i = 0; i < pictures.length; i++) {
      for (var j = i + 1; j < pictures.length; j++) {
        expect(pictures[i], isNot(pictures[j]));
      }
    }
    // An unknown id draws GYM마우스.
    expect(await samples('dragon'), pictures.first);
  });

  testWidgets('a box 248 wide is 248 x 150, light, with round corners and '
      'one picture for a screen reader', (tester) async {
    await tester.pumpWidget(
      battleTestApp(
        const Center(
          child: SizedBox(
            width: 248,
            child: SafeWarningPicture(characterId: 'seal'),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(SafeWarningPicture)),
      const Size(248, 150),
    );
    expect(find.bySemanticsLabel('물렁범이 운동하다 힘들어 땀을 흘리는 모습'), findsOneWidget);
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(SafeWarningPicture),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect((box.decoration as BoxDecoration).color, AppColors.cardHigh);
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      const BorderRadius.all(Radius.circular(AppRadius.small)),
    );
  });

  testWidgets('it does not move: no frames are asked for, and the picture '
      'stays the same', (tester) async {
    final before = await paint(tester, 'penguin');
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
    await tester.pump(const Duration(seconds: 2));
    final after = await paint(tester, 'penguin');
    for (var x = 0.0; x < 248; x += 4) {
      for (var y = 0.0; y < 150; y += 4) {
        expect(after.at(x, y), before.at(x, y), reason: '($x, $y)');
      }
    }
    const painter = SafeWarningScenePainter(characterId: 'penguin');
    expect(
      painter.shouldRepaint(
        const SafeWarningScenePainter(characterId: 'penguin'),
      ),
      isFalse,
    );
    expect(
      painter.shouldRepaint(const SafeWarningScenePainter(characterId: 'bear')),
      isTrue,
    );
  });

  group('in a box of another width (user decision 12/3)', () {
    testWidgets('268 wide (a 380 phone): the box fills it, 150 high, the '
        'scene in the middle at full size, the floor 16 in from the box\'s '
        'sides', (tester) async {
      await tester.pumpWidget(
        battleTestApp(
          const Center(
            child: SizedBox(
              width: 268,
              child: SafeWarningPicture(characterId: 'mouse'),
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(SafeWarningPicture)),
        const Size(268, 150),
      );
      final ops = paintedOps(
        const SafeWarningScenePainter(characterId: 'mouse'),
        const Size(268, 150),
      );
      expect(
        ops.first,
        'drawLine((17.500, 129.500), (250.500, 129.500), '
        'stroke #FFB9C0CC 3.000 round miter)',
      );
      expect(ops.sublist(1, 4), [
        'save()',
        'translate(10.000, 0.000)',
        'scale(1.000, 1.000)',
      ]);

      final wide = await paint(tester, 'mouse', width: 268);
      final narrow = await paint(tester, 'mouse');
      expect(wide.at(18, 129.5), AppColors.pictogramFloor);
      expect(wide.at(250, 129.5), AppColors.pictogramFloor);
      expect(wide.at(14, 129.5), AppColors.cardHigh);
      expect(wide.at(254, 129.5), AppColors.cardHigh);
      // The same scene, 10 to the right: the drops and the shakes.
      final scene = SafeWarningScene.scenes['mouse']!;
      for (final drop in [scene.drop, scene.smallDrop]) {
        final at = scene.place(drop);
        expect(wide.at(at.dx + 10, at.dy + 1.6), AppColors.fever);
        expect(narrow.at(at.dx, at.dy + 1.6), AppColors.fever);
      }
      // Equally far from both sides: the left shake's outer arc and the
      // right one's.
      final top = scene.place(Offset(0, scene.shakeY)).dy;
      final left = scene.place(Offset(scene.shakeLeftX, 0)).dx - 12;
      final right = scene.place(Offset(scene.shakeRightX, 0)).dx + 12;
      expect(inkAt(wide, left + 10, top + 9), isTrue);
      expect(inkAt(wide, right + 10, top + 9), isTrue);
    });

    testWidgets('208 wide (a 320 phone): the scene and the box shrink by '
        '208 / 248, nothing cut', (tester) async {
      const fit = 208 / 248;
      await tester.pumpWidget(
        battleTestApp(
          const Center(
            child: SizedBox(
              width: 208,
              child: SafeWarningPicture(characterId: 'kangaroo'),
            ),
          ),
        ),
      );
      final size = tester.getSize(find.byType(SafeWarningPicture));
      expect(size.width, 208);
      expect(size.height, moreOrLessEquals(150 * fit));
      final ops = paintedOps(
        const SafeWarningScenePainter(characterId: 'kangaroo'),
        Size(208, 150 * fit),
      );
      expect(ops.sublist(1, 4), [
        'save()',
        'translate(0.000, 0.000)',
        'scale(${fit.toStringAsFixed(3)}, ${fit.toStringAsFixed(3)})',
      ]);

      final painted = await paint(tester, 'kangaroo', width: 208);
      final scene = SafeWarningScene.scenes['kangaroo']!;
      // Both drops and both shakes are inside, where the shrunk scene puts
      // them.
      for (final drop in [scene.drop, scene.smallDrop]) {
        final at = scene.place(drop) * fit;
        expect(painted.at(at.dx, at.dy + 1.5), AppColors.fever, reason: '$at');
      }
      final top = scene.place(Offset(0, scene.shakeY)).dy * fit;
      final left = (scene.place(Offset(scene.shakeLeftX, 0)).dx - 12) * fit;
      final right = (scene.place(Offset(scene.shakeRightX, 0)).dx + 12) * fit;
      expect(left, greaterThan(1));
      expect(right, lessThan(207));
      expect(inkAt(painted, left, top + 9 * fit), isTrue);
      expect(inkAt(painted, right, top + 9 * fit), isTrue);
      // The floor 16 x fit in from the sides (its middle, 129.5 x fit, is
      // 108.6: row 108 lies wholly inside its 2.5 width).
      expect(painted.at(16 * fit + 2, 108), AppColors.pictogramFloor);
      expect(painted.at(208 - 16 * fit - 2, 108), AppColors.pictogramFloor);
    });

    testWidgets('without a width limit it takes the scene\'s 248', (
      tester,
    ) async {
      await tester.pumpWidget(
        battleTestApp(const UnconstrainedBox(child: SafeWarningPicture())),
      );
      expect(
        tester.getSize(find.byType(SafeWarningPicture)),
        const Size(248, 150),
      );
    });
  });
}
