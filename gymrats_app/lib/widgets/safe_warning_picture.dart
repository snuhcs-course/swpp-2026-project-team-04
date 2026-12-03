import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/character_rig.dart';
import '../theme/app_theme.dart';
import '../utils/korean_josa.dart';
import 'character_figure.dart';
import 'character_motion.dart';

/// The safety notice's picture (A25, design `SfF` and `SfFChars`): the
/// player's character stopped in the middle of its home exercise, sweating
/// by its face and shaking, on a floor line. It does not move.
///
/// A box a step lighter than the dialog, as wide as it is given and
/// [SafeWarningScene.size]'s height. The 248 x 150 scene sits in the middle;
/// in a box narrower than 248 the scene and the box's height shrink by the
/// same ratio, so nothing is cut (user decision 12/3). A screen reader reads
/// it as one picture ([labelFor]).
class SafeWarningPicture extends StatelessWidget {
  const SafeWarningPicture({super.key, this.characterId});

  /// The character drawn; null, RepBot's or an unknown id draws the default
  /// (`mouse`, GYM마우스).
  final String? characterId;

  /// What a screen reader says for [characterId]'s picture, e.g.
  /// "물렁범이 운동하다 힘들어 땀을 흘리는 모습".
  static String labelFor(String? characterId) {
    final rig = CharacterRig.standard;
    final name = rig.art(SafeWarningScene.drawnId(characterId)).name;
    return '${Josa.iGa.after(name)} 운동하다 힘들어 땀을 흘리는 모습';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const scene = SafeWarningScene.size;
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : scene.width;
        final height = scene.height * SafeWarningScene.fit(width);
        return ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.small),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.cardHigh),
            child: Semantics(
              container: true,
              image: true,
              label: labelFor(characterId),
              child: CustomPaint(
                size: Size(width, height),
                painter: SafeWarningScenePainter(
                  characterId: SafeWarningScene.drawnId(characterId),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Where one character stands in the 248 x 150 scene and where its sweat
/// and shakes go (SPEC 2 table, from `SfFChars`).
///
/// The character's box (140 x 160, the rig's) is [scale] times its size,
/// its top left at [origin]; a point (x, y) in the box is
/// `origin + (x, y) * scale` in the scene ([place]). The drops and the
/// shakes are given in the box's points.
class SafeWarningScene {
  const SafeWarningScene({
    required this.timeMs,
    required this.scale,
    required this.origin,
    required this.drop,
    required this.smallDrop,
    required this.shakeLeftX,
    required this.shakeRightX,
    required this.shakeY,
  });

  /// The moment of the home motion drawn, in ms.
  final double timeMs;

  final double scale;
  final Offset origin;

  /// The middle of the large drop and of the small one.
  final Offset drop;
  final Offset smallDrop;

  /// The shakes: the left one ends at [shakeLeftX], the right one starts at
  /// [shakeRightX], both with their top at [shakeY].
  final double shakeLeftX;
  final double shakeRightX;
  final double shakeY;

  /// [point] in the box, in the scene.
  Offset place(Offset point) => origin + point * scale;

  /// The scene's size, at a dialog 296 wide (a 360 phone).
  static const size = Size(248, 150);

  /// How much the scene shrinks in a box [width] wide: 1 from 248 up.
  static double fit(double width) => math.min(1, width / size.width);

  /// The floor: 3 high, its top at 128, 16 in from the box's sides, round
  /// ends (the original's 3-high bar with a 2 radius).
  static const floorInset = 16.0;
  static const floorTop = 128.0;
  static const floorWidth = 3.0;

  /// A drop is the original's 12 x 16 path, `M6 1C6 1 1 7.5 1 10.5A5 5 0 0
  /// 0 11 10.5C11 7.5 6 1 6 1Z`, with a 1.6 ink edge; the small one is
  /// [smallDropScale] times it, edge included, as the original's SVG.
  static const dropSize = Size(12, 16);
  static const dropEdge = 1.6;
  static const smallDropScale = 0.8;
  static const _dropRadius = 5.0;

  /// The drop's outline in its 12 x 16 box.
  static Path dropPath() => Path()
    ..moveTo(6, 1)
    ..cubicTo(6, 1, 1, 7.5, 1, 10.5)
    ..arcToPoint(
      const Offset(11, 10.5),
      radius: const Radius.circular(_dropRadius),
      clockwise: false,
    )
    ..cubicTo(11, 7.5, 6, 1, 6, 1)
    ..close();

  /// A shake is two arcs in a 12 x 18 box, ink 2 wide with round ends: the
  /// left one `M2 2Q-2 9 2 16` and `M8 4Q5 9 8 14`, the right one its mirror.
  static const shakeSize = Size(12, 18);
  static const shakeWidth = 2.0;

  /// The left shake's two arcs in its box.
  static Path leftShakePath() => Path()
    ..moveTo(2, 2)
    ..quadraticBezierTo(-2, 9, 2, 16)
    ..moveTo(8, 4)
    ..quadraticBezierTo(5, 9, 8, 14);

  /// The right shake's: `M10 2Q14 9 10 16`, `M4 4Q7 9 4 14`.
  static Path rightShakePath() => Path()
    ..moveTo(10, 2)
    ..quadraticBezierTo(14, 9, 10, 16)
    ..moveTo(4, 4)
    ..quadraticBezierTo(7, 9, 4, 14);

  /// Each character's scene. The times are the app's home motion's; they
  /// draw the same pictures as the originals (`ChX` motion=home), compared
  /// side by side on 12/3.
  static const scenes = {
    'mouse': SafeWarningScene(
      timeMs: 800,
      scale: 1.08,
      origin: Offset(48, -34),
      drop: Offset(116, 60),
      smallDrop: Offset(52, 70),
      shakeLeftX: 4,
      shakeRightX: 138,
      shakeY: 112,
    ),
    'kangaroo': SafeWarningScene(
      timeMs: 800,
      scale: 1.08,
      origin: Offset(48, -34),
      drop: Offset(90, 72),
      smallDrop: Offset(140, 80),
      shakeLeftX: 2,
      shakeRightX: 140,
      shakeY: 112,
    ),
    'bear': SafeWarningScene(
      timeMs: 0,
      scale: 0.95,
      origin: Offset(58, -15),
      drop: Offset(104, 44),
      smallDrop: Offset(34, 58),
      shakeLeftX: 18,
      shakeRightX: 120,
      shakeY: 100,
    ),
    'penguin': SafeWarningScene(
      timeMs: 1300,
      scale: 0.95,
      origin: Offset(58, -15),
      drop: Offset(102, 50),
      smallDrop: Offset(40, 56),
      shakeLeftX: 24,
      shakeRightX: 116,
      shakeY: 100,
    ),
    'seal': SafeWarningScene(
      timeMs: 600,
      scale: 0.95,
      origin: Offset(58, -15),
      drop: Offset(108, 60),
      smallDrop: Offset(30, 66),
      shakeLeftX: 0,
      shakeRightX: 142,
      shakeY: 96,
    ),
  };

  /// The character drawn for [id]: a character a person can pick and that
  /// has a scene, or else the default (`mouse`).
  static String drawnId(String? id) {
    final picked = CharacterRig.standard.selectableOrDefault(id);
    return scenes.containsKey(picked) ? picked : CharacterRig.defaultId;
  }
}

/// Paints [characterId]'s [SafeWarningScene] (an id
/// [SafeWarningScene.drawnId] gives): the floor across the box, then the
/// character, the two drops and the two shakes, the scene in the middle and
/// shrunk by [SafeWarningScene.fit] in a narrow box.
class SafeWarningScenePainter extends CustomPainter {
  const SafeWarningScenePainter({required this.characterId});

  final String characterId;

  @override
  void paint(Canvas canvas, Size size) {
    final scene = SafeWarningScene.scenes[characterId]!;
    final fit = SafeWarningScene.fit(size.width);

    // The floor spans the box, not only the scene.
    const half = SafeWarningScene.floorWidth / 2;
    final floorY = (SafeWarningScene.floorTop + half) * fit;
    canvas.drawLine(
      Offset((SafeWarningScene.floorInset + half) * fit, floorY),
      Offset(size.width - (SafeWarningScene.floorInset + half) * fit, floorY),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.pictogramFloor
        ..strokeWidth = SafeWarningScene.floorWidth * fit
        ..strokeCap = StrokeCap.round,
    );

    canvas
      ..save()
      ..translate(
        (size.width - SafeWarningScene.size.width * fit) / 2,
        (size.height - SafeWarningScene.size.height * fit) / 2,
      )
      ..scale(fit, fit);
    _character(canvas, scene);
    _drop(canvas, scene.place(scene.drop), 1);
    _drop(
      canvas,
      scene.place(scene.smallDrop),
      SafeWarningScene.smallDropScale,
    );
    final shakeTop = scene.place(Offset(0, scene.shakeY)).dy;
    final left = scene.place(Offset(scene.shakeLeftX, 0)).dx;
    final right = scene.place(Offset(scene.shakeRightX, 0)).dx;
    final shake = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.ink
      ..strokeWidth = SafeWarningScene.shakeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      SafeWarningScene.leftShakePath().shift(
        Offset(left - SafeWarningScene.shakeSize.width, shakeTop),
      ),
      shake,
    );
    canvas.drawPath(
      SafeWarningScene.rightShakePath().shift(Offset(right, shakeTop)),
      shake,
    );
    canvas.restore();
  }

  /// The character at [SafeWarningScene.timeMs] of its home motion, drawn
  /// as home draws it (`LobbyCharacterPainter`), in the team lime.
  void _character(Canvas canvas, SafeWarningScene scene) {
    final rig = CharacterRig.standard;
    final motion = CharacterMotionRig.standard;
    final art = rig.art(characterId);
    final home = motion.motionOf(characterId);
    final frame = home.frameAt(scene.timeMs);
    canvas
      ..save()
      ..translate(scene.origin.dx, scene.origin.dy)
      ..scale(scene.scale);
    frame.global.applyTo(canvas, rig.anchorX, rig.anchorY);
    CharacterFigurePainter(
      rig: rig,
      art: art,
      teamColor: AppColors.accent,
      values: frame.pose,
      tags: motion.tagsOf(frame.expression, art.id),
      patches: home.drawPatch,
      flags: home.motion.flags,
      effects: motion.effects,
    ).paint(canvas, Size(rig.boxWidth, rig.boxHeight));
    canvas.restore();
  }

  /// A drop [scale] times its size, its middle at [middle].
  void _drop(Canvas canvas, Offset middle, double scale) {
    const box = SafeWarningScene.dropSize;
    canvas
      ..save()
      ..translate(
        middle.dx - box.width * scale / 2,
        middle.dy - box.height * scale / 2,
      )
      ..scale(scale);
    final path = SafeWarningScene.dropPath();
    canvas
      ..drawPath(path, Paint()..color = AppColors.fever)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.ink
          ..strokeWidth = SafeWarningScene.dropEdge,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SafeWarningScenePainter oldDelegate) =>
      oldDelegate.characterId != characterId;
}
