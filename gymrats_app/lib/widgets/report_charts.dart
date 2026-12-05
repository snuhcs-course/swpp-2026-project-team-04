import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'report_parts.dart';

/// The redrawn reports' charts (A20): the detailed report's bar per form
/// part (`Rp2B`), and the trend over the latest battles with its table
/// (`Rp7A`), which the hold report draws the same way.

/// One part of the form score as a row (`Rp2B`): its name, a bar filled to
/// its value with a mark at the recent mean, its grade pill and its change
/// from the mean. A part not measured is a hatched bar, its name grey.
class ReportAxisRow extends StatelessWidget {
  const ReportAxisRow({
    super.key,
    required this.name,
    required this.value,
    required this.grade,
    required this.gradeLabel,
    this.mean,
    this.change,
  });

  final String name;

  /// 0 to 1; null when not measured.
  final double? value;
  final ReportGrade grade;
  final String gradeLabel;

  /// The recent mean, 0 to 1; null without earlier battles (no mark).
  final double? mean;

  /// The change from the mean in points of 100; null without one.
  final int? change;

  static const nameWidth = 76.0;
  static const pillWidth = 64.0;
  static const changeWidth = 34.0;
  static const gap = 10.0;
  static const barHeight = 12.0;
  static const _barRadius = 6.0;
  static const _fillEdge = 1.5;
  static const _markWidth = 2.0;

  /// The mean's mark sticks out 4 over and under the bar.
  static const _markOver = 4.0;

  /// "▲ 22", "▼ 3", or "평균" for no change.
  static String changeText(int change) => change == 0
      ? '평균'
      : change > 0
      ? '▲ $change'
      : '▼ ${-change}';

  /// The row as a screen reader says it, e.g. "깊이 우수, 최근 평균보다 3
  /// 낮음".
  static String wordsOf(String name, String grade, int? change) => [
    '$name $grade',
    if (change != null)
      change == 0
          ? '최근 평균과 같음'
          : '최근 평균보다 ${change.abs()} ${change > 0 ? '높음' : '낮음'}',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final value = this.value, mean = this.mean, change = this.change;
    final fill = switch (grade) {
      ReportGrade.high => AppColors.accent,
      ReportGrade.standard => AppColors.inactive,
      ReportGrade.low || ReportGrade.unmeasured => AppColors.warning,
    };
    final bar = value == null
        ? const DecoratedBox(
            key: ValueKey('report-axis-hatch'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(_barRadius)),
              border: Border.fromBorderSide(
                BorderSide(color: AppColors.border),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(_barRadius)),
              child: CustomPaint(
                painter: ReportHatchPainter(),
                child: SizedBox.expand(),
              ),
            ),
          )
        : LayoutBuilder(
            builder: (context, box) => Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.cardHigh,
                      borderRadius: BorderRadius.all(
                        Radius.circular(_barRadius),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: box.maxWidth * value.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    key: const ValueKey('report-axis-fill'),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(_barRadius),
                      ),
                      border: Border.all(
                        color: AppColors.ink,
                        width: _fillEdge,
                      ),
                    ),
                  ),
                ),
                if (mean != null)
                  Positioned(
                    key: const ValueKey('report-axis-mean'),
                    left: box.maxWidth * mean.clamp(0.0, 1.0) - _markWidth / 2,
                    top: -_markOver,
                    bottom: -_markOver,
                    width: _markWidth,
                    child: const ColoredBox(color: AppColors.textMuted),
                  ),
              ],
            ),
          );
    return Semantics(
      container: true,
      label: wordsOf(name, gradeLabel, change),
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.facetLight)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: gap),
            child: Row(
              children: [
                SizedBox(
                  width: nameWidth,
                  child: Text(
                    name,
                    maxLines: 2,
                    style: text.archiveLabel.copyWith(
                      fontWeight: FontWeight.w600,
                      color: value == null ? AppColors.inactive : AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                Expanded(
                  child: SizedBox(height: barHeight, child: bar),
                ),
                const SizedBox(width: gap),
                SizedBox(
                  width: pillWidth,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ReportGradePill(grade: grade, label: gradeLabel),
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                SizedBox(
                  width: changeWidth,
                  child: change == null
                      ? null
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            changeText(change),
                            style: text.logChange.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A part not measured: light grey and white stripes, 6 apart at 45°.
class ReportHatchPainter extends CustomPainter {
  const ReportHatchPainter();

  static const stripe = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.card);
    final paint = Paint()
      ..color = AppColors.cardHigh
      ..strokeWidth = stripe;
    // Lines from bottom-left to top-right, one stripe apart and one stripe
    // wide, across the whole box.
    for (var x = -size.height; x < size.width + size.height; x += 2 * stripe) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(ReportHatchPainter oldDelegate) => false;
}

/// 자세 분석's legend with earlier battles: a lime swatch for this battle
/// and a grey mark for the mean of the recent ones.
class ReportAxisLegend extends StatelessWidget {
  const ReportAxisLegend({super.key, required this.meanLabel});

  /// e.g. "최근 5경기 평균".
  final String meanLabel;

  static const _swatch = Size(14, 8);
  static const _swatchRadius = 4.0;
  static const _edge = 1.5;
  static const _mark = Size(2, 12);
  static const _gap = 5.0;
  static const _between = 14.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.statsAxis
        .copyWith(color: AppColors.textSecondary);
    Widget item(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: _gap),
        Text(label, style: style),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: _between,
        runSpacing: AppSpacing.s4,
        children: [
          item(
            SizedBox.fromSize(
              size: _swatch,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(_swatchRadius),
                  ),
                  border: Border.all(color: AppColors.ink, width: _edge),
                ),
              ),
            ),
            '이번 경기',
          ),
          item(
            SizedBox.fromSize(
              size: _mark,
              child: const ColoredBox(color: AppColors.textMuted),
            ),
            meanLabel,
          ),
        ],
      ),
    );
  }
}

/// 변화's chart (`Rp7A`): the values of the latest battles, oldest first,
/// as an ink line over grey gridlines from 0, this battle a big lime dot.
/// Only the first and this battle's values are written; the mean of the
/// shown values is a dashed grey line named "평균 N" at its right end
/// (moved where it covers nothing). [labels] go under the points.
class ReportTrendChart extends StatelessWidget {
  const ReportTrendChart({
    super.key,
    required this.values,
    required this.labels,
    required this.unit,
    this.decimals = 0,
    this.semanticsLabel,
  });

  final List<num> values;

  /// One per value; the last is this battle's ("이번").
  final List<String> labels;

  /// After each written value, e.g. "회", "초".
  final String unit;

  /// The written values' decimals: 0 for reps, 1 for a hold's seconds.
  final int decimals;
  final String? semanticsLabel;

  static const height = 150.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = AppColors.textSecondary;
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: CustomPaint(
            size: Size.infinite,
            painter: ReportTrendPainter(
              values: values,
              labels: labels,
              unit: unit,
              decimals: decimals,
              tickStyle: text.reportChartLabel.copyWith(color: quiet),
              firstStyle: text.logChange.copyWith(color: quiet),
              lastStyle: text.logBarValue,
              dateStyle: text.statsBarValue.copyWith(color: quiet),
              nowStyle: text.statsAxis.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
              meanStyle: text.feedbackAxis.copyWith(
                fontWeight: FontWeight.w600,
                color: quiet,
              ),
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.5),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints [ReportTrendChart] at the design's 320 x 150, its points spread
/// over the same share of any width.
class ReportTrendPainter extends CustomPainter {
  ReportTrendPainter({
    required this.values,
    required this.labels,
    required this.unit,
    required this.decimals,
    required this.tickStyle,
    required this.firstStyle,
    required this.lastStyle,
    required this.dateStyle,
    required this.nowStyle,
    required this.meanStyle,
    this.textScaler = TextScaler.noScaling,
  });

  final List<num> values;
  final List<String> labels;
  final String unit;
  final int decimals;
  final TextStyle tickStyle;
  final TextStyle firstStyle;
  final TextStyle lastStyle;
  final TextStyle dateStyle;
  final TextStyle nowStyle;
  final TextStyle meanStyle;
  final TextScaler textScaler;

  /// The design's chart is 320 wide: the tick numbers take its first 28,
  /// the first point is at 80 and the last at 270.
  static const designWidth = 320.0;
  static const tickColumn = 28.0;
  static const firstX = 80.0;
  static const lastX = 270.0;

  /// The value 0 at y 128 and the top tick at 16; the names' baseline at
  /// 146.
  static const zeroY = 128.0;
  static const topY = 16.0;
  static const nameBaseline = 146.0;

  /// Four ticks from 0 to the top (SPEC 3.6), the top a multiple of ten.
  static const ticks = 4;
  static const tickUnit = 10;

  /// Three or four points start at 70, as the hold report's board (`RpH`)
  /// draws four.
  static const fewFirstX = 70.0;

  /// With five to seven points the first moves further left, next to the
  /// tick numbers, so seven dates have room under them.
  static const manyFirstX = 48.0;

  /// The least gap between two names under the points.
  static const nameGap = 2.0;

  static const _line = 2.0;
  static const _dot = 5.0;
  static const _lastDot = 7.0;
  static const _valueOver = 12.0;
  static const _dash = 4.0;
  static const _meanOver = 4.0;
  static const _meanUnder = 4.0;

  /// The top tick for a highest value of [highest] (SPEC 3.6): rounded up
  /// to a multiple of ten, at least ten.
  static int topOf(num highest) =>
      math.max(1, (highest / tickUnit).ceil()) * tickUnit;

  /// Where the [i]th of [count] points sits across a chart [width] wide.
  static double xOf(int i, int count, double width) {
    final scale = width / designWidth;
    if (count < 2) return lastX * scale;
    final first = switch (count) {
      2 => firstX,
      3 || 4 => fewFirstX,
      _ => manyFirstX,
    };
    return (first + (lastX - first) * i / (count - 1)) * scale;
  }

  /// Where the names under the points go and the scale each is drawn at:
  /// centred under its point inside the chart, shrunk so that it keeps
  /// [nameGap] from its neighbours' points' halfway lines.
  List<(Rect, double)> namePlaces(double width) {
    final count = values.length;
    final places = <(Rect, double)>[];
    for (var i = 0; i < count; i++) {
      final x = xOf(i, count, width);
      final room = count < 2
          ? width
          : (i == 0 ? xOf(1, count, width) - x : x - xOf(i - 1, count, width)) -
                nameGap;
      final painter = _layout(
        i < labels.length ? labels[i] : '',
        i == count - 1 ? nowStyle : dateStyle,
      );
      final shrink = painter.width <= room ? 1.0 : room / painter.width;
      final size = painter.size * shrink;
      painter.dispose();
      final left = (x - size.width / 2).clamp(0.0, width - size.width);
      places.add((Offset(left, nameBaseline) & size, shrink));
    }
    return places;
  }

  /// [value]'s height for a top tick of [top].
  static double yOf(num value, int top) =>
      zeroY - (zeroY - topY) * (top <= 0 ? 0 : value / top);

  String _written(num value) => '${value.toStringAsFixed(decimals)}$unit';

  /// The mean of the shown values.
  double get mean => values.fold<double>(0, (a, b) => a + b) / values.length;

  /// The tick values, from 0 up to [topOf] the highest.
  /// The ticks' heights in values: 0 and three equal steps to [topOf] the
  /// highest; each is written rounded.
  List<double> get tickValues {
    final top = topOf(values.fold<num>(values.first, math.max));
    return [for (var t = 0; t < ticks; t++) top * t / (ticks - 1)];
  }

  /// Everything the chart writes: the ticks, the first and this battle's
  /// values (only those two), the names under the points and "평균 N".
  List<String> get texts => values.isEmpty
      ? const []
      : [
          for (final t in tickValues) '${t.round()}',
          if (values.length > 1) _written(values.first),
          _written(values.last),
          ...labels.take(values.length),
          '평균 ${_written(mean)}',
        ];

  TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();

  /// Where "평균 N" goes: over the mean line at its right end, unless that
  /// covers a dot or a written value in [taken]; then under it at the
  /// right, then over it at the left; the first place when none is clear
  /// (A18's rule for 운동일지's bars).
  static Offset meanLabelAt({
    required Size label,
    required double meanY,
    required double width,
    required List<Rect> taken,
  }) {
    final places = [
      Offset(width - label.width, meanY - _meanOver - label.height),
      Offset(width - label.width, meanY + _meanUnder),
      Offset(tickColumn, meanY - _meanOver - label.height),
    ];
    for (final place in places) {
      final rect = place & label;
      if (!taken.any((t) => t.overlaps(rect))) return place;
    }
    return places.first;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final w = size.width;
    final top = topOf(values.fold<num>(values.first, math.max));
    final grid = Paint()..strokeWidth = 1;
    for (final (t, value) in tickValues.indexed) {
      final y = yOf(value, top);
      grid.color = t == 0 ? AppColors.border : AppColors.facetLight;
      canvas.drawLine(Offset(tickColumn, y), Offset(w, y), grid);
      final tick = _layout('${value.round()}', tickStyle);
      tick.paint(canvas, Offset(0, y - tick.height / 2));
      tick.dispose();
    }

    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(xOf(i, values.length, w), yOf(values[i], top)),
    ];
    final taken = <Rect>[];

    // The mean of the shown values, under the line and dots.
    final meanY = yOf(mean, top);
    final dash = Paint()
      ..color = AppColors.inactive
      ..strokeWidth = 1;
    for (var x = tickColumn; x < w; x += 2 * _dash) {
      canvas.drawLine(
        Offset(x, meanY),
        Offset(math.min(x + _dash, w), meanY),
        dash,
      );
    }

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _line
          ..color = AppColors.ink,
      );
    }
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _line
      ..color = AppColors.ink;
    for (final (i, p) in points.indexed) {
      final last = i == points.length - 1;
      final r = last ? _lastDot : _dot;
      canvas
        ..drawCircle(
          p,
          r,
          Paint()..color = last ? AppColors.accent : AppColors.card,
        )
        ..drawCircle(p, r, edge);
      taken.add(Rect.fromCircle(center: p, radius: r + _line));
    }

    // The values of the first and this battle only.
    void value(int i, TextStyle style) {
      final painter = _layout(_written(values[i]), style);
      final at = Offset(
        (points[i].dx - painter.width / 2).clamp(0.0, w - painter.width),
        points[i].dy - _valueOver - painter.height,
      );
      painter.paint(canvas, at);
      taken.add(at & painter.size);
      painter.dispose();
    }

    if (points.length > 1) value(0, firstStyle);
    value(points.length - 1, lastStyle);

    // The names under the points, shrunk where seven would touch.
    for (final (i, (place, shrink)) in namePlaces(w).indexed) {
      final last = i == points.length - 1;
      final style = last ? nowStyle : dateStyle;
      final size = style.fontSize!;
      final painter = TextPainter(
        text: TextSpan(text: i < labels.length ? labels[i] : '', style: style),
        textDirection: TextDirection.ltr,
        // The user's text size, shrunk where the names would touch.
        textScaler: TextScaler.linear(textScaler.scale(size) / size * shrink),
        maxLines: 1,
      )..layout();
      final baseline = painter.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      painter.paint(canvas, Offset(place.left, nameBaseline - baseline));
      painter.dispose();
    }

    final label = _layout('평균 ${_written(mean)}', meanStyle);
    label.paint(
      canvas,
      meanLabelAt(label: label.size, meanY: meanY, width: w, taken: taken),
    );
    label.dispose();
  }

  @override
  bool shouldRepaint(ReportTrendPainter old) =>
      old.values != values ||
      old.labels != labels ||
      old.unit != unit ||
      old.decimals != decimals ||
      old.textScaler != textScaler;
}

/// 변화's table under the chart (`Rp7A`): a head row "항목", the dates and
/// "이번", then a row per measure; this battle's column in Oxanium 800 ink,
/// the others in grey. Columns are 70 wide, narrower to fit. A row's name
/// stays on one line (phone check 12/3: '자세 점 / 수' with six battles):
/// its column grows to the widest name, up to [nameShare] of the table,
/// and a name wider still shrinks a little.
class ReportTrendTable extends StatelessWidget {
  const ReportTrendTable({super.key, required this.dates, required this.rows});

  /// The head row's dates, oldest first; the last column is "이번".
  final List<String> dates;

  /// Each row's name and its cells, one per date.
  final List<(String, List<String>)> rows;

  static const column = 70.0;
  static const nameColumn = 56.0;

  /// The most of the table's width the names may take.
  static const nameShare = 0.3;
  static const _rowGap = AppSpacing.s8;
  static const _top = 16.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final head = text.statsAxis.copyWith(color: AppColors.inactive);
    final headDate = text.statsBarValue.copyWith(color: AppColors.inactive);
    final now = text.statsAxis.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    );
    final earlier = text.coachChipNumber.copyWith(
      color: AppColors.textSecondary,
    );
    final current = text.archiveChartValue;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.facetLight)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: _top),
        child: LayoutBuilder(
          builder: (context, box) {
            final count = math.max(1, dates.length);
            final scaler = MediaQuery.textScalerOf(context);
            double natural(String name, TextStyle style) {
              final painter = TextPainter(
                text: TextSpan(text: name, style: style),
                textDirection: TextDirection.ltr,
                textScaler: scaler,
                maxLines: 1,
              )..layout();
              final width = painter.width.ceilToDouble();
              painter.dispose();
              return width;
            }

            final names = [
              natural('항목', head),
              for (final (name, _) in rows) natural(name, text.feedbackMeta),
            ].fold(nameColumn, math.max);
            final nameWidth = math.min(names, box.maxWidth * nameShare);
            final width = math.min(column, (box.maxWidth - nameWidth) / count);
            Widget cell(String words, TextStyle style) => SizedBox(
              width: width,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(words, maxLines: 1, style: style),
              ),
            );
            Widget row(String name, TextStyle nameStyle, List<Widget> cells) =>
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          name,
                          maxLines: 1,
                          softWrap: false,
                          style: nameStyle,
                        ),
                      ),
                    ),
                    ...cells,
                  ],
                );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row('항목', head, [
                  for (final (i, date) in dates.indexed)
                    i == dates.length - 1
                        ? cell('이번', now)
                        : cell(date, headDate),
                ]),
                for (final (name, cells) in rows) ...[
                  const SizedBox(height: _rowGap),
                  row(name, text.feedbackMeta, [
                    for (final (i, words) in cells.indexed)
                      cell(words, i == cells.length - 1 ? current : earlier),
                  ]),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A small colour square and its name, as the charts' legends draw them.
class ReportSwatchLegend extends StatelessWidget {
  const ReportSwatchLegend({super.key, required this.items});

  /// Each square's colour and name.
  final List<(Color, String)> items;

  static const square = 10.0;
  static const _gap = 5.0;
  static const _between = 14.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.statsAxis
        .copyWith(color: AppColors.textSecondary);
    return ExcludeSemantics(
      child: Wrap(
        spacing: _between,
        runSpacing: AppSpacing.s4,
        children: [
          for (final (color, name) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: square,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(AppRadius.mark),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: _gap),
                Text(name, style: style),
              ],
            ),
        ],
      ),
    );
  }
}

/// 10초 구간 (A20 spec 4.2, `Rp10B`): a row per part of the round, its
/// counted reps in green with the turned-down ones in amber right after,
/// on a bar whose full length is 1.1 times the busiest part, and the
/// counted number at the right.
class ReportSplitRows extends StatelessWidget {
  const ReportSplitRows({
    super.key,
    required this.names,
    required this.valid,
    required this.invalid,
  });

  /// e.g. "0–10초", one per part.
  final List<String> names;
  final List<int> valid;
  final List<int> invalid;

  static const nameWidth = 58.0;
  static const countWidth = 36.0;
  static const gap = 10.0;
  static const barHeight = 20.0;
  static const _rowPad = AppSpacing.s8;

  /// The bar's full length in reps: 1.1 times the busiest part.
  static const headroom = 1.1;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final most = [
      for (var i = 0; i < valid.length; i++) valid[i] + invalid[i],
      1,
    ].reduce(math.max);
    final full = most * headroom;
    return Column(
      children: [
        for (var i = 0; i < valid.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: _rowPad),
            child: Row(
              children: [
                SizedBox(
                  width: nameWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      names[i],
                      style: text.logChange.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                Expanded(
                  child: ClipRRect(
                    key: ValueKey('report-split-track-$i'),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadius.bar),
                    ),
                    child: SizedBox(
                      height: barHeight,
                      child: ColoredBox(
                        color: AppColors.cardHigh,
                        // The fill rounds at its own end as the track
                        // does (Rp10B); amber joins green without a seam.
                        child: LayoutBuilder(
                          builder: (context, box) => Align(
                            alignment: Alignment.centerLeft,
                            child: ClipRRect(
                              key: ValueKey('report-split-fill-$i'),
                              borderRadius: const BorderRadius.all(
                                Radius.circular(AppRadius.bar),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    key: ValueKey('report-split-valid-$i'),
                                    width: box.maxWidth * valid[i] / full,
                                    child: const ColoredBox(
                                      color: AppColors.statusGood,
                                    ),
                                  ),
                                  SizedBox(
                                    key: ValueKey('report-split-invalid-$i'),
                                    width: box.maxWidth * invalid[i] / full,
                                    child: const ColoredBox(
                                      color: AppColors.warning,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                SizedBox(
                  width: countWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: ReportNumber(
                      value: '${valid[i]}',
                      unit: '회',
                      unitGap: 1,
                      style: text.logBarValue,
                      unitStyle: text.feedbackAxis.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 앉은 깊이 / 깊이 (A20 spec 4.3, `Rp11A`): a bar per rep in time order
/// at its deepest point, counted in green and turned down in amber (a rep
/// without a depth leaves its slot empty), over ticks from 0 every 0.5,
/// with the counted reps' mean as an ink line named "평균 n.nn배" and the
/// reps' numbers under them.
class ReportDepthChart extends StatelessWidget {
  const ReportDepthChart({
    super.key,
    required this.depths,
    required this.counted,
    required this.mean,
    this.semanticsLabel,
  });

  /// Each rep's deepest point in time order; null when not seen.
  final List<double?> depths;

  /// Whether each rep counted.
  final List<bool> counted;

  /// The counted reps' mean depth; null without one (no line).
  final double? mean;
  final String? semanticsLabel;

  static const height = 170.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: CustomPaint(
            size: Size.infinite,
            painter: ReportDepthPainter(
              depths: depths,
              counted: counted,
              mean: mean,
              tickStyle: text.reportChartLabel.copyWith(
                color: AppColors.textSecondary,
              ),
              meanStyle: text.feedbackAxis.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.3),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints [ReportDepthChart] at the design's 320 x 170, the area from x 30
/// to 4 short of the right and from y 12 to 140.
class ReportDepthPainter extends CustomPainter {
  ReportDepthPainter({
    required this.depths,
    required this.counted,
    required this.mean,
    required this.tickStyle,
    required this.meanStyle,
    this.textScaler = TextScaler.noScaling,
  });

  final List<double?> depths;
  final List<bool> counted;
  final double? mean;
  final TextStyle tickStyle;
  final TextStyle meanStyle;
  final TextScaler textScaler;

  static const left = 30.0;
  static const rightGap = 4.0;
  static const top = 12.0;
  static const bottom = 140.0;
  static const nameBaseline = 164.0;
  static const tickStep = 0.5;
  static const barGap = 4.0;
  static const _barRadius = 2.5;
  static const _meanOver = 6.0;

  /// The least room between two rep numbers under the bars.
  static const nameRoom = 14.0;

  /// The top tick: the deepest rep rounded up to 0.5, at least 0.5.
  static double topOf(Iterable<double?> depths) {
    final most = depths.whereType<double>().fold<double>(0, math.max);
    return math.max(1, (most / tickStep).ceil()) * tickStep;
  }

  /// The rep numbers written under the bars: 1, every sixth and the last,
  /// leaving out any that would sit closer than [nameRoom] to the one
  /// before (the last is always kept, in place of the one before it).
  static List<int> namedReps(int count, double slot) {
    if (count == 0) return const [];
    final candidates = <int>{
      1,
      for (var n = 6; n < count; n += 6) n,
      count,
    }.toList()..sort();
    final kept = <int>[];
    for (final n in candidates) {
      if (kept.isNotEmpty && (n - kept.last) * slot < nameRoom) {
        if (n != count) continue;
        kept.removeLast();
      }
      kept.add(n);
    }
    return kept;
  }

  double _y(double value, double topTick) =>
      bottom - (bottom - top) * value / topTick;

  TextPainter _layout(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    maxLines: 1,
  )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final right = size.width - rightGap;
    final topTick = topOf(depths);
    final grid = Paint()..strokeWidth = 1;
    final ticks = (topTick / tickStep).round();
    for (var t = 0; t <= ticks; t++) {
      final value = t * tickStep;
      final y = _y(value, topTick);
      grid.color = t == 0 ? AppColors.border : AppColors.facetLight;
      canvas.drawLine(Offset(left, y), Offset(right, y), grid);
      final label = _layout(value.toStringAsFixed(1), tickStyle);
      label.paint(canvas, Offset(0, y - label.height / 2));
      label.dispose();
    }
    final count = depths.length;
    if (count == 0) return;
    final slot = (right - left) / count;
    final width = math.max(1.0, slot - barGap);
    for (var i = 0; i < count; i++) {
      final depth = depths[i];
      if (depth == null) continue;
      final x = left + i * slot + barGap / 2;
      final rect = Rect.fromLTRB(x, _y(depth, topTick), x + width, bottom);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: const Radius.circular(_barRadius),
          topRight: const Radius.circular(_barRadius),
        ),
        Paint()..color = counted[i] ? AppColors.statusGood : AppColors.warning,
      );
    }
    final mean = this.mean;
    if (mean != null) {
      final y = _y(mean, topTick);
      canvas.drawLine(
        Offset(left, y),
        Offset(right, y),
        Paint()
          ..color = AppColors.ink
          ..strokeWidth = 1.5,
      );
      final label = _layout('평균 ${mean.toStringAsFixed(2)}배', meanStyle);
      label.paint(
        canvas,
        Offset(right - label.width, y - _meanOver - label.height),
      );
      label.dispose();
    }
    for (final n in namedReps(count, slot)) {
      final label = _layout('$n', tickStyle);
      final baseline = label.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      final cx = left + (n - 1) * slot + slot / 2;
      label.paint(
        canvas,
        Offset(
          (cx - label.width / 2).clamp(0.0, size.width - label.width),
          nameBaseline - baseline,
        ),
      );
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(ReportDepthPainter old) =>
      old.depths != depths ||
      old.counted != counted ||
      old.mean != mean ||
      old.textScaler != textScaler;
}
