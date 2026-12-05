import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/korean_josa.dart';
import 'report_parts.dart';

/// A personal best the battle set, in points of its exercise.
class ResultNewBest {
  const ResultNewBest({
    required this.previous,
    required this.current,
    required this.gain,
  });

  /// The best before this battle.
  final int previous;

  /// This battle's score, the new best.
  final int current;

  /// How much higher it is.
  final int gain;
}

/// This battle among the latest ones, for the bar chart.
class ResultRecent {
  const ResultRecent({
    required this.scores,
    required this.firstPlayedAt,
    required this.average,
    required this.averageCount,
    required this.difference,
  });

  /// The scores oldest first, this battle last. The chart draws the last
  /// [ResultRecentCard.slots] of them. The report leaves the card out when
  /// the list is empty; the card itself needs at least this battle.
  final List<int> scores;

  /// When the first battle of [scores] was played.
  final DateTime firstPlayedAt;

  /// The average the dashed line marks, over [averageCount] battles.
  final int average;
  final int averageCount;

  /// This battle's score above (or, below zero, under) [average].
  final int difference;
}

/// The character card's values (A10 spec 2): who talks and how many lines
/// the talk has.
class ResultCoachEntry {
  const ResultCoachEntry({
    required this.characterId,
    required this.name,
    required this.ending,
    this.lineCount,
  });

  /// The character the user has now, drawn idle on the card.
  final String characterId;

  /// Its name on the tag, e.g. "물렁범".
  final String name;

  /// The ending after its sentences, e.g. "범".
  final String ending;

  /// The lines before the goal question; null while the talk loads, when
  /// the card's buttons wait.
  final int? lineCount;
}

/// Where the personal best and the latest battles go while the earlier
/// battles load: one quiet line in a card, never a 0 or an empty chart.
class ResultComparisonPlaceholder extends StatelessWidget {
  const ResultComparisonPlaceholder({super.key});

  /// The line it shows.
  static const text = '이전 기록을 불러오는 중…';

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.reportLine
        .copyWith(color: AppColors.textMuted);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        child: Text(text, style: style),
      ),
    );
  }
}

/// "최근 N판 중 이번 판": a bar per battle, this one in ink at the right,
/// the earlier ones gray, a dashed line at the average with its label, the
/// first battle's date under the left and this score under the right.
class ResultRecentCard extends StatelessWidget {
  const ResultRecentCard(this.recent, {super.key, this.best});

  final ResultRecent recent;

  /// A personal best this battle set: its chip row heads the card (A20
  /// spec 2); null for none.
  final ResultNewBest? best;

  /// Bars in the chart; with fewer battles the slots on the left stay
  /// empty, so this battle is always at the right.
  static const slots = 8;

  static const chartHeight = 96.0;

  /// The tallest bar, the highest score.
  static const barsHeight = 88.0;

  /// How far above the dashed line its label sits.
  static const _labelGap = AppSpacing.s4;

  /// Above this the label goes under the line, to stay in the chart.
  static const _labelBelowFrom = 60.0;

  /// How much of the lime shows behind a score above the average.
  static const _limeStrength = 0.6;

  /// Under the best's chip row.
  static const _bestGap = 10.0;

  /// The scores the chart draws, oldest first.
  List<int> get shown => recent.scores.length <= slots
      ? recent.scores
      : recent.scores.sublist(recent.scores.length - slots);

  /// [score]'s height in the chart: the highest score (or the average,
  /// when higher) is [barsHeight].
  double heightOf(num score) {
    final top = math.max(shown.fold(recent.average, math.max), 1);
    return (score / top * barsHeight).roundToDouble();
  }

  /// Whether this score is above the average: its chip is lime, else gray.
  bool get aboveAverage => recent.difference > 0;

  /// The average's chip: how far this score is above it or under it, or
  /// that it is the same.
  String get differenceText => switch (recent.difference) {
    0 => '평균과 같아요',
    > 0 => '평균보다 +${recent.difference}점',
    _ => '평균보다 ${recent.difference}점',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = this.shown;
    final small = text.labelSmall?.copyWith(fontWeight: FontWeight.w400);
    final lineAt = heightOf(recent.average);
    final date = recent.firstPlayedAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16,
          AppSpacing.s12,
          AppSpacing.s16,
          AppSpacing.s12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (best case final best?) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: ResultBestChip(best),
              ),
              const SizedBox(height: _bestGap),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    '최근 ${shown.length}판 중 이번 판',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                DecoratedBox(
                  decoration: AppHighlight.chip(
                    aboveAverage ? AppColors.accent : AppColors.border,
                    strength: aboveAverage ? _limeStrength : 1,
                  ),
                  child: Padding(
                    padding: AppHighlight.chipPadding,
                    child: Text(
                      differenceText,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Semantics(
              container: true,
              label:
                  '최근 ${shown.length}판 점수 ${shown.join(', ')}, '
                  '최근 ${recent.averageCount}판 평균 ${recent.average}',
              child: ExcludeSemantics(
                child: SizedBox(
                  height: chartHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: lineAt,
                        child: const CustomPaint(
                          size: Size.fromHeight(ResultDashedLine.width),
                          painter: ResultDashedLine(),
                        ),
                      ),
                      Positioned.fill(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var slot = 0; slot < slots; slot++) ...[
                              if (slot > 0)
                                const SizedBox(width: AppSpacing.s8),
                              Expanded(child: _barAt(slot, shown)),
                            ],
                          ],
                        ),
                      ),
                      Positioned(
                        left: 0,
                        bottom: lineAt > _labelBelowFrom
                            ? null
                            : lineAt + _labelGap,
                        top: lineAt > _labelBelowFrom
                            ? chartHeight - lineAt + _labelGap
                            : null,
                        child: ColoredBox(
                          color: AppColors.card,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              right: AppSpacing.s4,
                            ),
                            child: Text(
                              '최근 ${recent.averageCount}판 평균 '
                              '${recent.average}',
                              style: small?.copyWith(
                                color: AppColors.textSecondary,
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
            const SizedBox(height: AppSpacing.s4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${date.month}/${date.day}',
                  style: small?.copyWith(color: AppColors.textMuted),
                ),
                Text(
                  '이번 판 ${shown.last}',
                  style: small?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The bar in [slot], or nothing: the scores fill the slots from the
  /// right.
  Widget _barAt(int slot, List<int> shown) {
    final index = slot - (slots - shown.length);
    if (index < 0) return const SizedBox.shrink();
    final last = index == shown.length - 1;
    return Container(
      height: heightOf(shown[index]),
      decoration: BoxDecoration(
        color: last ? AppColors.ink : AppColors.inactive,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.bar),
          bottom: Radius.circular(AppRadius.mark),
        ),
      ),
    );
  }
}

/// The average's dashed line across the chart, in [AppColors.line].
class ResultDashedLine extends CustomPainter {
  const ResultDashedLine();

  static const width = 1.5;
  static const _dash = 4.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.line
      ..strokeWidth = width;
    final y = width / 2;
    for (var x = 0.0; x < size.width; x += _dash + _gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + _dash, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(ResultDashedLine oldDelegate) => false;
}

/// The way into the character's talk (A10 spec 2), as one row (A20 spec
/// 2, `Rp0C`): the character's face on lime at the left, "물렁범이 할 말이
/// 3개 있어요", and 이야기 듣기 on a lime pill and 건너뛰기 (straight to the
/// goal question). The buttons wait while the talk loads.
class ResultCoachCard extends StatelessWidget {
  const ResultCoachCard({
    super.key,
    required this.entry,
    required this.onListen,
    required this.onSkip,
  });

  final ResultCoachEntry entry;
  final VoidCallback onListen;
  final VoidCallback onSkip;

  static const edge = 2.0;
  static const radius = 16.0;
  static const buttonHeight = 32.0;
  static const _buttonRadius = 16.0;
  static const _playSize = 12.0;
  static const _rowGap = 6.0;
  static const _buttonGap = 10.0;

  /// The card's line: who has how many things to say, with 이 / 가 after
  /// the name; without the count while the talk loads.
  static String lineOf(ResultCoachEntry entry) {
    final who = Josa.iGa.after(entry.name);
    return switch (entry.lineCount) {
      final count? => '$who 할 말이 $count개 있어요',
      null => '$who 할 말이 있어요',
    };
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ready = entry.lineCount != null;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '캐릭터 피드백',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: const BorderRadius.all(Radius.circular(radius)),
          border: Border.all(color: AppColors.ink, width: edge),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Row(
            children: [
              ReportFace.story(
                key: const ValueKey('result-coach-character'),
                characterId: entry.characterId,
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lineOf(entry), style: text.coachButton),
                    const SizedBox(height: _rowGap),
                    Wrap(
                      spacing: _buttonGap,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilledButton(
                          onPressed: ready ? onListen : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, buttonHeight),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s12,
                            ),
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.ink,
                            disabledBackgroundColor: AppColors.border,
                            disabledForegroundColor: AppColors.textMuted,
                            side: const BorderSide(
                              color: AppColors.ink,
                              width: edge,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(_buttonRadius),
                              ),
                            ),
                            textStyle: text.archiveLabel,
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('이야기 듣기', maxLines: 1),
                              SizedBox(width: AppSpacing.s4),
                              Icon(ReportIcons.play, size: _playSize),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: ready ? onSkip : null,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, buttonHeight),
                            padding: EdgeInsets.zero,
                            foregroundColor: AppColors.textSecondary,
                            textStyle: text.coachSmall.copyWith(
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          child: const Text('건너뛰기'),
                        ),
                      ],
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

/// Said for a battle a player left before any counted rep: it has no form
/// report, so no talk and no detailed report (2026-11-29).
class ResultNoReportLine extends StatelessWidget {
  const ResultNoReportLine({super.key});

  static const text = '경기가 중간에 끝나 리포트가 없어요';

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: AppColors.textSecondary),
  );
}

/// The detailed report's numbers the game report previews (A20 spec 2):
/// the form score, the counted reps and the accuracy, each with its change
/// from the recent battles; a null change has no chip.
class ResultDetailPreview {
  const ResultDetailPreview({
    required this.score,
    required this.validReps,
    required this.accuracy,
    this.scoreChange,
    this.repsChange,
    this.accuracyChange,
    this.comparing = false,
  });

  /// 0 to 100; null when no part of the form was measured.
  final int? score;
  final int validReps;

  /// 0 to 100 %; null when no rep was judged.
  final int? accuracy;

  /// In points, reps and percentage points; null without a mean.
  final num? scoreChange;
  final num? repsChange;
  final num? accuracyChange;

  /// Whether the earlier battles are still being read: the chips' row is
  /// kept empty, so the cards under the card do not move when they come.
  final bool comparing;
}

/// 상세 리포트 보기 as a preview card (A20 spec 2, `Rp0C`): DETAIL REPORT on
/// an ink band, the form score, the counted reps and the accuracy with
/// their changes, and the lime button. The whole card opens the report.
class ResultDetailCard extends StatelessWidget {
  const ResultDetailCard({
    super.key,
    required this.preview,
    required this.onOpen,
  });

  final ResultDetailPreview preview;
  final VoidCallback onOpen;

  static const label = '상세 리포트 보기';
  static const edge = 2.0;
  static const radius = 16.0;
  static const _side = 14.0;
  static const _bandTop = 10.0;
  static const _valuesBottom = 6.0;
  static const _buttonTop = 10.0;
  static const _valueGap = 2.0;

  /// What a screen reader says of the card, e.g. "상세 리포트 보기, 자세 점수
  /// 87점, 인정 24회, 정확도 100%".
  static String wordsOf(ResultDetailPreview p) => [
    label,
    p.score == null ? '자세 점수 없음' : '자세 점수 ${p.score}점',
    '인정 ${p.validReps}회',
    p.accuracy == null ? '정확도 없음' : '정확도 ${p.accuracy}%',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = preview;
    Widget cell(
      String name,
      String? value,
      String unit,
      num? change,
      String changeUnit,
    ) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: text.statsAxis.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: _valueGap),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ReportNumber(
              value: value ?? '—',
              unit: value == null ? '' : unit,
              style: text.reportTheirScore,
              unitStyle: text.arcadeBossChip,
            ),
          ),
          if (value != null && change != null) ...[
            const SizedBox(height: _valueGap),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: ReportDeltaChip.of(change, unit: changeUnit),
            ),
          ] else if (p.comparing)
            const SizedBox(
              key: ValueKey('result-detail-chip-room'),
              height: _valueGap + ReportDeltaChip.height,
            ),
        ],
      ),
    );
    return Semantics(
      container: true,
      button: true,
      label: wordsOf(p),
      onTap: onOpen,
      child: ExcludeSemantics(
        child: Material(
          color: AppColors.card,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
            side: BorderSide(color: AppColors.ink, width: edge),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: AppColors.ink,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: _bandTop,
                      horizontal: _side,
                    ),
                    child: Row(
                      children: [
                        Text(
                          'DETAIL REPORT',
                          style: text.reportTag.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(
                          child: Text(
                            '자세 · 운동 · 변화',
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.coachSmall.copyWith(
                              color: AppColors.inactive,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _side,
                    _side,
                    _side,
                    _valuesBottom,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      cell(
                        '자세 점수',
                        p.score?.toString(),
                        '점',
                        p.scoreChange,
                        '점',
                      ),
                      cell('인정', '${p.validReps}', '회', p.repsChange, '회'),
                      cell(
                        '정확도',
                        p.accuracy?.toString(),
                        '%',
                        p.accuracyChange,
                        '%p',
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _side,
                    _buttonTop,
                    _side,
                    _side,
                  ),
                  child: ReportWideButton(
                    label: label,
                    onPressed: onOpen,
                    tone: ReportButtonTone.lime,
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

/// "개인 최고 갱신" (A20 spec 2): a trophy and the words on a 22-high lime
/// pill with an ink edge, then "125점 → 620점" with the new best in bold.
/// It heads the latest battles' card, or stands in a small card of its own
/// without one.
class ResultBestChip extends StatelessWidget {
  const ResultBestChip(this.best, {super.key});

  final ResultNewBest best;

  static const height = 22.0;
  static const _radius = 11.0;
  static const _edge = 1.5;
  static const _trophy = 13.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = text.coachSmall.copyWith(color: AppColors.textSecondary);
    return Semantics(
      container: true,
      label: '개인 최고 갱신, ${best.previous}점에서 ${best.current}점',
      child: ExcludeSemantics(
        child: Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(_radius),
                  ),
                  border: Border.all(color: AppColors.ink, width: _edge),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        ReportIcons.trophy,
                        size: _trophy,
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: AppSpacing.s4),
                      Text('개인 최고 갱신', style: text.coachSmallBold),
                    ],
                  ),
                ),
              ),
            ),
            Text.rich(
              TextSpan(
                text: '${best.previous}점 → ',
                children: [
                  TextSpan(
                    text: '${best.current}점',
                    style: quiet.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              style: quiet,
            ),
          ],
        ),
      ),
    );
  }
}

/// A personal best without the latest battles' card: its chip row in a
/// small card of its own.
class ResultBestCard extends StatelessWidget {
  const ResultBestCard(this.best, {super.key});

  final ResultNewBest best;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ResultBestChip(best),
      ),
    ),
  );
}
