import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/feedback_charts.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Center(child: SizedBox(width: 300, child: child)),
  ),
);

BarChartData _bars(WidgetTester tester) =>
    tester.widget<BarChart>(find.byType(BarChart)).data;

void main() {
  group('feedbackSeconds', () {
    test('a whole number has no decimal, a slice of a KO round has one', () {
      expect(feedbackSeconds(5), '5');
      expect(feedbackSeconds(30), '30');
      expect(feedbackSeconds(0), '0');
      expect(feedbackSeconds(17 / 6), '2.8');
      expect(feedbackSeconds(17 / 6 * 3), '8.5');
      expect(feedbackSeconds(4.96), '5');
    });
  });

  group('FeedbackPacePlot', () {
    testWidgets('a lime bar with an ink edge per slice; an empty slice has '
        'no edge', (tester) async {
      await tester.pumpWidget(
        _host(
          const FeedbackPacePlot(buckets: [2, 0, 1, 0, 0, 3], sliceSeconds: 5),
        ),
      );
      final data = _bars(tester);
      expect(data.maxY, 3);
      final rods = [for (final g in data.barGroups) g.barRods.single];
      expect(rods.map((r) => r.toY), [2, 0, 1, 0, 0, 3]);
      for (final rod in rods) {
        expect(rod.color, AppColors.accent);
        expect(rod.width, 16);
        expect(
          rod.borderRadius,
          const BorderRadius.vertical(top: Radius.circular(AppRadius.mark)),
        );
      }
      expect(
        rods[0].borderSide,
        const BorderSide(color: AppColors.ink, width: 1.5),
      );
      expect(rods[1].borderSide.width, 0);
    });

    testWidgets('the scale shows at least 2', (tester) async {
      await tester.pumpWidget(
        _host(
          const FeedbackPacePlot(buckets: [1, 0, 0, 0, 0, 0], sliceSeconds: 5),
        ),
      );
      expect(_bars(tester).maxY, 2);
    });

    testWidgets('each bar is labelled with its slice start', (tester) async {
      await tester.pumpWidget(
        _host(
          const FeedbackPacePlot(
            buckets: [1, 1, 1, 1, 1, 1],
            sliceSeconds: 17 / 6,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      for (final label in ['0s', '2.8s', '5.7s', '8.5s', '11.3s', '14.2s']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });
  });

  group('FeedbackRejectMark', () {
    test('its square hangs from the top of the mark, swatch-sized', () {
      expect(
        FeedbackRejectMark.box(const Offset(20, 6)),
        const Rect.fromLTWH(15, 6, 10, 10),
      );
      const mark = FeedbackRejectMark();
      expect(mark.getSize(const FlSpot(0, 0)), const Size.square(10));
      expect(mark.mainColor, AppColors.warning);
      expect(
        mark.lerp(mark, const FeedbackRejectMark(), 0.5),
        isA<FeedbackRejectMark>(),
      );
      expect(mark, const FeedbackRejectMark());
    });

    testWidgets('it paints amber, then a 1.5 ink edge inside', (tester) async {
      await tester.pumpWidget(
        CustomPaint(painter: _MarkPainter(), size: const Size(40, 40)),
      );
      final square = RRect.fromRectAndRadius(
        const Rect.fromLTWH(15, 0, 10, 10),
        const Radius.circular(AppRadius.mark),
      );
      expect(
        find.byType(CustomPaint),
        paints
          ..rrect(rrect: square, color: AppColors.warning)
          ..rrect(
            rrect: square.deflate(0.75),
            color: AppColors.ink,
            style: PaintingStyle.stroke,
            strokeWidth: 1.5,
          ),
      );
    });
  });
}

/// Draws one reject mark with its top at (20, 0).
class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => const FeedbackRejectMark().draw(
    canvas,
    const FlSpot(0, 0),
    const Offset(20, 0),
  );

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
