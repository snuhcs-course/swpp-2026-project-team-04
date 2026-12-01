import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The form analysis screen's body figures (A20 spec 4.4, 4.5): one person
/// at the mean bottom angle of the counted reps, the deepest and the
/// shallowest drawn dotted over it. Drawn at the designs' sizes (`Rp12E`
/// 320 x 152, `RpPA` 320 x 112) and scaled to the width they get.

/// Paints [text] centred on [centre] with a white edge of [edge] all round,
/// as the designs' `paint-order: stroke` labels.
void _outlinedLabel(
  Canvas canvas,
  String text,
  TextStyle style,
  Offset centre, {
  TextScaler textScaler = TextScaler.noScaling,
  double edge = 2,
}) {
  TextPainter layout(Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: style.copyWith(color: color),
    ),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();
  final white = layout(AppColors.card);
  final ink = layout(style.color ?? AppColors.ink);
  final at = centre - Offset(ink.width / 2, ink.height / 2);
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    white.paint(canvas, at + Offset(math.cos(a), math.sin(a)) * edge);
  }
  ink.paint(canvas, at);
  white.dispose();
  ink.dispose();
}

/// A dotted line: round dots [gap] apart, as `stroke-dasharray="1 7"` with
/// a round cap.
void _dotted(Canvas canvas, Offset from, Offset to, Paint paint, double gap) {
  final length = (to - from).distance;
  if (length == 0) return;
  final step = (to - from) / length;
  for (var d = 0.0; d <= length; d += gap) {
    final p = from + step * d;
    canvas.drawLine(p, p + step * 0.01, paint);
  }
}

/// The unit vector at [degrees] above the +x axis (screen y points down).
Offset _up(double degrees) {
  final r = degrees * math.pi / 180;
  return Offset(math.cos(r), -math.sin(r));
}

/// A figure at the design's [designSize], scaled to the width it gets.
class _ScaledFigure extends StatelessWidget {
  const _ScaledFigure({
    required this.designSize,
    required this.painter,
    required this.label,
  });

  final Size designSize;
  final CustomPainter Function(double scale) painter;
  final String label;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = box.maxWidth / designSize.width;
      return Semantics(
        image: true,
        label: label,
        child: SizedBox(
          width: box.maxWidth,
          height: designSize.height * scale,
          child: CustomPaint(painter: painter(scale)),
        ),
      );
    },
  );
}

/// The squat at its mean hip angle (`Rp12E`): a stick person sitting, feet
/// at the middle, facing right; the thigh level, the shin a little back,
/// the torso up from the thigh by [mean]. A lime wedge marks the angle and
/// its number; the deepest and the shallowest reps' torsos are dotted with
/// an arc between them.
class ReportHipFigure extends StatelessWidget {
  const ReportHipFigure({
    super.key,
    required this.mean,
    required this.deepest,
    required this.shallowest,
  });

  final double mean;
  final double deepest;
  final double shallowest;

  static const designSize = Size(320, 152);

  @override
  Widget build(BuildContext context) => _ScaledFigure(
    designSize: designSize,
    label: '앉은 각도 ${deepest.round()}도에서 ${shallowest.round()}도 사이',
    painter: (scale) => ReportHipPainter(
      mean: mean,
      deepest: deepest,
      shallowest: shallowest,
      scale: scale,
      labelStyle: Theme.of(context).textTheme.logBarValue,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    ),
  );
}

/// Paints [ReportHipFigure] in the design's coordinates.
class ReportHipPainter extends CustomPainter {
  ReportHipPainter({
    required this.mean,
    required this.deepest,
    required this.shallowest,
    required this.scale,
    required this.labelStyle,
    this.textScaler = TextScaler.noScaling,
  });

  final double mean;
  final double deepest;
  final double shallowest;
  final double scale;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  /// The floor's line and where the feet stand on it.
  static const floorY = 145.5;
  static const ankle = Offset(150, 145);

  /// The 1.25 × body: torso, thigh, shin, foot and arm.
  static const torso = 57.5;
  static const thigh = 47.5;
  static const foot = 15.0;
  static const headRadius = 11.25;

  /// The shin runs from the knee 7 back and 49.5 down to the ankle (50).
  static const shin = Offset(-7, 49.5);

  /// The arm, from the shoulder, forward and a little down (37.5).
  static const arm = Offset(37.42, 2.49);

  static const wedgeRadius = 22.0;
  static const arcRadius = 31.0;
  static const labelDistance = 44.0;

  static Offset get knee => ankle - shin;
  static Offset get hip => knee - const Offset(thigh, 0);

  /// The shoulder for a torso [degrees] up from the thigh.
  static Offset shoulderAt(double degrees) => hip + _up(degrees) * torso;

  /// The angle's number, centred on the wedge's middle direction.
  static Offset labelCentre(double degrees) =>
      hip + _up(degrees / 2) * labelDistance;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(scale);
    final w = size.width / scale;
    canvas.drawLine(
      const Offset(0, floorY),
      Offset(w, floorY),
      Paint()..color = AppColors.border,
    );
    final dots = Paint()
      ..color = AppColors.inactive
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final degrees in [deepest, shallowest]) {
      _dotted(canvas, hip, shoulderAt(degrees), dots, 8);
    }
    final wedge = Path()
      ..moveTo(hip.dx, hip.dy)
      ..arcTo(
        Rect.fromCircle(center: hip, radius: wedgeRadius),
        0,
        -mean * math.pi / 180,
        false,
      )
      ..close();
    canvas
      ..drawPath(wedge, Paint()..color = AppColors.accent)
      ..drawPath(
        wedge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.ink,
      )
      ..drawArc(
        Rect.fromCircle(center: hip, radius: arcRadius),
        -deepest * math.pi / 180,
        -(shallowest - deepest) * math.pi / 180,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = AppColors.ink,
      );
    final shoulder = shoulderAt(mean);
    final body = Path()
      ..moveTo(ankle.dx + foot, ankle.dy)
      ..lineTo(ankle.dx, ankle.dy)
      ..lineTo(knee.dx, knee.dy)
      ..lineTo(hip.dx, hip.dy)
      ..lineTo(shoulder.dx, shoulder.dy);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.ink;
    canvas
      ..drawPath(body, ink)
      ..drawLine(shoulder, shoulder + arm, ink..strokeWidth = 6);
    final head = shoulder + _up(mean) * (headRadius + 5);
    canvas
      ..drawCircle(head, headRadius, Paint()..color = AppColors.card)
      ..drawCircle(
        head,
        headRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = AppColors.ink,
      );
    _outlinedLabel(
      canvas,
      '${mean.round()}°',
      labelStyle,
      labelCentre(mean),
      textScaler: textScaler,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ReportHipPainter old) =>
      old.mean != mean ||
      old.deepest != deepest ||
      old.shallowest != shallowest ||
      old.scale != scale ||
      old.labelStyle != labelStyle ||
      old.textScaler != textScaler;
}

/// The push-up at its mean elbow angle (`RpPA`): the bottom pose from the
/// side, head at the left; the hand on the floor under the shoulder, the
/// elbow folded back toward the feet. The arm is ink and the body grey, so
/// the arm reads first. The deepest and the shallowest reps' upper arms are
/// dotted with an arc between them.
class ReportElbowFigure extends StatelessWidget {
  const ReportElbowFigure({
    super.key,
    required this.mean,
    required this.deepest,
    required this.shallowest,
  });

  final double mean;
  final double deepest;
  final double shallowest;

  static const designSize = Size(320, 112);

  @override
  Widget build(BuildContext context) => _ScaledFigure(
    designSize: designSize,
    label: '팔꿈치 각도 ${deepest.round()}도에서 ${shallowest.round()}도 사이',
    painter: (scale) => ReportElbowPainter(
      mean: mean,
      deepest: deepest,
      shallowest: shallowest,
      scale: scale,
      labelStyle: Theme.of(context).textTheme.logBarValue,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    ),
  );
}

/// Paints [ReportElbowFigure] in the design's coordinates.
class ReportElbowPainter extends CustomPainter {
  ReportElbowPainter({
    required this.mean,
    required this.deepest,
    required this.shallowest,
    required this.scale,
    required this.labelStyle,
    this.textScaler = TextScaler.noScaling,
  });

  final double mean;
  final double deepest;
  final double shallowest;
  final double scale;
  final TextStyle labelStyle;
  final TextScaler textScaler;

  static const floorY = 104.5;
  static const hand = Offset(80, 104);

  /// The 1.15 × arm.
  static const upperArm = 55.2;
  static const forearm = 52.9;

  /// The body runs from the shoulder 235.75 to the feet, at y 102.
  static const bodyLength = 235.75;
  static const feetY = 102.0;
  static const headOffset = Offset(-17.2, -9.2);
  static const headRadius = 10.35;
  static const shoulderRadius = 5.25;
  static const palmBack = 13.8;
  static const palmFront = 6.9;

  static const wedgeRadius = 20.0;
  static const arcRadius = 29.0;
  static const labelDistance = 44.0;

  /// The hand-to-shoulder distance for an elbow at [degrees] (the law of
  /// cosines).
  static double reach(double degrees) => math.sqrt(
    upperArm * upperArm +
        forearm * forearm -
        2 * upperArm * forearm * math.cos(degrees * math.pi / 180),
  );

  /// The shoulder, right over the hand.
  static Offset shoulderAt(double degrees) =>
      Offset(hand.dx, hand.dy - reach(degrees));

  /// The elbow, folded back toward the feet (right of the hand).
  static Offset elbowAt(double degrees) {
    final d = reach(degrees);
    final along = (upperArm * upperArm - forearm * forearm + d * d) / (2 * d);
    final out = math.sqrt(math.max(0, upperArm * upperArm - along * along));
    final shoulder = shoulderAt(degrees);
    return Offset(shoulder.dx + out, shoulder.dy + along);
  }

  /// The forearm's direction, from the elbow to the hand, in radians.
  static double forearmAngle(double degrees) {
    final e = elbowAt(degrees);
    return math.atan2(hand.dy - e.dy, hand.dx - e.dx);
  }

  /// The upper arm's end for an elbow of [degrees], the forearm kept.
  static Offset upperArmEnd(double degrees, {required double meanDegrees}) {
    final a = forearmAngle(meanDegrees) + degrees * math.pi / 180;
    return elbowAt(meanDegrees) + Offset(math.cos(a), math.sin(a)) * upperArm;
  }

  /// The drawing's highest point before [fit]: the head's edge, the
  /// shoulder or a dotted arm's end, whichever is higher.
  static double top(double mean, double deepest, double shallowest) {
    final shoulder = shoulderAt(mean);
    return [
      shoulder.dy + headOffset.dy - headRadius - _headEdge / 2,
      shoulder.dy - shoulderRadius,
      for (final degrees in [deepest, shallowest])
        upperArmEnd(degrees, meanDegrees: mean).dy - _dotWidth / 2,
    ].reduce(math.min);
  }

  /// How much the person is shrunk toward the hand on the floor so that a
  /// wide mean angle, whose shoulder stands higher, keeps the head inside
  /// the box (it would cover the verdict above from about 125°); 1 when
  /// it already fits.
  static double fit(double mean, double deepest, double shallowest) {
    final high = top(mean, deepest, shallowest);
    return high >= 0 ? 1 : floorY / (floorY - high);
  }

  static const _headEdge = 4.5;
  static const _dotWidth = 5.0;

  /// The angle's number, on the wedge's middle direction.
  static Offset labelCentre(double degrees) {
    final a = forearmAngle(degrees) + degrees / 2 * math.pi / 180;
    return elbowAt(degrees) + Offset(math.cos(a), math.sin(a)) * labelDistance;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(scale);
    final w = size.width / scale;
    canvas.drawLine(
      const Offset(0, floorY),
      Offset(w, floorY),
      Paint()..color = AppColors.border,
    );
    final fit = ReportElbowPainter.fit(mean, deepest, shallowest);
    if (fit < 1) {
      canvas
        ..translate(hand.dx, floorY)
        ..scale(fit)
        ..translate(-hand.dx, -floorY);
    }
    final shoulder = shoulderAt(mean);
    final elbow = elbowAt(mean);
    final grey = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.inactive;
    canvas.drawLine(
      shoulder,
      Offset(shoulder.dx + bodyLength, feetY),
      grey..strokeWidth = 5.5,
    );
    final head = shoulder + headOffset;
    canvas
      ..drawCircle(head, headRadius, Paint()..color = AppColors.card)
      ..drawCircle(head, headRadius, grey..strokeWidth = _headEdge);
    final dots = Paint()
      ..color = AppColors.inactive
      ..strokeWidth = _dotWidth
      ..strokeCap = StrokeCap.round;
    for (final degrees in [deepest, shallowest]) {
      _dotted(canvas, elbow, upperArmEnd(degrees, meanDegrees: mean), dots, 8);
    }
    final start = forearmAngle(mean);
    final wedge = Path()
      ..moveTo(elbow.dx, elbow.dy)
      ..arcTo(
        Rect.fromCircle(center: elbow, radius: wedgeRadius),
        start,
        mean * math.pi / 180,
        false,
      )
      ..close();
    canvas
      ..drawPath(wedge, Paint()..color = AppColors.accent)
      ..drawPath(
        wedge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.ink,
      )
      ..drawArc(
        Rect.fromCircle(center: elbow, radius: arcRadius),
        start + deepest * math.pi / 180,
        (shallowest - deepest) * math.pi / 180,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = AppColors.ink,
      );
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.ink;
    canvas
      ..drawLine(
        Offset(hand.dx - palmBack, hand.dy),
        Offset(hand.dx + palmFront, hand.dy),
        ink..strokeWidth = 6,
      )
      ..drawPath(
        Path()
          ..moveTo(hand.dx, hand.dy)
          ..lineTo(elbow.dx, elbow.dy)
          ..lineTo(shoulder.dx, shoulder.dy),
        ink..strokeWidth = 7,
      )
      ..drawCircle(shoulder, shoulderRadius, Paint()..color = AppColors.ink);
    _outlinedLabel(
      canvas,
      '${mean.round()}°',
      labelStyle,
      labelCentre(mean),
      textScaler: textScaler,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ReportElbowPainter old) =>
      old.mean != mean ||
      old.deepest != deepest ||
      old.shallowest != shallowest ||
      old.scale != scale ||
      old.labelStyle != labelStyle ||
      old.textScaler != textScaler;
}

/// The three numbers under a figure: 가장 깊게, 평균, 가장 얕게, each in
/// degrees, centred in thirds.
class ReportAngleNumbers extends StatelessWidget {
  const ReportAngleNumbers({
    super.key,
    required this.deepest,
    required this.mean,
    required this.shallowest,
  });

  final int deepest;
  final int mean;
  final int shallowest;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(String name, int value) => Expanded(
      child: Column(
        children: [
          Text(
            name,
            style: text.statsAxis.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: _gap),
          Text('$value°', style: text.archiveScore),
        ],
      ),
    );
    return ExcludeSemantics(
      child: Row(
        children: [
          cell('가장 깊게', deepest),
          const SizedBox(width: AppSpacing.s8),
          cell('평균', mean),
          const SizedBox(width: AppSpacing.s8),
          cell('가장 얕게', shallowest),
        ],
      ),
    );
  }

  static const _gap = 2.0;
}

/// "점선: …" with a short grey dotted line in front.
class ReportDottedLegend extends StatelessWidget {
  const ReportDottedLegend(this.words, {super.key});

  final String words;

  static const _line = Size(16, 2);
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        SizedBox.fromSize(
          size: _line,
          child: const CustomPaint(painter: _DottedLegendPainter()),
        ),
        const SizedBox(width: _gap),
        Expanded(
          child: Text(
            words,
            style: Theme.of(context).textTheme.coachSmall
                .copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    ),
  );
}

class _DottedLegendPainter extends CustomPainter {
  const _DottedLegendPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.inactive
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    for (var x = 1.0; x < size.width; x += 4) {
      canvas.drawLine(Offset(x, y), Offset(x + 0.01, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DottedLegendPainter oldDelegate) => false;
}
