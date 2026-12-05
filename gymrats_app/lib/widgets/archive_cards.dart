import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/arcade_stage.dart';
import '../models/exercise_type.dart';
import '../models/exercise_type_korean.dart';
import '../models/feedback_stats.dart';
import '../models/hold_record.dart';
import '../models/reject_reason_korean.dart';
import '../theme/app_theme.dart';
import '../viewmodels/history_viewmodel.dart';
import 'archive_chart.dart';
import 'body_weight_note.dart';

/// A white card with a border, as the archive's cards were drawn (BArchive);
/// the statistics screen still uses it.
class ArchiveCard extends StatelessWidget {
  const ArchiveCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.card)),
      border: Border.all(color: AppColors.border),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// One full-width white section on a grey page, as the post-game report's
/// sections are; a played hold's report uses it.
class ArchiveSection extends StatelessWidget {
  const ArchiveSection({
    super.key,
    required this.child,
    this.padding = defaultPadding,
  });

  static const defaultPadding = EdgeInsets.fromLTRB(
    AppSpacing.s20,
    AppSpacing.s20,
    AppSpacing.s20,
    AppSpacing.s16,
  );

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.card,
    child: Padding(padding: padding, child: child),
  );
}

/// A section's title, with a quiet [detail] or a [trailing] control at the
/// right end; a played hold's report uses it.
class ArchiveSectionTitle extends StatelessWidget {
  const ArchiveSectionTitle(
    this.title, {
    super.key,
    this.detail,
    this.trailing,
  });

  final String title;
  final String? detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detail = this.detail;
    final trailing = this.trailing;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.lobbyCardTitle,
            ),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(width: AppSpacing.s8),
          Flexible(
            child: Text(
              detail,
              textAlign: TextAlign.end,
              style: text.feedbackMeta,
            ),
          ),
        ],
        ?trailing,
      ],
    );
  }
}

/// The design's lean of 운동일지's titles and numbers (skewX(-8deg)).
const archiveLean = -8.0;

/// [child] leaning like 운동일지's titles, about its bottom left.
class ArchiveLean extends StatelessWidget {
  const ArchiveLean({
    super.key,
    required this.child,
    this.alignment = Alignment.bottomLeft,
  });

  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Transform(
    alignment: alignment,
    transform: Matrix4.skewX(archiveLean * math.pi / 180),
    child: child,
  );
}

/// A title of 운동일지 (A18 spec 5): Do Hyeon 22 leaning, with a [trailing]
/// control or legend at the right.
class ArchiveLogTitle extends StatelessWidget {
  const ArchiveLogTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: ArchiveLean(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.logSectionTitle,
              ),
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.s8),
          trailing,
        ],
      ],
    );
  }
}

/// A card of 운동일지: white with a 2 px ink edge and 16 corners.
class ArchiveLogCard extends StatelessWidget {
  const ArchiveLogCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(_side, _top, _side, _top),
  });

  final Widget child;
  final EdgeInsets padding;

  static const _side = 14.0;
  static const _top = 2.0;
  static const edge = 2.0;
  static const corner = 16.0;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.card,
      border: Border.all(color: AppColors.ink, width: edge),
      borderRadius: const BorderRadius.all(Radius.circular(corner)),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// A line of quiet words in a card, for a state the design does not draw
/// (an empty period, a failed load): in its own card, as the cards are.
class ArchiveLogNote extends StatelessWidget {
  const ArchiveLogNote(this.words, {super.key, this.trailing});

  final String words;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return ArchiveLogCard(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              words,
              style: Theme.of(context).textTheme.feedbackMeta
                  .copyWith(color: AppColors.textSecondary),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.s12),
            trailing,
          ],
        ],
      ),
    );
  }
}

/// The gap under a title of 운동일지 (the design's margin-top 10).
const archiveTitleGap = 10.0;

/// A state of the whole page the design does not draw (loading, a failed
/// load, no battles yet, a page that did not load), as 운동일지's cards are:
/// a white card with the ink edge, its words and a "다시 시도" when it can
/// be tried again.
class ArchiveLogMessage extends StatelessWidget {
  const ArchiveLogMessage({
    super.key,
    this.title,
    this.detail,
    this.onRetry,
    this.busy = false,
  });

  final String? title;
  final String? detail;
  final VoidCallback? onRetry;

  /// A spinner in place of the words.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final title = this.title;
    final detail = this.detail;
    final onRetry = this.onRetry;
    return ArchiveLogCard(
      padding: const EdgeInsets.all(AppSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (busy) const Center(child: CircularProgressIndicator()),
          if (title != null)
            Text(title, textAlign: TextAlign.center, style: text.logRowTitle),
          if (detail != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: text.logNote.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.s16),
            Center(
              child: FilledButton(
                onPressed: onRetry,
                child: const Text('다시 시도'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The period's words: 이번 주, 이번 달, 전체 기간.
String archivePeriodLabel(StatsPeriod period) => switch (period) {
  StatsPeriod.week => '이번 주',
  StatsPeriod.month => '이번 달',
  StatsPeriod.all => '전체 기간',
};

/// A row of equal segments in an ink-edged pill (the design's tablist): the
/// chosen one [chosenFill] with [chosenText] words in bold, the others white
/// with quieter words; ink lines between them.
class ArchiveSegments<T> extends StatelessWidget {
  const ArchiveSegments({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    required this.height,
    required this.style,
    this.chosenFill = AppColors.ink,
    this.chosenText = AppColors.onInk,
    this.tabs = false,
  });

  final List<T> values;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;
  final double height;
  final TextStyle style;
  final Color chosenFill;
  final Color chosenText;

  /// Whether they are the page's tabs: each word is a [Tab].
  final bool tabs;

  static const edge = 2.0;

  @override
  Widget build(BuildContext context) {
    final shape = StadiumBorder(
      side: const BorderSide(color: AppColors.ink, width: edge),
    );
    return Container(
      height: height,
      decoration: ShapeDecoration(color: AppColors.card, shape: shape),
      foregroundDecoration: ShapeDecoration(shape: shape),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final (index, value) in values.indexed) ...[
            if (index > 0) const SizedBox(width: edge, child: _InkLine()),
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: Material(
                  color: value == selected ? chosenFill : AppColors.card,
                  child: InkWell(
                    onTap: () => onSelected(value),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s4,
                          ),
                          child: _wrap(
                            Text(
                              labelOf(value),
                              maxLines: 1,
                              style: value == selected
                                  ? style.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: chosenText,
                                    )
                                  : style.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

extension on ArchiveSegments<Object?> {
  Widget _wrap(Widget label) => tabs
      ? Tab(height: height - 2 * ArchiveSegments.edge, child: label)
      : label;
}

class _InkLine extends StatelessWidget {
  const _InkLine();

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: AppColors.ink, child: SizedBox.expand());
}

/// 이번 주 · 이번 달 · 전체 기간 in an ink-edged pill, the chosen one in ink.
class ArchivePeriodPicker extends StatelessWidget {
  const ArchivePeriodPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final StatsPeriod value;
  final ValueChanged<StatsPeriod> onChanged;

  static const order = [StatsPeriod.week, StatsPeriod.month, StatsPeriod.all];
  static const height = 38.0;

  @override
  Widget build(BuildContext context) => ArchiveSegments<StatsPeriod>(
    values: order,
    labelOf: archivePeriodLabel,
    selected: value,
    onSelected: onChanged,
    height: height,
    style: Theme.of(context).textTheme.logPeriod,
  );
}

/// A row of pill chips, the chosen one lime with an ink edge; it scrolls
/// sideways when it does not fit. Each chip takes taps a little above and
/// under its pill.
class ArchiveChips<T> extends StatelessWidget {
  const ArchiveChips({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final List<T> values;
  final String Function(T) labelOf;
  final T selected;
  final ValueChanged<T> onSelected;

  /// The pill (the design's 32) and the room that takes taps around it.
  static const pillHeight = 32.0;
  static const tapHeight = 44.0;
  static const gap = 6.0;
  static const _edge = 1.5;
  static const _side = 13.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, value) in values.indexed) ...[
          if (index > 0) const SizedBox(width: gap),
          Semantics(
            button: true,
            selected: value == selected,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(value),
              child: SizedBox(
                height: tapHeight,
                child: Center(
                  child: Container(
                    height: pillHeight,
                    padding: const EdgeInsets.symmetric(horizontal: _side),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: value == selected
                          ? AppColors.accent
                          : AppColors.card,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: value == selected
                              ? AppColors.ink
                              : AppColors.border,
                          width: _edge,
                        ),
                      ),
                    ),
                    child: Text(
                      labelOf(value),
                      maxLines: 1,
                      style: text.logChip,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
    return SingleChildScrollView(scrollDirection: Axis.horizontal, child: row);
  }
}

/// A number with its unit in 운동일지's summary: the name over it, quiet;
/// the number in Oxanium leaning. A screen reader hears "name value unit".
class _Figure extends StatelessWidget {
  const _Figure({
    required this.value,
    required this.unit,
    required this.name,
    this.lime = false,
  });

  final String value;
  final String unit;
  final String name;

  /// The first figure's number is lime.
  final bool lime;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = lime ? AppColors.accent : AppColors.onInk;
    return Semantics(
      container: true,
      label: '$name $value$unit',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s4,
            AppSpacing.s12,
            AppSpacing.s4,
            _ArchiveSummaryCard.bottom,
          ),
          child: Column(
            children: [
              Text(
                name,
                maxLines: 1,
                style: text.logSummaryName.copyWith(
                  color: AppColors.pictogramFloor,
                ),
              ),
              const SizedBox(height: _ArchiveSummaryCard.gap),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    ArchiveLean(
                      child: Text(
                        value,
                        maxLines: 1,
                        style: text.logSummaryNumber.copyWith(color: color),
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: _ArchiveSummaryCard.unitGap),
                      Text(unit, style: text.logUnit.copyWith(color: color)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The ink summary card: three figures, the middle one wider, thin light
/// lines between them (the design's grid 1 : 1.2 : 1).
class _ArchiveSummaryCard extends StatelessWidget {
  const _ArchiveSummaryCard({required this.figures, this.said});

  final List<_Figure> figures;

  /// Heard by a screen reader on the card: what is no longer written under
  /// the numbers.
  final String? said;

  static const corner = 16.0;
  static const bottom = 14.0;
  static const gap = 6.0;
  static const unitGap = 2.0;
  static const _divider = 1.0;
  static const _dividerAlpha = 0.16;
  static const _flex = [10, 12, 10];

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.all(Radius.circular(corner)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, figure) in figures.indexed) ...[
              if (index > 0)
                SizedBox(
                  width: _divider,
                  child: ColoredBox(
                    color: AppColors.onInk.withValues(alpha: _dividerAlpha),
                  ),
                ),
              Expanded(flex: _flex[index], child: figure),
            ],
          ],
        ),
      ),
    );
    final said = this.said;
    if (said == null) return card;
    return Semantics(container: true, label: said, child: card);
  }
}

/// The period's battles, counted reps per battle and, for 전체, the holds;
/// for one exercise its best score. On an ink card, no words under the
/// numbers (A18 spec 5).
class ArchiveSummary extends StatelessWidget {
  const ArchiveSummary({super.key, required this.growth, this.holds = 0});

  final ArchiveGrowth growth;

  /// The period's holds, shown for 전체 in the best score's place.
  final int holds;

  /// "푸시업 3판 · 스쿼트 1판 · 버티기 2회".
  static String split(ArchiveGrowth growth, int holds) => [
    for (final MapEntry(:key, :value) in growth.perExercise.entries)
      '${key.koreanName} $value판',
    '버티기 $holds회',
  ].join(' · ');

  /// "5.5", or "6" when it is whole.
  static String perMatch(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final best = growth.bestScore;
    final every = growth.exercise == null;
    return _ArchiveSummaryCard(
      // The split by exercise, once the line under the numbers, is heard.
      said: every ? split(growth, holds) : null,
      figures: [
        _Figure(value: '${growth.matches}', unit: '판', name: '경기', lime: true),
        _Figure(value: perMatch(growth.repsPerMatch), unit: '회', name: '평균'),
        every
            ? _Figure(value: '$holds', unit: '회', name: '버티기')
            : _Figure(
                value: best == null ? '–' : '$best',
                unit: best == null ? '' : '점',
                name: '최고 점수',
              ),
      ],
    );
  }
}

/// What the chart shows of each battle; [short] on its switch.
enum ArchiveMeasure {
  score('점수', '점수'),
  reps('인정 횟수', '인정');

  const ArchiveMeasure(this.label, this.short);

  final String label;
  final String short;
}

/// The chart's card: its height, and a pictogram and the day under each bar.
class _BarChartCard extends StatelessWidget {
  const _BarChartCard({
    required this.values,
    required this.format,
    required this.pictograms,
    required this.days,
    required this.label,
  });

  final List<num> values;
  final String Function(num) format;
  final List<ArchivePictogram> pictograms;
  final List<String> days;
  final String label;

  static const height = 204.0;
  static const _under = 158.0;
  static const _picture = 20.0;
  static const _slotText = 60.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: ArchiveLogCard(
          padding: EdgeInsets.zero,
          child: SizedBox(
            height: height - 2 * ArchiveLogCard.edge,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final centers = BarChartLayout.centers(values.length, width);
                final slot = BarChartLayout.slot(values.length, width);
                final room = math.min(_slotText, slot);
                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: ArchiveBarPainter(
                          values: values,
                          valueStyle: text.logBarValue,
                          meanStyle: text.logAverage.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          format: format,
                        ),
                      ),
                    ),
                    for (var i = 0; i < values.length; i++)
                      Positioned(
                        left: centers[i] - room / 2,
                        width: room,
                        top: _under,
                        child: Column(
                          children: [
                            ArchivePictogramView(
                              pictograms[i],
                              size: math.min(_picture, room),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                days[i],
                                maxLines: 1,
                                textScaler: TextScaler.noScaling,
                                style: text.logSmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// An exercise's pictogram.
ArchivePictogram exercisePictogram(ExerciseType exercise) => switch (exercise) {
  ExerciseType.pushUp => ArchivePictogram.pushUp,
  ExerciseType.squat => ArchivePictogram.squat,
};

/// A hold pose's pictogram: the high plank as a push-up's body, the chair
/// pose as a squat's.
ArchivePictogram holdPictogram(HoldPose pose) => switch (pose) {
  HoldPose.plank => ArchivePictogram.pushUp,
  HoldPose.chair => ArchivePictogram.squat,
};

/// "경기별 점수": the period's battles in time as bars, by score or by
/// counted reps, the newest lime, with their mean as a dashed line; each
/// bar's exercise and day under it. Battles without a kept score are left
/// out of the score view.
class ArchiveScoreChart extends StatefulWidget {
  const ArchiveScoreChart({super.key, required this.points});

  final List<ArchivePoint> points;

  /// The old trend chart's height, which a played hold's report keeps.
  static const height = 150.0;

  @override
  State<ArchiveScoreChart> createState() => _ArchiveScoreChartState();
}

class _ArchiveScoreChartState extends State<ArchiveScoreChart> {
  ArchiveMeasure _measure = ArchiveMeasure.score;

  static const _switchWidth = 112.0;
  static const _switchHeight = 30.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = [
      for (final p in widget.points)
        if (_measure == ArchiveMeasure.reps || p.score != null) p,
    ];
    final values = [
      for (final p in shown)
        _measure == ArchiveMeasure.score ? p.score! : p.reps,
    ];
    final unit = _measure == ArchiveMeasure.score ? '점' : '회';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchiveLogTitle(
          '경기별 ${_measure.label}',
          trailing: SizedBox(
            width: _switchWidth,
            child: ArchiveSegments<ArchiveMeasure>(
              values: ArchiveMeasure.values,
              labelOf: (m) => m.short,
              selected: _measure,
              onSelected: (m) => setState(() => _measure = m),
              height: _switchHeight,
              style: text.logSwitch,
            ),
          ),
        ),
        const SizedBox(height: archiveTitleGap),
        if (values.isEmpty)
          const ArchiveLogNote('이 기간에 기록된 경기가 없어요.')
        else
          _BarChartCard(
            values: values,
            format: ArchiveTrendPainter.whole,
            pictograms: [for (final p in shown) exercisePictogram(p.exercise)],
            days: [for (final p in shown) archiveDay(p.playedAt)],
            label:
                '경기별 ${_measure.label}: '
                '${[for (final v in values) '$v$unit'].join(', ')}',
          ),
      ],
    );
  }
}

/// "11.23", in the phone's time.
String archiveDay(DateTime at) {
  final local = at.toLocal();
  return '${local.month}.${local.day.toString().padLeft(2, '0')}';
}

/// "24.6초", or "1분 12초" from a minute: a hold's time.
String archiveHoldTime(Duration d) {
  final tenths = (d.inMilliseconds / 100).round();
  if (tenths >= 600) {
    final seconds = (tenths / 10).round();
    return '${seconds ~/ 60}분 ${seconds % 60}초';
  }
  final value = tenths / 10;
  return value == value.roundToDouble()
      ? '${value.toStringAsFixed(0)}초'
      : '${value.toStringAsFixed(1)}초';
}

/// "개인 최고": each exercise's best score with its reps and day, and each
/// hold pose's longest hold with its day, two cards to a row; each card
/// has an ink band with its pictogram, its name and a crown.
class ArchiveBests extends StatelessWidget {
  const ArchiveBests({super.key, this.bests = const [], this.holds = const []});

  final List<ArchiveBest> bests;

  /// Each pose's longest hold.
  final List<HoldRecord> holds;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final tiles = <_BestTile>[
      for (final b in bests)
        _BestTile(
          pictogram: exercisePictogram(b.exercise),
          name: b.exercise.koreanName,
          value: '${b.score}',
          unit: '점',
          line: '${b.reps}회 · ${archiveDay(b.playedAt)}',
          said: '인정 ${b.reps}회 · ${archiveDay(b.playedAt)}',
        ),
      for (final h in holds)
        _BestTile(
          pictogram: holdPictogram(h.pose),
          name: h.pose.label,
          value: archiveHoldTime(h.held),
          unit: '',
          line: '버티기 · ${archiveDay(h.endedAt)}',
          said: '버티기 · ${archiveDay(h.endedAt)}',
        ),
    ];
    if (tiles.isEmpty) return const ArchiveLogNote('기록된 최고 기록이 아직 없어요.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: _gap),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[i]),
                const SizedBox(width: _gap),
                Expanded(
                  child: i + 1 < tiles.length
                      ? tiles[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BestTile extends StatelessWidget {
  const _BestTile({
    required this.pictogram,
    required this.name,
    required this.value,
    required this.unit,
    required this.line,
    required this.said,
  });

  final ArchivePictogram pictogram;
  final String name;
  final String value;
  final String unit;
  final String line;

  /// [line] as a screen reader hears it.
  final String said;

  static const _corner = 14.0;
  static const _band = 34.0;
  static const _bandSide = 10.0;
  static const _bandGap = 6.0;
  static const _crown = 16.0;
  static const _bodyTop = 10.0;
  static const _bodySide = 12.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '$name 최고 $value$unit, $said',
      child: ExcludeSemantics(
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.card,
            border: Border.all(
              color: AppColors.ink,
              width: ArchiveLogCard.edge,
            ),
            borderRadius: const BorderRadius.all(Radius.circular(_corner)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: _band,
                color: AppColors.ink,
                padding: const EdgeInsets.symmetric(horizontal: _bandSide),
                child: Row(
                  children: [
                    ArchivePictogramView(pictogram, color: AppColors.accent),
                    const SizedBox(width: _bandGap),
                    Expanded(
                      child: ArchiveLean(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.logBestName.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ),
                    const ArchivePictogramView(
                      ArchivePictogram.crown,
                      size: _crown,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  _bodySide,
                  _bodyTop,
                  _bodySide,
                  AppSpacing.s12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(value, style: text.logBestNumber),
                          if (unit.isNotEmpty) ...[
                            const SizedBox(width: _ArchiveSummaryCard.unitGap),
                            Text(unit, style: text.logUnit),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      line,
                      style: text.logNote.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rows of words and counts on amber bars against the most frequent, most
/// first, in one card with lines between them: the reject reasons and a
/// hold's warnings.
class _CountBars extends StatelessWidget {
  const _CountBars({required this.rows});

  final List<({String words, int count})> rows;

  static const _bar = 8.0;
  static const _barEdge = 1.5;
  static const _barCorner = 4.0;
  static const _rowPad = 11.0;
  static const _line = 1.5;
  static const _barGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final most = rows.first.count;
    return ArchiveLogCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: index == 0
                    ? null
                    : const Border(
                        top: BorderSide(color: AppColors.border, width: _line),
                      ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: _rowPad),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              row.words,
                              maxLines: 2,
                              style: text.logRowTitle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s8),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${row.count}',
                                  style: text.logIssueNumber,
                                ),
                                TextSpan(
                                  text: '회',
                                  style: text.logNote.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            semanticsLabel: '${row.count}회',
                          ),
                        ],
                      ),
                      const SizedBox(height: _barGap),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: (row.count / most).clamp(0.0, 1.0),
                          child: Container(
                            height: _bar,
                            decoration: BoxDecoration(
                              color: AppColors.warning,
                              border: Border.all(
                                color: AppColors.ink,
                                width: _barEdge,
                              ),
                              borderRadius: const BorderRadius.all(
                                Radius.circular(_barCorner),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "자주 나온 자세 문제": the period's reject reasons as amber bars against
/// the most frequent, most first.
class ArchiveIssues extends StatelessWidget {
  const ArchiveIssues({super.key, required this.issues});

  final List<ArchiveIssue> issues;

  @override
  Widget build(BuildContext context) {
    if (issues.isEmpty) {
      return const ArchiveLogNote('이 기간에 무효 처리된 횟수가 없어요.');
    }
    return _CountBars(
      rows: [
        for (final issue in issues)
          (words: issue.reason.koreanMessage, count: issue.count),
      ],
    );
  }
}

/// 버티기's summary on the 전체 tab, as an exercise's (user, 2026-11-26):
/// holds, time held and the longest hold of the period.
class ArchiveHoldFigures extends StatelessWidget {
  const ArchiveHoldFigures({super.key, required this.holds});

  final ArchiveHolds holds;

  @override
  Widget build(BuildContext context) {
    final best = holds.bestHeld;
    return _ArchiveSummaryCard(
      figures: [
        _Figure(value: '${holds.count}', unit: '회', name: '횟수', lime: true),
        _Figure(value: archiveHoldTime(holds.held), unit: '', name: '버틴 시간'),
        _Figure(
          value: best == null ? '–' : archiveHoldTime(best),
          unit: '',
          name: '최고 버틴 시간',
        ),
      ],
    );
  }
}

/// "경기별 버틴 시간": the period's holds in time as bars, as 경기별 점수 is
/// for the battles; each bar's pose and day under it.
class ArchiveHoldChart extends StatelessWidget {
  const ArchiveHoldChart({super.key, required this.holds});

  /// Oldest first.
  final List<HoldRecord> holds;

  static String _oneDecimal(num v) {
    final rounded = (v * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ArchiveLogTitle('경기별 버틴 시간'),
        const SizedBox(height: archiveTitleGap),
        if (holds.isEmpty)
          const ArchiveLogNote('이 기간에 기록된 버티기가 없어요.')
        else
          _BarChartCard(
            values: [for (final h in holds) h.held.inMilliseconds / 1000],
            format: _oneDecimal,
            pictograms: [for (final h in holds) holdPictogram(h.pose)],
            days: [for (final h in holds) archiveDay(h.endedAt)],
            label:
                '경기별 버틴 시간: '
                '${[for (final h in holds) archiveHoldTime(h.held)].join(', ')}',
          ),
      ],
    );
  }
}

/// "이번 주 운동량" on the 전체 tab (A18 spec 5): estimated calories and
/// lifted weight of the period's battles kept on this phone, each with its
/// picture, its number, the change against the period before and two bars
/// (this one lime, the one before grey); 전체 기간 has no period before.
/// Under the card two lines (spec 12.3): its pictures' names, then the body
/// weight it is reckoned with, in the reports' sentence (spec 12.4); neither
/// in a period without records.
class ArchiveVolumeSection extends StatelessWidget {
  const ArchiveVolumeSection({
    super.key,
    required this.volume,
    required this.period,
    this.holdsOnly = false,
  });

  final ArchiveVolume volume;
  final StatsPeriod period;

  /// 버티기: calories only; a hold lifts no weight.
  final bool holdsOnly;

  /// "지난 주", "지난 달".
  static String previousLabel(StatsPeriod period) => switch (period) {
    StatsPeriod.week => '지난 주',
    StatsPeriod.month => '지난 달',
    StatsPeriod.all => '',
  };

  /// "750 kg", or "4.2 t" from a tonne.
  static (String, String) weight(double kg) =>
      kg >= 1000 ? (_oneDecimal(kg / 1000), 't') : ('${kg.round()}', 'kg');

  static String _oneDecimal(num v) {
    final rounded = (v * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final now = volume.current;
    final before = volume.previous;
    final (lifted, liftedUnit) = weight(now.liftedKg);
    final empty = now.battles == 0 && now.holds == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchiveLogTitle(
          '${archivePeriodLabel(period)} 운동량',
          trailing: before == null
              ? null
              : _Legend(
                  now: archivePeriodLabel(period),
                  before: previousLabel(period),
                ),
        ),
        const SizedBox(height: archiveTitleGap),
        if (empty)
          ArchiveLogNote(
            holdsOnly ? '이 기간에 버티기 기록이 없어요.' : '이 기간에 이 폰에 남은 기록이 없어요.',
          )
        else
          ArchiveLogCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _VolumeRow(
                  pictogram: ArchivePictogram.flame,
                  name: '예상 소모 칼로리',
                  value: _oneDecimal(now.kcal),
                  unit: 'kcal',
                  now: now.kcal,
                  before: before?.kcal,
                  change: before == null
                      ? null
                      : _oneDecimal((now.kcal - before.kcal).abs()),
                  changeUnit: ' kcal',
                  down: before != null && now.kcal < before.kcal,
                  note: !holdsOnly && now.holds > 0
                      ? '버티기 ${now.holds}회 포함'
                      : null,
                ),
                if (!holdsOnly)
                  _VolumeRow(
                    pictogram: ArchivePictogram.dumbbell,
                    name: '들어 올린 무게',
                    value: lifted,
                    unit: liftedUnit,
                    now: now.liftedKg,
                    before: before?.liftedKg,
                    change: before == null
                        ? null
                        : () {
                            final (v, u) = weight(
                              (now.liftedKg - before.liftedKg).abs(),
                            );
                            return '$v $u';
                          }(),
                    down: before != null && now.liftedKg < before.liftedKg,
                    divided: true,
                  ),
              ],
            ),
          ),
        // Nothing to explain in a period without records (spec 12.3).
        if (!empty) ...[
          const SizedBox(height: _noteGap),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _VolumeKey(holdsOnly: holdsOnly),
                const SizedBox(height: _keyGap),
                // Its own node, heard after the card's rows rather than with
                // the section's title.
                Semantics(
                  container: true,
                  child: BodyWeightNote(
                    weightKg: volume.weightKg,
                    assumed: volume.weightAssumed,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// The design's 8 under the card, and 5 between its two lines.
  static const _noteGap = AppSpacing.s8;
  static const _keyGap = 5.0;
}

/// The 운동량 card's pictures named (spec 12.3): each in a 20 x 20 tile like
/// the card's, with the name the reports give its row. Only the pictures
/// the card shows, so 버티기's is calories alone. Not heard: the card's rows
/// already say their names.
class _VolumeKey extends StatelessWidget {
  const _VolumeKey({required this.holdsOnly});

  final bool holdsOnly;

  static const _tile = 20.0;
  static const _corner = AppRadius.bar;
  static const _edge = 1.5;
  static const _picture = 12.0;
  static const _wordGap = 5.0;
  static const _itemGap = 14.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.logNote
        .copyWith(color: AppColors.ink, fontWeight: FontWeight.w600);
    Widget item(ArchivePictogram pictogram, String name) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: _tile,
          height: _tile,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.cardHigh,
            border: Border.all(color: AppColors.ink, width: _edge),
            borderRadius: const BorderRadius.all(Radius.circular(_corner)),
          ),
          child: ArchivePictogramView(pictogram, size: _picture),
        ),
        const SizedBox(width: _wordGap),
        Text(name, style: style),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: _itemGap,
        runSpacing: _wordGap,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(ArchivePictogram.flame, '예상 소모 칼로리'),
          if (!holdsOnly) item(ArchivePictogram.dumbbell, '들어 올린 무게'),
        ],
      ),
    );
  }
}

/// This period's swatch (lime, ink edged) and the one before's (grey).
class _Legend extends StatelessWidget {
  const _Legend({required this.now, required this.before});

  final String now;
  final String before;

  static const _box = 10.0;
  static const _corner = 3.0;
  static const _edge = 1.5;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.logSmall
        .copyWith(color: AppColors.textSecondary);
    Widget item(Color color, String label, {bool edged = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: _box,
          height: _box,
          decoration: BoxDecoration(
            color: color,
            border: edged
                ? Border.all(color: AppColors.ink, width: _edge)
                : null,
            borderRadius: const BorderRadius.all(Radius.circular(_corner)),
          ),
        ),
        const SizedBox(width: AppSpacing.s4),
        Text(label, style: style),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: _gap,
        children: [
          item(AppColors.accent, now, edged: true),
          item(AppColors.inactive, before),
        ],
      ),
    );
  }
}

class _VolumeRow extends StatelessWidget {
  const _VolumeRow({
    required this.pictogram,
    required this.name,
    required this.value,
    required this.unit,
    required this.now,
    this.before,
    this.change,
    this.down = false,
    this.changeUnit = '',
    this.note,
    this.divided = false,
  });

  final ArchivePictogram pictogram;

  /// What a screen reader hears it as; the picture stands for it.
  final String name;
  final String value;
  final String unit;
  final double now;
  final double? before;

  /// The change's words without its sign; null without a period before.
  final String? change;
  final bool down;

  /// Written after [change] on its chip only.
  final String changeUnit;

  /// Heard by a screen reader only: no words under the numbers.
  final String? note;

  /// A line over it: the second row.
  final bool divided;

  static const _pad = 12.0;
  static const _rowGap = 6.0;
  static const _icon = 34.0;
  static const _iconGap = 10.0;
  static const _iconPicture = 20.0;
  static const _iconCorner = 10.0;
  static const _edge = 1.5;
  static const _bar = 10.0;
  static const _barCorner = 5.0;
  static const _chip = 24.0;
  static const _chipSide = 8.0;
  static const _chipCorner = 12.0;
  static const _line = 1.5;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final before = this.before;
    final change = this.change;
    final note = this.note;
    final most = [now, ?before, 1e-9].reduce((a, b) => a > b ? a : b);
    Widget bar(double value, {required bool current}) => Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: (value / most).clamp(0.0, 1.0),
        child: Container(
          height: _bar,
          decoration: BoxDecoration(
            color: current ? AppColors.accent : AppColors.inactive,
            border: current
                ? Border.all(color: AppColors.ink, width: _edge)
                : null,
            borderRadius: const BorderRadius.all(Radius.circular(_barCorner)),
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divided
            ? const Border(
                top: BorderSide(color: AppColors.border, width: _line),
              )
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _pad),
        child: Semantics(
          container: true,
          label: [
            '$name $value$unit',
            if (change != null) '${down ? '감소' : '증가'} $change',
            ?note,
          ].join(', '),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: _icon,
                      height: _icon,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.cardHigh,
                        border: Border.all(color: AppColors.ink, width: _edge),
                        borderRadius: const BorderRadius.all(
                          Radius.circular(_iconCorner),
                        ),
                      ),
                      child: ArchivePictogramView(
                        pictogram,
                        size: _iconPicture,
                      ),
                    ),
                    const SizedBox(width: _iconGap),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(value, style: text.logVolumeNumber),
                            const SizedBox(width: _ArchiveSummaryCard.unitGap),
                            Text(unit, style: text.logVolumeUnit),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (change != null)
                      Container(
                        height: _chip,
                        padding: const EdgeInsets.symmetric(
                          horizontal: _chipSide,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: down ? AppColors.cardHigh : AppColors.accent,
                          border: Border.all(
                            color: AppColors.ink,
                            width: _edge,
                          ),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(_chipCorner),
                          ),
                        ),
                        child: Text(
                          '${down ? '▼' : '▲'} $change$changeUnit',
                          maxLines: 1,
                          style: text.logChange,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s4 + _rowGap),
                bar(now, current: true),
                if (before != null) ...[
                  const SizedBox(height: _rowGap),
                  bar(before, current: false),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 전체 · 푸시업 · 스쿼트 · 버티기 on the 전체 tab (user, 2026-11-26).
class ArchiveScopeChips extends StatelessWidget {
  const ArchiveScopeChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ArchiveScope selected;
  final ValueChanged<ArchiveScope> onSelected;

  @override
  Widget build(BuildContext context) => ArchiveChips<ArchiveScope>(
    values: ArchiveScope.values,
    labelOf: (s) => s.label,
    selected: selected,
    onSelected: onSelected,
  );
}

/// "자주 받은 경고" for 버티기: the period's warnings, most first, as bars.
class ArchiveHoldWarnings extends StatelessWidget {
  const ArchiveHoldWarnings({super.key, required this.warnings});

  final List<({String words, int count})> warnings;

  @override
  Widget build(BuildContext context) {
    if (warnings.isEmpty) return const ArchiveLogNote('이 기간에 받은 경고가 없어요.');
    return _CountBars(rows: warnings);
  }
}

/// In the 전체 tab's place when the battles of the period failed to load:
/// one line and "다시 시도", in a card.
class ArchiveStatsRetry extends StatelessWidget {
  const ArchiveStatsRetry({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ArchiveLogNote(
    '기간별 기록을 불러오지 못했어요',
    trailing: OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
  );
}
