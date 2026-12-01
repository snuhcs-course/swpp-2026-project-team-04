import 'package:flutter/material.dart';

import '../models/exercise_type_korean.dart';
import '../models/game_score.dart';
import '../models/hold_record.dart';
import '../models/match_record.dart';
import '../theme/app_theme.dart';
import 'archive_cards.dart';
import 'archive_chart.dart';

/// The head of one day in the journal's 경기 tab (A18 spec 5): its name in
/// Do Hyeon, "오늘" or "어제" with the date beside it ("11.30 (월)"), or the
/// date with its weekday ("11.29" "(일)"); how many on the right.
class ArchiveDayHeader extends StatelessWidget {
  const ArchiveDayHeader({
    super.key,
    required this.date,
    required this.count,
    required this.now,
    this.unit = '경기',
  });

  /// Local midnight of the day.
  final DateTime date;
  final int count;

  /// For "오늘" and "어제".
  final DateTime now;

  /// What [count] counts: "경기", or "기록" when holds are among them.
  final String unit;

  static const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  /// "오늘 · 11.24 (화)", "어제 · 11.23 (월)" or "11.21 (토)": what a screen
  /// reader hears.
  static String dayLine(DateTime date, DateTime now) {
    final (name, rest) = dayParts(date, now);
    return name == null ? rest : '$name · $rest';
  }

  /// The day's two parts as drawn: ("오늘", "11.24 (화)"), ("어제", …), or
  /// (null, "11.21 (토)") for an older day, which [dayLine] says whole.
  static (String?, String) dayParts(DateTime date, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final label =
        '${day.month}.${day.day.toString().padLeft(2, '0')} '
        '(${_weekdays[day.weekday - 1]})';
    if (day == today) return ('오늘', label);
    if (day == DateTime(today.year, today.month, today.day - 1)) {
      return ('어제', label);
    }
    return (null, label);
  }

  /// The gaps of the design: 14 over a day (18 after one), 7 under.
  static const _over = 14.0;
  static const _under = 7.0;
  static const _nameGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (name, rest) = dayParts(date, now.toLocal());
    // An older day: the date leans, its weekday quiet beside it.
    final big = name ?? rest.split(' ').first;
    final small = name == null ? rest.split(' ').last : rest;
    final quiet = AppColors.textSecondary;
    return Semantics(
      header: true,
      label: '${dayLine(date, now.toLocal())}\n$count$unit',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: _over, bottom: _under),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              ArchiveLean(child: Text(big, style: text.logDayName)),
              const SizedBox(width: _nameGap),
              Expanded(
                child: Text(
                  small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.logDayDate.copyWith(color: quiet),
                ),
              ),
              Text(
                '$count$unit',
                style: text.logDayCount.copyWith(color: quiet),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of the 경기 tab's list (A18 spec 5, design `Ui12LogA_Match`): a
/// 60 high white card with an ink edge; the picture's cell on the left, the
/// words, the number on the right and the result's cell at the far right.
class _ArchiveRowFrame extends StatelessWidget {
  const _ArchiveRowFrame({
    required this.pictogram,
    required this.title,
    required this.detail,
    required this.number,
    required this.unit,
    required this.under,
    required this.result,
    required this.resultColor,
    this.badge,
    this.stars,
    this.onTap,
  });

  final ArchivePictogram pictogram;
  final String title;
  final String detail;
  final String number;
  final String unit;
  final String under;
  final String result;
  final Color resultColor;
  final Widget? badge;

  /// Drawn in place of [under]: the stars earned of the stage's.
  final ({int earned, int of})? stars;
  final VoidCallback? onTap;

  static const height = 60.0;
  static const _edge = 1.5;
  static const _corner = 10.0;
  static const _pictureCell = 52.0;
  static const _picture = 28.0;
  static const _resultCell = 56.0;
  static const _side = 10.0;
  static const _badgeGap = 5.0;
  static const _lineGap = 2.0;
  static const _shortResult = 2;
  static const _star = 15.0;

  /// The most of the row's width the number may take before it shrinks.
  static const _numberShare = 0.4;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final quiet = AppColors.textSecondary;
    final badge = this.badge;
    const line = BorderSide(color: AppColors.ink, width: _edge);
    // The number keeps its own width up to [_numberShare] of the row and
    // only then shrinks; the words take the rest.
    return LayoutBuilder(
      builder: (context, constraints) => Material(
        color: AppColors.card,
        shape: const RoundedRectangleBorder(
          side: line,
          borderRadius: BorderRadius.all(Radius.circular(_corner)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: height),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: _pictureCell,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.cardHigh,
                      border: Border(right: line),
                    ),
                    child: ArchivePictogramView(pictogram, size: _picture),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _side),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.logRowTitle,
                                ),
                              ),
                              if (badge != null) ...[
                                const SizedBox(width: _badgeGap),
                                badge,
                              ],
                            ],
                          ),
                          const SizedBox(height: _lineGap),
                          Text(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.logRowDetail.copyWith(color: quiet),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * _numberShare,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _side),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: number,
                                    style: text.logRowScore,
                                  ),
                                  TextSpan(
                                    text: ' $unit',
                                    style: text.logRowUnit,
                                  ),
                                ],
                              ),
                              maxLines: 1,
                            ),
                            const SizedBox(height: _lineGap),
                            if (stars case (:final earned, of: final count))
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < count; i++)
                                    ArchivePictogramView(
                                      i < earned
                                          ? ArchivePictogram.star
                                          : ArchivePictogram.starOff,
                                      size: _star,
                                    ),
                                ],
                              )
                            else
                              Text(
                                under,
                                maxLines: 1,
                                style: text.logRowUnit.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: quiet,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: _resultCell,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: resultColor,
                      border: const Border(left: line),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ArchiveLean(
                        alignment: Alignment.center,
                        child: Text(
                          result,
                          maxLines: 1,
                          style: result.length > _shortResult
                              ? text.logResultLong
                              : text.logResult,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One battle in the journal's 경기 tab (A18 spec 5): its exercise's
/// picture, "vs 러너" with a crown when it raised the exercise's best,
/// "푸시업 · 온라인 · 16:04", the user's score and counted reps, and the
/// result's cell (승, KO승 lime; 패, KO패 pink; 무 as before). An arcade
/// battle names its stage in the title. Tappable when [onTap] is set.
class ArchiveMatchRow extends StatelessWidget {
  const ArchiveMatchRow({
    super.key,
    required this.match,
    this.bestGain,
    this.onTap,
  });

  final MatchRecord match;

  /// How much the battle beat the earlier best; null for no crown.
  final int? bestGain;
  final VoidCallback? onTap;

  static const minHeight = _ArchiveRowFrame.height;

  /// The result's word: "승", "KO승", "패", "KO패" or "무".
  static String chipLabel(MatchRecord match) {
    final ko = match.gameEnd == GameEnd.ko ? 'KO' : '';
    return switch (match.outcome) {
      MatchOutcome.win => '$ko승',
      MatchOutcome.lose => '$ko패',
      MatchOutcome.draw => '무',
    };
  }

  /// The result's cell: a win lime, a loss pink, a draw as before.
  static Color resultColor(MatchOutcome outcome) => switch (outcome) {
    MatchOutcome.win => AppColors.accent,
    MatchOutcome.lose => AppColors.opponent,
    MatchOutcome.draw => AppColors.facetLight,
  };

  /// "vs 러너"; an arcade battle names its stage instead: "STAGE 8".
  static String titleLine(MatchRecord match) {
    final arcade = _arcade.firstMatch(match.opponentName);
    if (arcade != null) return arcade.group(1)!;
    return 'vs ${match.opponentName}';
  }

  /// The name an arcade battle keeps: "STAGE 8 · 물렁범" or
  /// "STAGE 6 R1 · 물렁범" (`Opponent.arcadeName`).
  static final _arcade = RegExp(r'^(STAGE \d+(?: R[12])?) · (.+)$');

  /// "푸시업 · 온라인 · 16:04 · 상대 나감": the exercise, the kind when the
  /// server said it, the time when kept, and the opponent leaving.
  static String detailLine(MatchRecord match) {
    final at = match.playedAt?.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return [
      match.exercise.koreanName,
      switch (match.isOnline) {
        true => '온라인',
        false => '아케이드',
        null => null,
      },
      if (at != null) '${two(at.hour)}:${two(at.minute)}',
      if (match.opponentLeft) '상대 나감',
    ].nonNulls.join(' · ');
  }

  /// The score's words: "15점", or the reps for a battle without a score.
  static String scoreWords(MatchRecord match) {
    final score = match.myScore;
    return score == null ? '${match.myReps}회' : '$score점';
  }

  @override
  Widget build(BuildContext context) {
    final gain = bestGain;
    final score = match.myScore;
    final result = chipLabel(match);
    // One node for a screen reader: the row's words and its tap.
    return Semantics(
      container: true,
      button: onTap != null,
      label: [
        result,
        titleLine(match),
        detailLine(match),
        scoreWords(match),
        if (score != null) '인정 ${match.myReps}회',
        if (gain != null) '${_BestCrown.label}, 최고 기록 $gain점 경신',
      ].join('\n'),
      onTap: onTap,
      excludeSemantics: true,
      child: _ArchiveRowFrame(
        pictogram: exercisePictogram(match.exercise),
        title: titleLine(match),
        detail: detailLine(match),
        number: '${score ?? match.myReps}',
        unit: score == null ? '회' : '점',
        under: score == null ? '' : '${match.myReps}회',
        result: result,
        resultColor: resultColor(match.outcome),
        badge: gain == null ? null : const _BestCrown(),
        onTap: onTap,
      ),
    );
  }
}

/// The crown beside a battle's title when it raised the exercise's best:
/// an ink crown on an amber disc with an ink edge.
class _BestCrown extends StatelessWidget {
  const _BestCrown();

  static const label = '개인 최고';
  static const _size = 20.0;
  static const _edge = 1.5;
  static const _crown = 12.0;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('archive-best-badge'),
    width: _size,
    height: _size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.warning,
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.ink, width: _edge),
    ),
    child: const ArchivePictogramView(
      ArchivePictogram.crown,
      size: _crown,
      crownFill: AppColors.ink,
    ),
  );
}

/// One played hold in the journal's 경기 tab (A18 spec 5): its pose's
/// picture, "STAGE 3 · 하이 플랭크", "버티기 · 21:10 · 경고 2", the time held
/// and its stars, and the result's cell ("클리어" lime, "실패" pink).
/// Tappable when [onTap] is set: the hold's report.
class ArchiveHoldRow extends StatelessWidget {
  const ArchiveHoldRow({super.key, required this.hold, this.onTap});

  final HoldRecord hold;
  final VoidCallback? onTap;

  /// "STAGE 3", as an arcade battle names its stage.
  static String titleLine(HoldRecord hold) => 'STAGE ${hold.stage}';

  /// "하이 플랭크 · 21:10": the pose first, as a battle's exercise is (A18
  /// spec 5); the pose says it was a hold. The warnings are heard only
  /// ([warningWords]): the line fits a 360 wide phone without them.
  static String detailLine(HoldRecord hold) {
    final at = hold.endedAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${hold.pose.label} · ${two(at.hour)}:${two(at.minute)}';
  }

  /// "버티기 · 경고 2", or "버티기": what a screen reader hears after the line.
  static String warningWords(HoldRecord hold) => [
    '버티기',
    if (hold.warnings.isNotEmpty) '경고 ${hold.warnings.length}',
  ].join(' · ');

  /// "24.6".
  static String heldWords(HoldRecord hold) {
    final tenths = (hold.held.inMilliseconds / 100).round() / 10;
    return tenths == tenths.roundToDouble()
        ? tenths.toStringAsFixed(0)
        : tenths.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final cleared = hold.stars > 0;
    final result = cleared ? '클리어' : '실패';
    return Semantics(
      container: true,
      button: onTap != null,
      label: [
        result,
        titleLine(hold),
        detailLine(hold),
        warningWords(hold),
        '${heldWords(hold)}초 버팀',
        '별 ${hold.stars}/${hold.starSeconds.length}',
      ].join('\n'),
      onTap: onTap,
      excludeSemantics: true,
      child: _ArchiveRowFrame(
        pictogram: holdPictogram(hold.pose),
        title: titleLine(hold),
        detail: detailLine(hold),
        number: heldWords(hold),
        unit: '초',
        under: '',
        stars: (earned: hold.stars, of: hold.starSeconds.length),
        result: result,
        resultColor: cleared ? AppColors.accent : AppColors.opponent,
        onTap: onTap,
      ),
    );
  }
}
