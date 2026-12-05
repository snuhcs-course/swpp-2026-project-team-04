import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/report_figures.dart';

Matcher _near(Offset expected, [double within = 0.15]) => predicate<Offset>(
  (o) => (o - expected).distance <= within,
  'within $within of $expected',
);

Future<void> _pump(WidgetTester tester, Widget child, {double width = 320}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

void main() {
  group("the hip figure, against the design's drawing (Rp12E)", () {
    test('the legs: ankle, knee and hip where the design puts them', () {
      expect(ReportHipPainter.knee, _near(const Offset(157, 95.5)));
      expect(ReportHipPainter.hip, _near(const Offset(109.5, 95.5)));
      // The shin is 50 long, a little back from the knee.
      expect((ReportHipPainter.shin).distance, closeTo(50, 0.01));
    });

    test('the torso at the mean angle, and the deepest and shallowest', () {
      expect(ReportHipPainter.shoulderAt(51), _near(const Offset(145.6, 50.8)));
      expect(ReportHipPainter.shoulderAt(43), _near(const Offset(151.5, 56.3)));
      expect(ReportHipPainter.shoulderAt(67), _near(const Offset(131.9, 42.6)));
    });

    test("the angle's number sits 44 out on the wedge's middle", () {
      final c = ReportHipPainter.labelCentre(51);
      expect((c - ReportHipPainter.hip).distance, closeTo(44, 1e-9));
      expect(c, _near(const Offset(149.2, 76.4), 1));
    });

    test('it draws the lime wedge, the ink body and the white head', () {
      final painter = ReportHipPainter(
        mean: 51,
        deepest: 43,
        shallowest: 67,
        scale: 1,
        labelStyle: const TextStyle(),
      );
      expect(
        (Canvas c) => painter.paint(c, ReportHipFigure.designSize),
        paints
          ..line(color: AppColors.border)
          ..path(color: AppColors.accent)
          ..path(color: AppColors.ink, strokeWidth: 1.5)
          ..arc(color: AppColors.ink, strokeWidth: 2)
          ..path(color: AppColors.ink, strokeWidth: 7)
          ..line(color: AppColors.ink, strokeWidth: 6)
          ..circle(radius: ReportHipPainter.headRadius, color: AppColors.card),
      );
    });

    testWidgets('it scales to its width, the height with it', (tester) async {
      await _pump(
        tester,
        const ReportHipFigure(mean: 51, deepest: 43, shallowest: 67),
        width: 280,
      );
      expect(
        tester.getSize(find.byType(ReportHipFigure)),
        const Size(280, 152 * 280 / 320),
      );
      expect(find.bySemanticsLabel('앉은 각도 43도에서 67도 사이'), findsOneWidget);
    });
  });

  group("the elbow figure, against the design's drawing (RpPA)", () {
    test('the hand under the shoulder; the elbow folded back at the mean', () {
      expect(ReportElbowPainter.reach(88), closeTo(75.1, 0.1));
      expect(ReportElbowPainter.shoulderAt(88), _near(const Offset(80, 28.9)));
      expect(ReportElbowPainter.elbowAt(88), _near(const Offset(118.9, 68.1)));
      // The arm's lengths hold at any angle.
      for (final degrees in [70.0, 90.0, 120.0]) {
        final e = ReportElbowPainter.elbowAt(degrees);
        expect(
          (e - ReportElbowPainter.shoulderAt(degrees)).distance,
          closeTo(ReportElbowPainter.upperArm, 1e-6),
        );
        expect(
          (e - ReportElbowPainter.hand).distance,
          closeTo(ReportElbowPainter.forearm, 1e-6),
        );
        expect(e.dx, greaterThan(ReportElbowPainter.hand.dx));
      }
    });

    test('the deepest and shallowest upper arms turn about the elbow', () {
      expect(
        ReportElbowPainter.upperArmEnd(83, meanDegrees: 88),
        _near(const Offset(76.7, 32.4), 0.3),
      );
      expect(
        ReportElbowPainter.upperArmEnd(94, meanDegrees: 88),
        _near(const Offset(84.3, 25.0), 0.3),
      );
    });

    test("the angle's number sits 44 out on the wedge's middle", () {
      final c = ReportElbowPainter.labelCentre(88);
      expect((c - ReportElbowPainter.elbowAt(88)).distance, closeTo(44, 1e-9));
      expect(c.dx, closeTo(74.9, 0.5));
    });

    test('the arm in ink over the grey body', () {
      final painter = ReportElbowPainter(
        mean: 88,
        deepest: 83,
        shallowest: 94,
        scale: 1,
        labelStyle: const TextStyle(),
      );
      expect(
        (Canvas c) => painter.paint(c, ReportElbowFigure.designSize),
        paints
          ..line(color: AppColors.border)
          ..line(color: AppColors.inactive, strokeWidth: 5.5)
          ..circle(color: AppColors.card)
          ..circle(color: AppColors.inactive, strokeWidth: 4.5)
          ..path(color: AppColors.accent)
          ..path(color: AppColors.ink, strokeWidth: 1.5)
          ..arc(color: AppColors.ink, strokeWidth: 2)
          ..line(color: AppColors.ink, strokeWidth: 6)
          ..path(color: AppColors.ink, strokeWidth: 7)
          ..circle(radius: ReportElbowPainter.shoulderRadius),
      );
    });

    test('a wide mean angle shrinks the person toward the hand so the head '
        "stays inside the box; the design's 88° is drawn as it is", () {
      const floor = ReportElbowPainter.floorY;
      expect(ReportElbowPainter.fit(88, 83, 94), 1);
      expect(ReportElbowPainter.top(88, 83, 94), greaterThanOrEqualTo(0));
      // A push-up counted at 130°: its head would start 18 above the box.
      final top = ReportElbowPainter.top(130, 120, 140);
      expect(top, lessThan(-15));
      final fit = ReportElbowPainter.fit(130, 120, 140);
      expect(fit, lessThan(1));
      expect(floor - (floor - top) * fit, closeTo(0, 1e-9));
      expect(
        (Canvas c) => ReportElbowPainter(
          mean: 130,
          deepest: 120,
          shallowest: 140,
          scale: 1,
          labelStyle: const TextStyle(),
        ).paint(c, ReportElbowFigure.designSize),
        paints
          ..line(color: AppColors.border)
          ..translate(x: ReportElbowPainter.hand.dx, y: floor)
          ..scale()
          ..translate(x: -ReportElbowPainter.hand.dx, y: -floor)
          ..line(color: AppColors.inactive, strokeWidth: 5.5),
      );
    });
  });

  testWidgets('the three numbers: 가장 깊게, 평균, 가장 얕게 in degrees', (tester) async {
    await _pump(
      tester,
      const ReportAngleNumbers(deepest: 43, mean: 51, shallowest: 67),
    );
    for (final words in ['가장 깊게', '평균', '가장 얕게', '43°', '51°', '67°']) {
      expect(find.text(words), findsOneWidget);
    }
    final value = tester.widget<Text>(find.text('51°')).style!;
    expect((value.fontFamily, value.fontSize), (AppFonts.number, 18.0));
  });

  testWidgets('the dotted legend: a short grey dotted line and its words', (
    tester,
  ) async {
    await _pump(tester, const ReportDottedLegend('점선: 가장 깊게 · 가장 얕게 앉은 회'));
    expect(find.text('점선: 가장 깊게 · 가장 얕게 앉은 회'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('점선: 가장 깊게 · 가장 얕게 앉은 회')).style!.color,
      AppColors.textSecondary,
    );
  });

  test('a shallow angle at a smaller scale paints without error', () {
    final recorder = PictureRecorder();
    ReportHipPainter(
      mean: 30,
      deepest: 20,
      shallowest: 40,
      scale: 0.9,
      labelStyle: const TextStyle(),
    ).paint(Canvas(recorder), const Size(288, 136.8));
    recorder.endRecording().dispose();
  });
}
