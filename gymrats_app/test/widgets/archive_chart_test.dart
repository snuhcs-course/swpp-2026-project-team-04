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

  group('the bar chart (A16 spec 5)', () {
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
  });

  group('the pictograms (A16 spec 5)', () {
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
