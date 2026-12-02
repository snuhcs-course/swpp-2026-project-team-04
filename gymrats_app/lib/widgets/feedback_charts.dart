import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Seconds as the feedback screen writes them: "5" for a whole number, one
/// decimal otherwise ("2.8"), since a KO round cuts its slices short.
String feedbackSeconds(double seconds) {
  final tenths = (seconds * 10).round();
  return tenths % 10 == 0
      ? '${tenths ~/ 10}'
      : (tenths / 10).toStringAsFixed(1);
}

/// Counted reps in each slice of the round (BFeedback): lime bars with an
/// ink edge; an empty slice has no bar.
class FeedbackPacePlot extends StatelessWidget {
  const FeedbackPacePlot({
    super.key,
    required this.buckets,
    required this.sliceSeconds,
  });

  /// Counted reps per slice, from the view model.
  final List<int> buckets;
  final double sliceSeconds;

  static const double height = 160;
  static const double _barWidth = 16;
  static const double _barEdge = 1.5;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.feedbackAxis;
    final peak = buckets.fold(0, math.max);
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: math.max(2, peak).toDouble(),
          barGroups: [
            for (var i = 0; i < buckets.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: buckets[i].toDouble(),
                    color: AppColors.accent,
                    width: _barWidth,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.mark),
                    ),
                    borderSide: buckets[i] == 0
                        ? BorderSide.none
                        : const BorderSide(
                            color: AppColors.ink,
                            width: _barEdge,
                          ),
                  ),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 22,
                getTitlesWidget: (value, meta) => _label(
                  '${feedbackSeconds(value * sliceSeconds)}s',
                  style,
                  meta,
                ),
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (value, meta) =>
                    _label('${value.round()}', style, meta),
              ),
            ),
          ),
          gridData: _grid(1),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(enabled: false),
        ),
      ),
    );
  }
}

/// The amber square with an ink edge hanging from the top of a rejected
/// rep's mark on the depth chart.
class FeedbackRejectMark extends FlDotPainter {
  const FeedbackRejectMark();

  static const double size = AppHighlight.swatchSize;
  static const double _edge = 1.5;

  /// The square's box for a mark at [top]: centered on the mark, hanging
  /// down from the chart's top.
  static Rect box(Offset top) =>
      Rect.fromLTWH(top.dx - size / 2, top.dy, size, size);

  @override
  void draw(Canvas canvas, FlSpot spot, Offset offsetInCanvas) {
    final square = RRect.fromRectAndRadius(
      box(offsetInCanvas),
      const Radius.circular(AppRadius.mark),
    );
    canvas
      ..drawRRect(square, Paint()..color = AppColors.warning)
      ..drawRRect(
        square.deflate(_edge / 2),
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edge,
      );
  }

  @override
  Size getSize(FlSpot spot) => const Size.square(size);

  @override
  Color get mainColor => AppColors.warning;

  @override
  FlDotPainter lerp(FlDotPainter a, FlDotPainter b, double t) => b;

  @override
  List<Object?> get props => const [];
}

/// An axis number. Not scaled with the system text size: it is part of the
/// drawing, and the sentence under the chart says what it shows.
Widget _label(String text, TextStyle style, TitleMeta meta) => SideTitleWidget(
  meta: meta,
  child: Text(text, style: style, textScaler: TextScaler.noScaling),
);

/// The empty room right of the line charts: half a reject square, so a
/// rep at the round's end shows its whole square.
const double feedbackChartRightInset = FeedbackRejectMark.size / 2;

FlGridData _grid(double step) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: step,
  getDrawingHorizontalLine: (_) =>
      const FlLine(color: AppColors.border, strokeWidth: 1),
);
