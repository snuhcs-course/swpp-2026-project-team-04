import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/archive_chart.dart';

import 'battle_test_support.dart';

void main() {
  setUpAll(loadBattleFonts);

  group('the trend chart layout (P13)', () {
    const size = Size(350, 150);

    test('one point in the middle of each slot, oldest left', () {
      final points = TrendChartLayout.points([10, 20, 40], size);
      expect(points.map((p) => p.dx), [
        closeTo(350 / 6, 0.001),
        closeTo(350 / 2, 0.001),
        closeTo(350 * 5 / 6, 0.001),
      ]);
    });

    test('the highest at the top line, zero at the base line', () {
      final points = TrendChartLayout.points([0, 40], size);
      expect(points.first.dy, size.height - TrendChartLayout.padBottom);
      expect(points.last.dy, TrendChartLayout.padTop);
    });

    test('all zero stays on the base line; no values, no points', () {
      expect(
        TrendChartLayout.points([0, 0], size).map((p) => p.dy),
        everyElement(size.height - TrendChartLayout.padBottom),
      );
      expect(TrendChartLayout.points([], size), isEmpty);
    });

    test('the mean', () {
      expect(TrendChartLayout.mean([60, 110, 15]), closeTo(61.67, 0.01));
      expect(TrendChartLayout.mean([]), 0);
    });
  });

  group('the painter', () {
    ArchiveTrendPainter painter(List<int> values) => ArchiveTrendPainter(
      values: values,
      labelStyle: const TextStyle(color: AppColors.ink),
      meanStyle: const TextStyle(color: AppColors.textSecondary),
    );

    testWidgets('paints one, several or no values', (tester) async {
      for (final values in [
        [110],
        [110, 170, 0, 35, 15],
        <int>[],
      ]) {
        await tester.pumpWidget(
          Center(
            child: SizedBox(
              width: 350,
              height: 150,
              child: CustomPaint(painter: painter(values)),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });

    test('repaints only when the values or styles change', () {
      expect(painter([1, 2]).shouldRepaint(painter([1, 2])), isFalse);
      expect(painter([1, 2]).shouldRepaint(painter([1, 3])), isTrue);
      expect(
        painter([1]).shouldRepaint(
          ArchiveTrendPainter(
            values: const [1],
            labelStyle: const TextStyle(color: AppColors.warning),
            meanStyle: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        isTrue,
      );
    });
  });

  group('the bar chart (A18 spec 5)', () {
    test('slots at most 100 wide, centred together; bars at most 48', () {
      expect(BarChartLayout.centers(2, 316), [108, 208]);
      expect(BarChartLayout.barWidth(2, 316), 48);
      // Many bars share the room inside the sides, narrower.
      final many = BarChartLayout.centers(20, 316);
      expect(many.first, closeTo(14 + 288 / 40, 1e-9));
      expect(BarChartLayout.barWidth(20, 316), closeTo(288 / 20 * 0.6, 1e-9));
      expect(BarChartLayout.centers(0, 316), isEmpty);
    });

    test('the highest bar is 108 high on the base line at 150; zero and '
        'below stay on it', () {
      expect(BarChartLayout.top(620, 620), 150 - 108);
      expect(
        BarChartLayout.top(140, 620),
        closeTo(150 - 140 / 620 * 108, 1e-9),
      );
      expect(BarChartLayout.top(0, 620), 150);
      expect(BarChartLayout.top(-5, 620), 150);
      expect(BarChartLayout.top(3, 0), 150);
    });

    ArchiveBarPainter bars(List<num> values) => ArchiveBarPainter(
      values: values,
      valueStyle: const TextStyle(color: AppColors.ink),
      meanStyle: const TextStyle(color: AppColors.textSecondary),
    );

    testWidgets('the newest bar lime, the others ink; the base line and the '
        'mean in ink', (tester) async {
      await tester.pumpWidget(
        Center(
          child: SizedBox(
            width: 316,
            height: 200,
            child: CustomPaint(painter: bars([140, 620])),
          ),
        ),
      );
      final chart = find.byType(CustomPaint).last;
      expect(
        chart,
        paints
          ..rect(color: AppColors.ink)
          ..rrect(color: AppColors.ink)
          ..rrect(color: AppColors.accent),
      );
      for (final values in [
        <num>[],
        [0, 0],
        [12.5],
      ]) {
        await tester.pumpWidget(
          Center(
            child: SizedBox(
              width: 316,
              height: 200,
              child: CustomPaint(painter: bars(values)),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });

    test('repaints only when the values or styles change', () {
      expect(bars([1, 2]).shouldRepaint(bars([1, 2])), isFalse);
      expect(bars([1, 2]).shouldRepaint(bars([1, 3])), isTrue);
    });

    group('"평균 N" keeps clear of the bars and their values', () {
      const label = Size(60, 14);
      const width = 316.0;
      const meanY = 90.0;
      // The design's place: over the line, its right edge 14 from the side.
      final design = const Offset(316 - 14 - 60, 90 - 18) & label;

      test('with nothing in the way it sits where the design puts it', () {
        expect(
          ArchiveBarPainter.meanLabelRect(
            label: label,
            meanY: meanY,
            width: width,
            taken: const [],
          ),
          design,
        );
      });

      test('a value on that place moves it under the line at the right; '
          'then over and under it at the left; with no clear place, the '
          "design's", () {
        Rect at({required List<Rect> taken}) => ArchiveBarPainter.meanLabelRect(
          label: label,
          meanY: meanY,
          width: width,
          taken: taken,
        );
        // The newest bar's value right on the design's place.
        final value = const Rect.fromLTWH(250, 70, 40, 14);
        final under = const Offset(316 - 14 - 60, 90 + 4) & label;
        expect(at(taken: [value]), under);
        // Its bar under the line too.
        final bar = const Rect.fromLTRB(245, 92, 288, 150);
        final leftOver = const Offset(14, 90 - 18) & label;
        expect(at(taken: [value, bar]), leftOver);
        // Another value at the left's top.
        final first = const Rect.fromLTWH(30, 74, 40, 14);
        final leftUnder = const Offset(14, 90 + 4) & label;
        expect(at(taken: [value, bar, first]), leftUnder);
        // Everything taken.
        final low = const Rect.fromLTWH(20, 96, 40, 14);
        expect(at(taken: [value, bar, first, low]), design);
      });

      test(
        'a place under the base line is not taken: with the mean near '
        'the base and its right taken, it goes over the line at the left',
        () {
          // Under the line at the right would end at 158, past the base at 150.
          const nearBase = 140.0;
          final rightOver = const Offset(316 - 14 - 60, 140 - 18) & label;
          final place = ArchiveBarPainter.meanLabelRect(
            label: label,
            meanY: nearBase,
            width: width,
            taken: [rightOver.deflate(2)],
          );
          expect(place, const Offset(14, 140 - 18) & label);
          expect(place.bottom, lessThanOrEqualTo(BarChartLayout.base));
        },
      );

      test('a place outside the chart is not taken: too near the top, it '
          'goes under the line', () {
        expect(
          ArchiveBarPainter.meanLabelRect(
            label: label,
            meanY: 10,
            width: width,
            taken: const [],
          ),
          const Offset(316 - 14 - 60, 10 + 4) & label,
        );
      });

      /// The size [text] takes in [style], as the painter lays it out.
      Size sizeOf(String text, TextStyle style) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.ltr,
        )..layout();
        final size = painter.size;
        painter.dispose();
        return size;
      }

      /// The boxes of the texts [values]' chart draws, in order (the bars'
      /// values, then "평균 N"), and of its bars. The painter disposes each
      /// paragraph once drawn, so only where it went is recorded; the size
      /// comes from the same text and style laid out again.
      Future<(List<Rect>, List<Rect>)> drawn(
        WidgetTester tester,
        List<num> values,
      ) async {
        // The app's styles, so the texts take the room they take on a phone.
        final text = AppTheme.light.textTheme;
        final painter = ArchiveBarPainter(
          values: values,
          valueStyle: text.logBarValue,
          meanStyle: text.logAverage.copyWith(color: AppColors.textSecondary),
        );
        await tester.pumpWidget(
          Center(
            child: SizedBox(
              width: width,
              height: 200,
              child: CustomPaint(painter: painter),
            ),
          ),
        );
        final at = <Offset>[];
        final shapes = <Rect>[];
        expect(
          find.byType(CustomPaint).last,
          paints..everything((method, args) {
            if (method == #drawParagraph) {
              at.add(args[1] as Offset);
            } else if (method == #drawRRect) {
              shapes.add((args[0] as RRect).outerRect);
            }
            return true;
          }),
        );
        final mean = TrendChartLayout.mean(values);
        final sizes = [
          for (final v in values) sizeOf(painter.format(v), painter.valueStyle),
          sizeOf('평균 ${painter.format(mean)}', painter.meanStyle),
        ];
        expect(at, hasLength(sizes.length));
        return ([for (final (i, o) in at.indexed) o & sizes[i]], shapes);
      }

      testWidgets('drawn: the newest value near the mean (150, 185, 490, '
          '240: 평균 266) no longer sits on "평균 N"', (tester) async {
        final (texts, shapes) = await drawn(tester, [150, 185, 490, 240]);
        expect(texts, hasLength(5));
        final mean = texts.last;
        expect(mean.top, greaterThanOrEqualTo(0));
        expect(mean.bottom, lessThanOrEqualTo(BarChartLayout.base));
        for (final other in [...texts.take(4), ...shapes]) {
          expect(mean.overlaps(other), isFalse, reason: '$mean on $other');
        }
      });

      testWidgets("drawn: the design's two bars keep the design's place", (
        tester,
      ) async {
        final (texts, _) = await drawn(tester, [140, 620]);
        final mean = texts.last;
        expect(mean.right, closeTo(width - 14, 0.5));
        final meanY = BarChartLayout.top((140 + 620) / 2, 620);
        expect(mean.top, closeTo(meanY - ArchiveBarPainter.meanGap, 1e-9));
      });
    });
  });

  group('the pictograms (A18 spec 5)', () {
    testWidgets('each draws in its 24 box, scaled to its size', (tester) async {
      for (final pictogram in ArchivePictogram.values) {
        await tester.pumpWidget(
          Center(child: ArchivePictogramView(pictogram, size: 28)),
        );
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(CustomPaint).last),
          const Size(28, 28),
        );
      }
      await tester.pumpWidget(
        const Center(child: ArchivePictogramView(ArchivePictogram.crown)),
      );
      expect(
        find.byType(CustomPaint).last,
        paints..path(color: AppColors.warning),
      );
    });

    test('repaints only when the picture or its colors change', () {
      const a = ArchivePictogramPainter(ArchivePictogram.flame);
      expect(
        a.shouldRepaint(const ArchivePictogramPainter(ArchivePictogram.flame)),
        isFalse,
      );
      expect(
        a.shouldRepaint(
          const ArchivePictogramPainter(ArchivePictogram.dumbbell),
        ),
        isTrue,
      );
      expect(
        a.shouldRepaint(
          const ArchivePictogramPainter(
            ArchivePictogram.flame,
            color: AppColors.accent,
          ),
        ),
        isTrue,
      );
    });
  });
}
