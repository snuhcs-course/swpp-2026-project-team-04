import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Where the journal's trend chart puts its points (P13, draft C): one slot
/// per battle from left to right, oldest first, each point in the middle of
/// its slot so the days under the chart line up; zero at the base line, the
/// highest a little under the top so its value fits above it.
abstract final class TrendChartLayout {
  /// Room above the highest point, for its value.
  static const padTop = 24.0;

  /// The base line, this far above the bottom, with room for a value under
  /// the lowest point.
  static const padBottom = 20.0;

  /// The middle of each of [count] slots across [width].
  static List<double> xs(int count, double width) => [
    for (var i = 0; i < count; i++) (i + 0.5) * width / count,
  ];

  /// The height of [value] in a chart of [height] whose top is [highest].
  static double y(num value, num highest, double height) {
    final base = height - padBottom;
    if (highest <= 0) return base;
    return base - math.max(0, value) / highest * (base - padTop);
  }

  /// One point per value in a chart of [size].
  static List<Offset> points(List<num> values, Size size) {
    if (values.isEmpty) return const [];
    final highest = values.fold<num>(values.first, math.max);
    final xs = TrendChartLayout.xs(values.length, size.width);
    return [
      for (var i = 0; i < values.length; i++)
        Offset(xs[i], y(values[i], highest, size.height)),
    ];
  }

  /// The mean of [values]; 0 without any.
  static double mean(List<num> values) => values.isEmpty
      ? 0
      : values.fold<num>(0, (sum, v) => sum + v) / values.length;
}

/// The journal's trend chart: a green line through [values], a white dot on
/// each but the newest (a filled green one), the value over each point, and
/// the mean as a dashed grey line named "평균 N". [format] writes a value:
/// whole numbers by default, a hold's seconds with one decimal.
class ArchiveTrendPainter extends CustomPainter {
  ArchiveTrendPainter({
    required this.values,
    required this.labelStyle,
    required this.meanStyle,
    this.format = whole,
    this.colors,
  });

  final List<num> values;

  /// Each point's colour when the points are of different kinds (전체's
  /// push-ups and squats); then the line between them is grey.
  final List<Color>? colors;
  final TextStyle labelStyle;
  final TextStyle meanStyle;
  final String Function(num value) format;

  /// A value rounded to a whole number.
  static String whole(num value) => '${value.round()}';

  static const _line = 2.5;
  static const _dot = 4.0;
  static const _lastDot = 6.0;
  static const _dash = 4.0;
  static const _labelGap = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final points = TrendChartLayout.points(values, size);
    final highest = values.fold<num>(values.first, math.max);
    final grid = Paint()
      ..color = AppColors.facetLight
      ..strokeWidth = 1;
    final base = size.height - TrendChartLayout.padBottom;
    canvas
      ..drawLine(
        Offset(0, TrendChartLayout.padTop),
        Offset(size.width, TrendChartLayout.padTop),
        grid,
      )
      ..drawLine(Offset(0, base), Offset(size.width, base), grid);

    final mean = TrendChartLayout.mean(values);
    final meanY = TrendChartLayout.y(mean, highest, size.height);
    final dash = Paint()
      ..color = AppColors.inactive
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 2 * _dash) {
      canvas.drawLine(
        Offset(x, meanY),
        Offset(math.min(size.width, x + _dash), meanY),
        dash,
      );
    }
    _text(
      canvas,
      '평균 ${format(mean)}',
      meanStyle,
      Offset(0, meanY - _labelGap),
      above: true,
      alignLeft: true,
    );

    final colors = this.colors;
    final line = Paint()
      ..color = colors == null ? AppColors.statusGood : AppColors.inactive
      ..strokeWidth = _line
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    if (points.length > 1) {
      canvas.drawPath(Path()..addPolygon(points, false), line);
    }
    for (var i = 0; i < points.length; i++) {
      final last = i == points.length - 1;
      if (colors != null) {
        canvas.drawCircle(
          points[i],
          last ? _lastDot : _dot + 1,
          Paint()..color = colors[i],
        );
      } else if (last) {
        canvas.drawCircle(
          points[i],
          _lastDot,
          Paint()..color = AppColors.statusGood,
        );
      } else {
        canvas
          ..drawCircle(points[i], _dot, Paint()..color = AppColors.card)
          ..drawCircle(points[i], _dot, line..strokeWidth = 2);
        line.strokeWidth = _line;
      }
      _text(
        canvas,
        format(values[i]),
        labelStyle,
        points[i] - const Offset(0, _lastDot + _labelGap),
        above: true,
      );
    }
  }

  void _text(
    Canvas canvas,
    String text,
    TextStyle style,
    Offset at, {
    bool above = false,
    bool alignLeft = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = alignLeft ? at.dx : at.dx - painter.width / 2;
    final dy = above ? at.dy - painter.height : at.dy;
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(ArchiveTrendPainter old) =>
      !listEquals(old.values, values) ||
      old.labelStyle != labelStyle ||
      old.meanStyle != meanStyle ||
      old.format != format ||
      !listEquals(old.colors, colors);
}

/// Where 운동일지's bar chart puts its bars (A18 spec 5, design
/// `Ui12LogA_All` "경기별 점수"): inside a card [sideRoom] from each side, the
/// bars stand on a base line [base] from the top, the highest [tallest]
/// high, each in the middle of its slot; the slots are at most [maxSlot]
/// wide and centred together, the bars at most [maxBar] wide.
abstract final class BarChartLayout {
  static const sideRoom = 14.0;
  static const base = 150.0;
  static const tallest = 108.0;
  static const maxSlot = 100.0;
  static const maxBar = 48.0;

  /// The bar's share of a slot narrower than [maxSlot] / [maxBar] allows.
  static const barShare = 0.6;

  /// One slot's width for [count] bars across [width].
  static double slot(int count, double width) =>
      count == 0 ? 0 : math.min(maxSlot, (width - 2 * sideRoom) / count);

  /// The middle of each of [count] bars across [width].
  static List<double> centers(int count, double width) {
    final each = slot(count, width);
    final left = (width - each * count) / 2;
    return [for (var i = 0; i < count; i++) left + (i + 0.5) * each];
  }

  /// A bar's width for [count] bars across [width].
  static double barWidth(int count, double width) =>
      math.min(maxBar, slot(count, width) * barShare);

  /// The top of [value]'s bar when the highest is [highest].
  static double top(num value, num highest) {
    if (highest <= 0) return base;
    return base - math.max(0, value) / highest * tallest;
  }
}

/// 운동일지's bars: an ink bar for each value, the newest lime, each with an
/// ink edge but at its foot and its value over it; the mean as a dashed ink
/// line named "평균 N" at the right (see [meanLabelRect]); the base line in
/// ink. [format] writes a value: whole numbers by default, a hold's seconds
/// with one decimal.
class ArchiveBarPainter extends CustomPainter {
  ArchiveBarPainter({
    required this.values,
    required this.valueStyle,
    required this.meanStyle,
    this.format = ArchiveTrendPainter.whole,
  });

  final List<num> values;
  final TextStyle valueStyle;
  final TextStyle meanStyle;
  final String Function(num value) format;

  static const _baseLine = 2.0;
  static const _edge = 2.0;
  static const _cornerRadius = 8.0;
  static const _corner = Radius.circular(_cornerRadius);
  static const _dash = 5.0;
  static const _dashGap = 4.0;
  static const _meanLine = 1.5;

  /// The value's text this far over its bar, and "평균 N" over the mean, or
  /// this far under it when it moves under.
  static const valueGap = 22.0;
  static const meanGap = 18.0;
  static const meanGapUnder = 4.0;

  /// Where "평균 N" of [label]'s size goes in a chart [width] wide with the
  /// mean at [meanY]: over the line at the right, as the design draws it,
  /// unless that covers a bar or a bar's value in [taken] (the design shows
  /// two bars; with more, the newest often stands near the mean and its
  /// value would sit on the label). Then under the line at the right, then
  /// over or under it at the left; the design's place when none is clear.
  /// Every place keeps inside the chart, over its base line.
  static Rect meanLabelRect({
    required Size label,
    required double meanY,
    required double width,
    required List<Rect> taken,
  }) {
    const left = BarChartLayout.sideRoom;
    final right = width - BarChartLayout.sideRoom - label.width;
    final over = meanY - meanGap;
    final under = meanY + meanGapUnder;
    final places = [
      for (final (x, y) in [
        (right, over),
        (right, under),
        (left, over),
        (left, under),
      ])
        Offset(x, y) & label,
    ];
    for (final place in places) {
      final inside = place.top >= 0 && place.bottom <= BarChartLayout.base;
      if (inside && !taken.any(place.overlaps)) return place;
    }
    return places.first;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = AppColors.ink;
    canvas.drawRect(
      Rect.fromLTWH(
        BarChartLayout.sideRoom,
        BarChartLayout.base,
        size.width - 2 * BarChartLayout.sideRoom,
        _baseLine,
      ),
      ink,
    );
    if (values.isEmpty) return;
    final highest = values.fold<num>(values.first, math.max);
    final centers = BarChartLayout.centers(values.length, size.width);
    final width = BarChartLayout.barWidth(values.length, size.width);
    final edge = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = _edge
      ..strokeJoin = StrokeJoin.round;
    // The bars and their values, which "평균 N" must not cover.
    final taken = <Rect>[];
    for (var i = 0; i < values.length; i++) {
      final top = BarChartLayout.top(values[i], highest);
      final rect = Rect.fromLTRB(
        centers[i] - width / 2,
        top,
        centers[i] + width / 2,
        BarChartLayout.base,
      );
      final newest = i == values.length - 1;
      if (rect.height > 0) {
        final shape = RRect.fromRectAndCorners(
          rect,
          topLeft: _corner,
          topRight: _corner,
        );
        canvas.drawRRect(
          shape,
          Paint()..color = newest ? AppColors.accent : AppColors.ink,
        );
        // The edge on three sides: the foot stands on the base line.
        final inner = rect.deflate(_edge / 2);
        canvas.drawPath(
          Path()
            ..moveTo(inner.left, rect.bottom)
            ..lineTo(inner.left, inner.top + _corner.y)
            ..arcToPoint(
              Offset(inner.left + _corner.x, inner.top),
              radius: _corner,
            )
            ..lineTo(inner.right - _corner.x, inner.top)
            ..arcToPoint(
              Offset(inner.right, inner.top + _corner.y),
              radius: _corner,
            )
            ..lineTo(inner.right, rect.bottom),
          edge,
        );
        taken.add(rect);
      }
      taken.add(
        _text(
          canvas,
          format(values[i]),
          valueStyle,
          Offset(centers[i], top - valueGap),
        ),
      );
    }
    final mean = TrendChartLayout.mean(values);
    final meanY = BarChartLayout.top(mean, highest);
    final dash = Paint()
      ..color = AppColors.ink
      ..strokeWidth = _meanLine;
    final right = size.width - BarChartLayout.sideRoom;
    for (var x = BarChartLayout.sideRoom; x < right; x += _dash + _dashGap) {
      canvas.drawLine(
        Offset(x, meanY),
        Offset(math.min(right, x + _dash), meanY),
        dash,
      );
    }
    final label = TextPainter(
      text: TextSpan(text: '평균 ${format(mean)}', style: meanStyle),
      textDirection: TextDirection.ltr,
    )..layout();
    final place = meanLabelRect(
      label: label.size,
      meanY: meanY,
      width: size.width,
      taken: taken,
    );
    label.paint(canvas, place.topLeft);
    label.dispose();
  }

  /// Paints [text] centred on [at]'s x, its top at [at]'s y; returns where.
  Rect _text(Canvas canvas, String text, TextStyle style, Offset at) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final topLeft = Offset(at.dx - painter.width / 2, at.dy);
    painter.paint(canvas, topLeft);
    final size = painter.size;
    painter.dispose();
    return topLeft & size;
  }

  @override
  bool shouldRepaint(ArchiveBarPainter old) =>
      !listEquals(old.values, values) ||
      old.valueStyle != valueStyle ||
      old.meanStyle != meanStyle ||
      old.format != format;
}

/// The small pictures of 운동일지 (design `Ui12LogA_*`, a 24 box): the
/// push-up and squat people (also the high plank's and the chair pose's),
/// the flame of calories, the dumbbell of lifted weight, and the crown of a
/// best.
enum ArchivePictogram { pushUp, squat, flame, dumbbell, crown, star, starOff }

/// Paints [pictogram] in [color] into its 24 x 24 box, scaled to the size
/// given; the crown is amber with an ink edge unless [color] is given for
/// it ([crownFill]). A star earned is amber with an ink edge; one not
/// earned white with a grey edge.
class ArchivePictogramPainter extends CustomPainter {
  const ArchivePictogramPainter(
    this.pictogram, {
    this.color = AppColors.ink,
    this.crownFill = AppColors.warning,
  });

  final ArchivePictogram pictogram;
  final Color color;
  final Color crownFill;

  static const box = 24.0;
  static const _stroke = 2.4;
  static const _thin = 2.2;
  static const _floor = 1.4;
  static const _floorAlpha = 0.4;
  static const _head = 2.4;
  static const _flameRound = 4.8;
  static const _starOuter = 10.5;
  static const _starInner = 4.6;
  static const _starEdge = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / box, size.height / box);
    Paint line(double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final floor = line(_floor)..color = color.withValues(alpha: _floorAlpha);
    switch (pictogram) {
      case ArchivePictogram.pushUp:
        canvas
          ..drawCircle(const Offset(5, 10.2), _head, Paint()..color = color)
          ..drawLine(
            const Offset(8, 12.2),
            const Offset(21, 16.6),
            line(_stroke),
          )
          ..drawLine(
            const Offset(8.6, 12.6),
            const Offset(8.6, 18.8),
            line(_stroke),
          )
          ..drawLine(const Offset(2.5, 20.6), const Offset(22, 20.6), floor);
      case ArchivePictogram.squat:
        canvas
          ..drawCircle(const Offset(12.6, 4.2), _head, Paint()..color = color)
          ..drawPath(
            Path()
              ..moveTo(12, 7.2)
              ..lineTo(10, 13.2)
              ..lineTo(15.6, 14.8)
              ..lineTo(14.4, 20.4),
            line(_stroke),
          )
          ..drawLine(
            const Offset(11.4, 9.6),
            const Offset(16.6, 10.6),
            line(_stroke),
          )
          ..drawLine(const Offset(2.5, 20.6), const Offset(22, 20.6), floor);
      case ArchivePictogram.flame:
        canvas.drawPath(
          Path()
            ..moveTo(12, 3)
            ..cubicTo(12.6, 6.2, 16.8, 8.2, 16.8, 13)
            ..arcToPoint(
              const Offset(7.2, 13),
              radius: const Radius.circular(_flameRound),
            )
            ..cubicTo(7.2, 10.4, 8.6, 9.2, 9.6, 7.4)
            ..cubicTo(10.2, 9.2, 11, 10, 12, 10)
            ..cubicTo(11.4, 7.4, 11.4, 5.4, 12, 3)
            ..close(),
          line(_thin),
        );
      case ArchivePictogram.dumbbell:
        final bar = line(_stroke);
        canvas
          ..drawLine(const Offset(6.5, 6.5), const Offset(6.5, 17.5), bar)
          ..drawLine(const Offset(17.5, 6.5), const Offset(17.5, 17.5), bar)
          ..drawLine(const Offset(3.5, 9.5), const Offset(3.5, 14.5), bar)
          ..drawLine(const Offset(20.5, 9.5), const Offset(20.5, 14.5), bar)
          ..drawLine(const Offset(6.5, 12), const Offset(17.5, 12), bar);
      case ArchivePictogram.crown:
        final crown = Path()
          ..moveTo(3.5, 18.5)
          ..lineTo(2.4, 7.6)
          ..lineTo(7.8, 11.8)
          ..lineTo(12, 5)
          ..lineTo(16.2, 11.8)
          ..lineTo(21.6, 7.6)
          ..lineTo(20.5, 18.5)
          ..close();
        canvas
          ..drawPath(crown, Paint()..color = crownFill)
          ..drawPath(
            crown,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..strokeJoin = StrokeJoin.round,
          );
      case ArchivePictogram.star:
      case ArchivePictogram.starOff:
        final on = pictogram == ArchivePictogram.star;
        final star = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? _starOuter : _starInner;
          final a = -math.pi / 2 + i * math.pi / 5;
          final p = Offset(12 + r * math.cos(a), 12.6 + r * math.sin(a));
          i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        star.close();
        canvas
          ..drawPath(
            star,
            Paint()..color = on ? AppColors.warning : AppColors.card,
          )
          ..drawPath(
            star,
            Paint()
              ..color = on ? AppColors.ink : AppColors.inactive
              ..style = PaintingStyle.stroke
              ..strokeWidth = _starEdge
              ..strokeJoin = StrokeJoin.round,
          );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ArchivePictogramPainter old) =>
      old.pictogram != pictogram ||
      old.color != color ||
      old.crownFill != crownFill;
}

/// [pictogram] in a [size] square, for no screen reader.
class ArchivePictogramView extends StatelessWidget {
  const ArchivePictogramView(
    this.pictogram, {
    super.key,
    this.size = 20,
    this.color = AppColors.ink,
    this.crownFill = AppColors.warning,
  });

  final ArchivePictogram pictogram;
  final double size;
  final Color color;
  final Color crownFill;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: ArchivePictogramPainter(
        pictogram,
        color: color,
        crownFill: crownFill,
      ),
    ),
  );
}
