import 'package:flutter/material.dart';

import '../services/feedback/coach_script.dart';
import '../theme/app_theme.dart';
import 'character_figure.dart';
import 'coach_parts.dart';

/// The parts the redrawn reports share (A20): the game report's preview,
/// the detailed report, its form analysis screen and the hold report. Each
/// is drawn from the confirmed designs (`RpF0`, `RpF1B`, `RpF2`, `RpH`) at
/// their 360-wide sizes.

/// The icons the reports use: the app's Material rounded icons, standing in
/// for the designs' line icons (user, 2026-12-01).
abstract final class ReportIcons {
  static const rising = Icons.trending_up_rounded;
  static const falling = Icons.trending_down_rounded;
  static const flat = Icons.trending_flat_rounded;
  static const target = Icons.track_changes_rounded;
  static const trophy = Icons.emoji_events_rounded;
  static const reps = Icons.autorenew_rounded;
  static const fire = Icons.local_fire_department_rounded;
  static const dumbbell = Icons.fitness_center_rounded;
  static const clock = Icons.schedule_rounded;
  static const shield = Icons.shield_rounded;
  static const star = Icons.star_rounded;
  static const check = Icons.check_rounded;
  static const arrow = Icons.arrow_forward_rounded;
  static const play = Icons.play_arrow_rounded;
}

/// A signed change with its unit, e.g. "+12점", "−3회", "+2.9 kcal": the
/// value rounded to [decimals], a minus sign (U+2212) when below zero and
/// no sign at zero. [unit] is written as given (a Latin unit takes its
/// space: " kcal").
String reportSigned(num value, {int decimals = 0, String unit = ''}) {
  final rounded = value.toStringAsFixed(decimals);
  if (double.parse(rounded) == 0) {
    return '${(0.0).toStringAsFixed(decimals)}$unit';
  }
  return value > 0 ? '+$rounded$unit' : '−${rounded.substring(1)}$unit';
}

/// Whether [value] rounded to [decimals] is above zero: its chip is lime.
bool reportUp(num value, {int decimals = 0}) =>
    double.parse(value.toStringAsFixed(decimals)) > 0;

/// A white band the width of the screen, 20 inside: every part of a report
/// is one, with the screen's grey between them.
class ReportSection extends StatelessWidget {
  const ReportSection({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.card,
    child: Padding(padding: const EdgeInsets.all(AppSpacing.s20), child: child),
  );
}

/// A report section's title in Black Han Sans 22, and a quiet line at its
/// right ([detail]: 13, or 12 with [smallDetail]). The three reports share
/// it; 운동일지 keeps its own title.
class ReportSectionTitle extends StatelessWidget {
  const ReportSectionTitle(
    this.title, {
    super.key,
    this.detail,
    this.smallDetail = false,
  });

  final String title;
  final String? detail;
  final bool smallDetail;

  /// The most of the row the line at the right takes before it shrinks.
  static const detailShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detail = this.detail;
    return LayoutBuilder(
      builder: (context, box) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          // The line at the right stays on one line (the designs' nowrap),
          // shrinking only past its share; the title takes the rest.
          Flexible(
            child: Semantics(
              header: true,
              child: Text(title, style: text.reportSectionTitle),
            ),
          ),
          if (detail != null) ...[
            const SizedBox(width: AppSpacing.s8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: box.maxWidth * detailShare),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  detail,
                  maxLines: 1,
                  softWrap: false,
                  style: smallDetail
                      ? text.coachSmall.copyWith(color: AppColors.textSecondary)
                      : text.feedbackMeta,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A change against the recent mean on a 22-high chip: lime-tinted when it
/// went up ([up]), grey otherwise; Oxanium 700, 12.
class ReportDeltaChip extends StatelessWidget {
  const ReportDeltaChip(this.label, {super.key, required this.up});

  /// [value] rounded to [decimals], signed, with [unit].
  ReportDeltaChip.of(num value, {super.key, int decimals = 0, String unit = ''})
    : label = reportSigned(value, decimals: decimals, unit: unit),
      up = reportUp(value, decimals: decimals);

  final String label;
  final bool up;

  static const height = 22.0;
  static const _radius = 8.0;
  static const _side = 7.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: up ? AppColors.selectedFill : AppColors.cardHigh,
          borderRadius: const BorderRadius.all(Radius.circular(_radius)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _side),
          child: Center(
            widthFactor: 1,
            child: Text(label, maxLines: 1, style: text.logChange),
          ),
        ),
      ),
    );
  }
}

/// How a part did, as the reports' grade pills say it.
enum ReportGrade { high, standard, low, unmeasured }

/// A grade on a 22-high pill: 우수 lime with an ink edge, 표준 grey, 부족
/// amber at 18 % with an amber edge, 측정 안 됨 white and quiet.
class ReportGradePill extends StatelessWidget {
  const ReportGradePill({super.key, required this.grade, required this.label});

  final ReportGrade grade;
  final String label;

  static const height = 22.0;
  static const _radius = 11.0;
  static const _edge = 1.5;
  static const _side = AppSpacing.s8;

  /// The 부족 fill: the warning amber at 18 %, as the hold report's warning
  /// chip (no new color, 12/1).
  static const lowTint = 0.18;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (fill, edge) = switch (grade) {
      ReportGrade.high => (AppColors.accent, AppColors.ink),
      ReportGrade.standard => (AppColors.cardHigh, AppColors.border),
      ReportGrade.low => (
        AppColors.warning.withValues(alpha: lowTint),
        AppColors.warning,
      ),
      ReportGrade.unmeasured => (AppColors.card, AppColors.border),
    };
    final style = grade == ReportGrade.unmeasured
        ? text.statsAxis.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          )
        : text.coachSmallBold;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: const BorderRadius.all(Radius.circular(_radius)),
          border: Border.all(color: edge, width: _edge),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _side),
          child: Center(
            widthFactor: 1,
            child: Text(label, maxLines: 1, softWrap: false, style: style),
          ),
        ),
      ),
    );
  }
}

/// A number with its unit, e.g. "24" + "회": the number in [style], the
/// unit small and bold after it.
class ReportNumber extends StatelessWidget {
  const ReportNumber({
    super.key,
    required this.value,
    required this.unit,
    required this.style,
    required this.unitStyle,
    this.unitGap = 2,
  });

  final String value;
  final String unit;
  final TextStyle style;
  final TextStyle unitStyle;
  final double unitGap;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: value, style: style),
        if (unit.isNotEmpty) ...[
          WidgetSpan(child: SizedBox(width: unitGap)),
          TextSpan(text: unit, style: unitStyle),
        ],
      ],
    ),
    maxLines: 1,
    softWrap: false,
  );
}

/// A white tile with a 1.5 grey edge, 16 round, 12 inside: the reports'
/// number cards (운동 분석, the hold's 자세 분석).
class ReportTile extends StatelessWidget {
  const ReportTile({super.key, required this.child, this.padding});

  final Widget child;

  /// 12 all round by default.
  final EdgeInsets? padding;

  static const radius = 16.0;
  static const edge = 1.5;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: const BorderRadius.all(Radius.circular(radius)),
      border: Border.all(color: AppColors.border, width: edge),
    ),
    child: Padding(
      padding: padding ?? const EdgeInsets.all(AppSpacing.s12),
      child: child,
    ),
  );
}

/// One number card of 운동 분석 (`Rp4A`): an 18 icon, the name (11/600),
/// the value (Oxanium 800, 22) with its unit, and the change chip when
/// there is a mean to compare with. A long value shrinks to fit.
class ReportStatTile extends StatelessWidget {
  const ReportStatTile({
    super.key,
    this.icon,
    required this.name,
    required this.value,
    required this.unit,
    this.change,
    this.grade,
    this.valueStyle,
  });

  /// The 18 icon over the name; none on the hold report's grade cards.
  final IconData? icon;
  final String name;
  final String value;
  final String unit;

  /// The chip under the value; null leaves it out.
  final ReportDeltaChip? change;

  /// A grade pill under the value instead (the hold report); null for none.
  final ReportGradePill? grade;

  /// The value's style; Oxanium 800, 22 by default.
  final TextStyle? valueStyle;

  static const iconSize = 18.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final change = this.change, grade = this.grade;
    return Semantics(
      container: true,
      label: [
        '$name $value$unit',
        if (change != null) '최근 평균보다 ${change.label}',
        ?grade?.label,
      ].join(', '),
      child: ExcludeSemantics(
        child: ReportTile(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon case final icon?) ...[
                ExcludeSemantics(
                  child: Icon(icon, size: iconSize, color: AppColors.ink),
                ),
                const SizedBox(height: _gap),
              ],
              ExcludeSemantics(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.statsAxis.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: _gap),
              ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: ReportNumber(
                    value: value,
                    unit: unit,
                    style: valueStyle ?? text.statsMark,
                    unitStyle: text.statsAxis.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              if (change != null) ...[
                const SizedBox(height: _gap),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: change,
                ),
              ],
              if (grade != null) ...[
                const SizedBox(height: _gap),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: grade,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// [children] side by side at the same width, 8 apart, as tall as the
/// tallest.
class ReportTileRow extends StatelessWidget {
  const ReportTileRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s8),
          Expanded(child: child),
        ],
      ],
    ),
  );
}

/// One highlight as a badge card (`Rp5B`): a 40 ink box with a lime 20
/// icon, and the line in 12/700 under it, centred. One not reached yet
/// ([achieved] false) is grey: its box on the light grey, icon and line
/// quiet.
class ReportBadgeCard extends StatelessWidget {
  const ReportBadgeCard({
    super.key,
    required this.icon,
    required this.text,
    required this.achieved,
  });

  final IconData icon;
  final String text;
  final bool achieved;

  static const box = 40.0;
  static const iconSize = 20.0;
  static const _boxRadius = 12.0;
  static const _lineHeight = 1.35;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: achieved ? text : '아직, $text',
      child: ExcludeSemantics(
        child: ReportTile(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.s12,
            horizontal: AppSpacing.s8,
          ),
          child: Column(
            children: [
              SizedBox.square(
                dimension: box,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: achieved ? AppColors.ink : AppColors.cardHigh,
                    borderRadius: const BorderRadius.all(
                      Radius.circular(_boxRadius),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: achieved
                        ? AppColors.accent
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                // Lines break only between words (the design's keep-all).
                CoachMarkedText.keepWords(text),
                textAlign: TextAlign.center,
                style: styles.coachSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  height: _lineHeight,
                  color: achieved ? AppColors.ink : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reports' head on ink (`Rp1B`, 머리 B): back in white, "REPORT" and
/// the date at the right in grey, a line under it in the band's grey.
class ReportHeaderBand extends StatelessWidget {
  const ReportHeaderBand({
    super.key,
    required this.date,
    this.title = 'REPORT',
  });

  final String date;
  final String title;

  static const height = 56.0;
  static const _iconSize = 22.0;

  /// The design's 36 back button 16 from the edge, its icon centred at
  /// 34: the 48 tap target starts at 10.
  static const _side = 10.0;

  /// The design's 10 after the 36 button, less the tap target's extra 6.
  static const _titleGap = AppSpacing.s4;
  static const _dateGap = 10.0;

  /// The most of the band the date takes before it shrinks; whole always.
  static const dateShare = 0.6;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.ink,
        border: Border(bottom: BorderSide(color: AppColors.arcadeBand)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: height),
        child: Padding(
          padding: const EdgeInsets.only(left: _side, right: AppSpacing.s16),
          child: LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                IconButton(
                  tooltip: '뒤로',
                  onPressed: () => Navigator.maybePop(context),
                  color: AppColors.onInk,
                  icon: const Icon(Icons.chevron_left_rounded, size: _iconSize),
                ),
                const SizedBox(width: _titleGap),
                // The date, the only place it is shown (spec 3.1), keeps its
                // whole width up to its share and shrinks past it, never cut;
                // the title gives way.
                Expanded(
                  child: Semantics(
                    header: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        maxLines: 1,
                        style: text.reportBandTitle.copyWith(
                          color: AppColors.onInk,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: _dateGap),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: box.maxWidth * dateShare,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      date,
                      maxLines: 1,
                      softWrap: false,
                      style: text.logChange.copyWith(color: AppColors.inactive),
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

/// The score on ink under the head (`Rp1B`): the lime tag and the line
/// under it at the left, the score in lime with "점" at the right, a 0–100
/// bar, and the change chip. Without a [score] it says "—" and draws no
/// bar; without a [change] there is no chip.
class ReportScorePanel extends StatelessWidget {
  const ReportScorePanel({
    super.key,
    required this.tag,
    required this.line,
    required this.score,
    required this.change,
    required this.label,
  });

  /// "FORM SCORE" or "HOLD SCORE".
  final String tag;

  /// e.g. "스쿼트 · vs ths · 30초".
  final String line;

  /// 0 to 100; null when not known.
  final int? score;

  /// The change from the recent mean, whole points; null without a mean.
  final num? change;

  /// What a screen reader says of the score, e.g. "자세 점수".
  final String label;

  static const barHeight = 10.0;
  static const _barRadius = 5.0;
  static const _chipHeight = 24.0;
  static const _chipRadius = 8.0;
  static const _chipSide = 9.0;
  static const _top = 18.0;
  static const _barGap = 14.0;
  static const _tickGap = 6.0;
  static const _chipGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final score = this.score, change = this.change;
    final quiet = text.statsBarValue.copyWith(color: AppColors.inactive);
    return ColoredBox(
      color: AppColors.ink,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s20,
          _top,
          AppSpacing.s20,
          AppSpacing.s20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tag,
                        style: text.reportTag.copyWith(color: AppColors.accent),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        line,
                        style: text.feedbackMeta.copyWith(
                          color: AppColors.inactive,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Semantics(
                  container: true,
                  label: score == null ? '$label 없음' : '$label $score점',
                  child: ExcludeSemantics(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          score == null ? '—' : '$score',
                          style: text.reportFormScore.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s4),
                        Text(
                          '점',
                          style: text.reportCardTitle.copyWith(
                            color: AppColors.onInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (score != null) ...[
              const SizedBox(height: _barGap),
              ExcludeSemantics(
                child: SizedBox(
                  height: barHeight,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(
                      Radius.circular(_barRadius),
                    ),
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: ColoredBox(color: AppColors.arcadeBand),
                        ),
                        FractionallySizedBox(
                          key: const ValueKey('report-score-fill'),
                          widthFactor: (score / 100).clamp(0.0, 1.0),
                          heightFactor: 1,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.all(
                                Radius.circular(_barRadius),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: _tickGap),
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('0', style: quiet),
                    Text('50', style: quiet),
                    Text('100', style: quiet),
                  ],
                ),
              ),
            ],
            if (change != null) ...[
              const SizedBox(height: _chipGap),
              Align(
                alignment: Alignment.centerLeft,
                // Its own node, not merged into the tag's words above.
                child: Semantics(
                  container: true,
                  label: '최근 평균보다 ${reportSigned(change, unit: '점')}',
                  child: ExcludeSemantics(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: _chipHeight),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.arcadeBand,
                          borderRadius: BorderRadius.all(
                            Radius.circular(_chipRadius),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _chipSide,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              reportSigned(change, unit: '점'),
                              style: text.coachChipNumber.copyWith(
                                color: reportUp(change)
                                    ? AppColors.accent
                                    : AppColors.onInk,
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
      ),
    );
  }
}

/// A character's face in a lime circle with an ink edge: the rig's figure
/// at [scale], its box placed at [offset] inside the circle, as the
/// designs' `ChB` imports place it.
class ReportFace extends StatelessWidget {
  const ReportFace({
    super.key,
    required this.characterId,
    required this.size,
    required this.scale,
    required this.offset,
  });

  /// The coach line's 52 face (`Rp8A`).
  const ReportFace.coach({super.key, required this.characterId})
    : size = 52,
      scale = 0.52,
      offset = const Offset(-12, -4);

  /// The game report's 64 face (`Rp0C`).
  const ReportFace.story({super.key, required this.characterId})
    : size = 64,
      scale = 0.55,
      offset = const Offset(-6, -2);

  final String characterId;
  final double size;
  final double scale;
  final Offset offset;

  static const edge = 2.0;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.accent,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.ink, width: edge),
        ),
        child: ClipOval(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                // As the design's CSS: from inside the edge.
                left: offset.dx,
                top: offset.dy,
                child: CharacterFigure(characterId: characterId, scale: scale),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 코치 한마디's bubble (`Rp8A`): the face of the character that played,
/// and its name tag and line in a white bubble with an ink edge whose
/// top-left corner points at the face. Marked pieces are bold on the lime
/// highlighter.
class ReportCoachBubble extends StatelessWidget {
  const ReportCoachBubble({
    super.key,
    required this.characterId,
    required this.name,
    required this.pieces,
  });

  final String characterId;
  final String name;
  final List<CoachPiece> pieces;

  static const _edge = 2.0;
  static const _corner = 4.0;
  static const _round = 14.0;
  static const _gap = 10.0;
  static const _side = 14.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '$name, ${pieces.map((p) => p.text).join()}',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportFace.coach(characterId: characterId),
            const SizedBox(width: _gap),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  border: Border.all(color: AppColors.ink, width: _edge),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(_corner),
                    topRight: Radius.circular(_round),
                    bottomLeft: Radius.circular(_round),
                    bottomRight: Radius.circular(_round),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.s12,
                    horizontal: _side,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: text.characterTagName.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      CoachMarkedText(
                        pieces: pieces,
                        style: text.coachCardLine,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How a [ReportWideButton] is filled.
enum ReportButtonTone {
  /// Ink with white words: 자세 분석 자세히 보기 (50 high, 14 round).
  ink,

  /// Lime with an ink edge: the game report's 상세 리포트 보기 (46, 12).
  lime,

  /// White with an ink edge: the arcade hold result's 상세 리포트 보기 (46,
  /// 12).
  white,
}

/// A full-width button with its words and an arrow at the centre: the
/// reports' way into the next screen.
class ReportWideButton extends StatelessWidget {
  const ReportWideButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.tone,
  });

  final String label;
  final VoidCallback? onPressed;
  final ReportButtonTone tone;

  static const inkHeight = 50.0;
  static const height = 46.0;
  static const _inkRadius = 14.0;
  static const _radius = 12.0;
  static const _edge = 2.0;
  static const _arrow = 16.0;
  static const _side = 14.0;
  static const _arrowGap = 6.0;
  static const _inkArrowGap = AppSpacing.s8;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ink = tone == ReportButtonTone.ink;
    final words = ink ? AppColors.onInk : AppColors.ink;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(ink ? inkHeight : height),
        padding: const EdgeInsets.symmetric(horizontal: _side),
        backgroundColor: switch (tone) {
          ReportButtonTone.ink => AppColors.ink,
          ReportButtonTone.lime => AppColors.accent,
          ReportButtonTone.white => AppColors.card,
        },
        foregroundColor: words,
        side: ink
            ? BorderSide.none
            : const BorderSide(color: AppColors.ink, width: _edge),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(ink ? _inkRadius : _radius),
          ),
        ),
        textStyle: text.reportCardTitle,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, maxLines: 1, style: TextStyle(color: words)),
            SizedBox(width: ink ? _inkArrowGap : _arrowGap),
            Icon(ReportIcons.arrow, size: _arrow, color: words),
          ],
        ),
      ),
    );
  }
}
