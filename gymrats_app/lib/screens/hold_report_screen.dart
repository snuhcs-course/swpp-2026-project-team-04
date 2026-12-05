import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/character_rig.dart';
import '../models/hold_record.dart';
import '../services/feedback/coach_script.dart';
import '../services/feedback/hold_metrics.dart';
import '../services/feedback/hold_record_store.dart';
import '../services/user/user_repository.dart';
import '../theme/app_theme.dart';
import '../viewmodels/character_viewmodel.dart';
import '../viewmodels/hold_report_viewmodel.dart';
import '../widgets/archive_cards.dart';
import '../widgets/body_weight_note.dart';
import '../widgets/report_charts.dart';
import '../widgets/report_parts.dart';

/// The report of one played hold (P13, design H-A; drawn as A20 spec 5 with
/// the match reports' parts): the date and the hold score on ink, 자세 분석
/// (the time line of the hold, its keep rate, warnings and goal, and the
/// most frequent warning), 운동 분석 (time held and calories), the
/// highlights, 변화 over the last holds of the pose, and the coach's line.
class HoldReportScreen extends StatefulWidget {
  const HoldReportScreen({
    super.key,
    required this.record,
    this.store,
    this.weightKg,
    this.accountId,
  });

  final HoldRecord record;

  /// The holds kept on the phone, for the comparisons.
  final HoldRecordStore? store;

  /// The user's body weight; null uses 65 kg and says so.
  final double? weightKg;

  /// The signed-in account, for a record kept before accounts.
  final int? accountId;

  @override
  State<HoldReportScreen> createState() => _HoldReportScreenState();
}

class _HoldReportScreenState extends State<HoldReportScreen> {
  late final HoldReportViewModel _viewModel = HoldReportViewModel(
    record: widget.record,
    store: widget.store,
    weightKg: widget.weightKg,
    profiles: _profiles(),
    accountId: widget.accountId,
  );

  /// The app's account data, for the body weight; none in tests without it.
  UserRepository? _profiles() {
    try {
      return context.read<UserRepository>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A hold keeps no character: the one picked now speaks (A20 spec 5.6),
    // the mouse without one.
    final voice = CoachVoice.of(
      context.watch<CharacterViewModel?>()?.characterId ??
          CharacterRig.defaultId,
    );
    return ChangeNotifierProvider<HoldReportViewModel>.value(
      value: _viewModel,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Consumer<HoldReportViewModel>(
            builder: (context, vm, _) {
              final m = vm.metrics;
              final r = m.record;
              final recent = m.recentScore;
              return ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.s24),
                children: [
                  // A20 spec 5.1: the date only in the ink head.
                  ReportHeaderBand(date: holdReportDate(r.endedAt)),
                  ReportScorePanel(
                    tag: 'HOLD SCORE',
                    line:
                        'STAGE ${r.stage} · ${r.pose.label} · '
                        '별 ${r.stars}/${r.starSeconds.length}',
                    score: m.score,
                    change: recent == null ? null : m.score - recent,
                    label: '유지 점수',
                  ),
                  _gap,
                  ReportSection(child: _FormSection(metrics: m)),
                  _gap,
                  ReportSection(child: _ExerciseSection(metrics: m)),
                  _gap,
                  ReportSection(child: _HighlightSection(metrics: m)),
                  _gap,
                  ReportSection(child: _TrendSection(metrics: m)),
                  _gap,
                  ReportSection(
                    child: _CoachSection(metrics: m, voice: voice),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

const _gap = SizedBox(height: AppSpacing.s8);

/// What 변화 says for the first hold of a pose.
const noEarlier = '비교 기록 없음';

/// "26.11.26(목) 21:10", in the phone's time.
String holdReportDate(DateTime at) {
  final t = at.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  return '${two(t.year % 100)}.${two(t.month)}.${two(t.day)}'
      '(${days[t.weekday - 1]}) ${two(t.hour)}:${two(t.minute)}';
}

/// "24.6초".
String _seconds(Duration d) =>
    '${HoldMetrics.oneDecimal(HoldMetrics.seconds(d))}초';

/// A hold's change against the recent mean as its chip: one decimal as the
/// hold report writes its numbers ("+3.2초", "−0.4 kcal"), lime when it is
/// not below the mean.
ReportDeltaChip _change(double change, String unit) => ReportDeltaChip(
  '${change >= 0 ? '+' : '−'}${HoldMetrics.oneDecimal(change.abs())}$unit',
  up: change >= 0,
);

/// Where the stars were reached, from GO: a star asks for seconds held. With
/// the held spans, where the time held reached it; for an older record,
/// each pause before it moves it later.
List<Duration> holdStarTimes(HoldRecord r) {
  // From the held spans when the record has them, so the stars sit where
  // the bar shows the time reached (PR #106 Codex review).
  if (r.heldSpans case final spans?) {
    final sorted = [...spans]..sort((a, b) => a.start.compareTo(b.start));
    Duration reached(Duration need) {
      var held = Duration.zero;
      for (final span in sorted) {
        if (held + span.length >= need) return span.start + (need - held);
        held += span.length;
      }
      // The spans fall a frame short of the time held: the last moment.
      return sorted.isEmpty ? need : sorted.last.end;
    }

    return [
      for (final (i, s) in r.starSeconds.indexed)
        if (i < r.stars) reached(Duration(seconds: s)),
    ];
  }
  final pauses = [...r.pauses]..sort((a, b) => a.start.compareTo(b.start));
  return [
    for (final (i, s) in r.starSeconds.indexed)
      if (i < r.stars)
        () {
          var at = Duration(seconds: s);
          for (final p in pauses) {
            if (p.start < at) at += p.length;
          }
          return at;
        }(),
  ];
}

/// 자세 분석 (A20 spec 5.2): the time line, the three cards with their
/// grades, and the most frequent warning.
class _FormSection extends StatelessWidget {
  const _FormSection({required this.metrics});

  final HoldMetrics metrics;

  static const _chipHeight = 24.0;
  static const _chipRadius = 8.0;
  static const _chipSide = 10.0;

  static ReportGrade gradeOf(HoldStatus status) => switch (status) {
    HoldStatus.good => ReportGrade.high,
    HoldStatus.fair => ReportGrade.standard,
    HoldStatus.poor => ReportGrade.low,
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = metrics.record;
    final paused = r.pauses.fold(Duration.zero, (sum, p) => sum + p.length);
    final common = metrics.commonWarning;
    final quiet = text.coachSmall.copyWith(color: AppColors.textSecondary);
    ReportStatTile tile(String name, String value, String unit, HoldStatus s) =>
        ReportStatTile(
          name: name,
          value: value,
          unit: unit,
          valueStyle: text.archiveScore,
          grade: ReportGradePill(grade: gradeOf(s), label: s.label),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportSectionTitle(
          '자세 분석',
          detail: '경고 ${r.warnings.length} · 멈춤 ${_seconds(paused)}',
        ),
        const SizedBox(height: AppSpacing.s12),
        HoldTimeline(record: r),
        const SizedBox(height: AppSpacing.s12),
        ReportTileRow(
          children: [
            tile(
              '유지율',
              '${(metrics.keepRate * 100).round()}',
              '%',
              metrics.keepStatus,
            ),
            tile('경고', '${r.warnings.length}', '회', metrics.warningStatus),
            tile(
              '목표 달성',
              HoldMetrics.oneDecimal(HoldMetrics.seconds(r.held)),
              '/${metrics.goalSeconds}초',
              metrics.goalStatus,
            ),
          ],
        ),
        if (common != null) ...[
          const SizedBox(height: AppSpacing.s12),
          const Divider(height: 1, color: AppColors.facetLight),
          const SizedBox(height: AppSpacing.s12),
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('가장 많이 받은 경고', style: quiet),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _chipHeight),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(
                      alpha: ReportGradePill.lowTint,
                    ),
                    borderRadius: const BorderRadius.all(
                      Radius.circular(_chipRadius),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _chipSide),
                    child: Center(
                      widthFactor: 1,
                      child: Text(common.words, style: text.archiveLabel),
                    ),
                  ),
                ),
              ),
              Text(
                common.of == 1
                    ? '이번 기록'
                    : '최근 ${common.of}회 중 ${common.holds}회',
                style: quiet,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The hold from GO to its end on one bar (A20 spec 5.2): held time in
/// green, the pauses on amber at 18 % with an amber edge, a lime pill and
/// an ink line where each star was reached, an amber tick and the words
/// under each warning, 0초 and the end under the bar; a legend of three.
class HoldTimeline extends StatelessWidget {
  const HoldTimeline({super.key, required this.record});

  final HoldRecord record;

  static const height = 110.0;

  /// The time line as a screen reader says it.
  static String words(HoldRecord r) {
    final parts = <String>[];
    final stars = holdStarTimes(r);
    for (final (i, at) in stars.indexed) {
      parts.add('${_seconds(at)}에 ${r.starSeconds[i]}초 별');
    }
    for (final w in r.warnings) {
      parts.add('${_seconds(w.at)}에 "${w.words}" 경고');
    }
    for (final p in r.pauses) {
      parts.add('${_seconds(p.length)} 멈춤');
    }
    return '버틴 시간 흐름, ${_seconds(r.held)} 버팀, 전체 ${_seconds(r.elapsed)}'
        '${parts.isEmpty ? '' : ', ${parts.join(', ')}'}';
  }

  static const _box = Size(14, 10);
  static const _dot = 12.0;
  static const _edge = 1.5;
  static const _gap = 5.0;
  static const _between = 14.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final legend = text.statsAxis.copyWith(color: AppColors.textSecondary);
    Widget item(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: _gap),
        Text(label, style: legend),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          label: words(record),
          child: ExcludeSemantics(
            child: SizedBox(
              height: height,
              child: CustomPaint(
                painter: HoldTimelinePainter(
                  record: record,
                  starStyle: text.statsBarValue.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                  warningStyle: text.statsAxis.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  axisStyle: text.reportChartLabel.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s12),
        ExcludeSemantics(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: _between,
            runSpacing: AppSpacing.s4,
            children: [
              item(
                SizedBox.fromSize(
                  size: _box,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.statusGood,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.mark),
                      ),
                    ),
                  ),
                ),
                '버틴 시간',
              ),
              item(
                SizedBox.fromSize(
                  size: _box,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(
                        alpha: HoldTimelinePainter.pauseAlpha,
                      ),
                      border: Border.all(
                        color: AppColors.warning,
                        width: _edge,
                      ),
                    ),
                  ),
                ),
                '경고로 멈춤',
              ),
              item(
                SizedBox.square(
                  dimension: _dot,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.ink, width: _edge),
                    ),
                  ),
                ),
                '별 받은 때',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Paints [HoldTimeline]'s bar at the design's 110 high (`RpH`).
class HoldTimelinePainter extends CustomPainter {
  HoldTimelinePainter({
    required this.record,
    required this.starStyle,
    required this.warningStyle,
    required this.axisStyle,
  });

  final HoldRecord record;
  final TextStyle starStyle;
  final TextStyle warningStyle;
  final TextStyle axisStyle;

  /// The pauses' amber, as the '부족' pills (A20 spec 1).
  static const pauseAlpha = 0.18;

  static const _barTop = 38.0;
  static const _barHeight = 22.0;
  static const _pauseEdge = 1.5;

  /// The star's line from 28 to 64, its pill 52 x 20 from 4.
  static const _starLineTop = 28.0;
  static const _starLineBottom = 64.0;
  static const _pill = Size(52, 20);
  static const _pillTop = 4.0;

  /// The warning's tick from the bar's foot to 74, its words under it.
  static const _warningTickBottom = 74.0;
  static const _warningWordsTop = 78.0;

  /// The axis' words, from 96.
  static const _axisTop = 96.0;

  /// Where [at] falls on a bar of [width].
  double xOf(Duration at, double width) {
    final total = record.elapsed.inMilliseconds;
    if (total <= 0) return 0;
    return (at.inMilliseconds / total).clamp(0.0, 1.0) * width;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final bar = Rect.fromLTWH(0, _barTop, w, _barHeight);
    final rounded = RRect.fromRectAndRadius(
      bar,
      const Radius.circular(AppRadius.bar),
    );
    canvas
      ..drawRRect(rounded, Paint()..color = AppColors.cardHigh)
      ..save()
      ..clipRRect(rounded);
    // Held time: the spans the hold kept, each with round ends (RpH); a
    // record kept before them shows everything but the pauses (PR #106
    // Codex review).
    final held = Paint()..color = AppColors.statusGood;
    final spans = record.heldSpans;
    if (spans == null) {
      canvas.drawRRect(rounded, held);
    } else {
      for (final s in spans) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(xOf(s.start, w), _barTop, xOf(s.end, w), bar.bottom),
            const Radius.circular(AppRadius.bar),
          ),
          held,
        );
      }
    }
    for (final p in record.pauses) {
      final left = xOf(p.start, w), right = xOf(p.end, w);
      final box = Rect.fromLTRB(
        left,
        _barTop,
        math.max(left + 1, right),
        bar.bottom,
      );
      canvas
        ..drawRect(box, Paint()..color = AppColors.cardHigh)
        ..drawRect(
          box,
          Paint()..color = AppColors.warning.withValues(alpha: pauseAlpha),
        )
        ..drawRect(
          box.deflate(_pauseEdge / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = _pauseEdge
            ..color = AppColors.warning,
        );
    }
    canvas
      ..restore()
      ..drawRRect(
        rounded,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.border,
      );

    final ink = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 1.5;
    for (final (i, at) in holdStarTimes(record).indexed) {
      final x = xOf(at, w);
      canvas.drawLine(Offset(x, _starLineTop), Offset(x, _starLineBottom), ink);
      final double centre = x.clamp(
        _pill.width / 2,
        math.max(_pill.width / 2, w - _pill.width / 2),
      );
      final pill = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centre, _pillTop + _pill.height / 2),
          width: _pill.width,
          height: _pill.height,
        ),
        Radius.circular(_pill.height / 2),
      );
      canvas
        ..drawRRect(pill, Paint()..color = AppColors.accent)
        ..drawRRect(
          pill,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = AppColors.ink,
        );
      _text(
        canvas,
        '★ ${record.starSeconds[i]}초',
        starStyle,
        Offset(centre, pill.center.dy),
        w,
        middle: true,
      );
    }
    final tick = Paint()
      ..color = AppColors.warning
      ..strokeWidth = 2;
    for (final warning in record.warnings) {
      final x = xOf(warning.at, w);
      canvas.drawLine(
        Offset(x, bar.bottom),
        Offset(x, _warningTickBottom),
        tick,
      );
      _text(
        canvas,
        warning.words,
        warningStyle,
        Offset(x, _warningWordsTop),
        w,
      );
    }
    _text(canvas, '0초', axisStyle, const Offset(0, _axisTop), w, align: -1);
    _text(
      canvas,
      _seconds(record.elapsed),
      axisStyle,
      Offset(w, _axisTop),
      w,
      align: 1,
    );
  }

  /// [text] at [at]: centred on it, or from its left (-1) or right (1)
  /// end, its top at [at] (or its middle with [middle]), kept inside
  /// [width].
  void _text(
    Canvas canvas,
    String text,
    TextStyle style,
    Offset at,
    double width, {
    int align = 0,
    bool middle = false,
  }) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final left = switch (align) {
      < 0 => at.dx,
      > 0 => at.dx - p.width,
      _ => at.dx - p.width / 2,
    };
    p.paint(
      canvas,
      Offset(
        left.clamp(0.0, math.max(0.0, width - p.width)),
        middle ? at.dy - p.height / 2 : at.dy,
      ),
    );
    p.dispose();
  }

  @override
  bool shouldRepaint(HoldTimelinePainter old) =>
      old.record != record ||
      old.starStyle != starStyle ||
      old.warningStyle != warningStyle ||
      old.axisStyle != axisStyle;
}

/// 운동 분석 (A20 spec 5.3): the time held and the calories as two number
/// cards with their changes against the recent mean; under them, once,
/// the body weight the calories use (A18 spec 12.4). No endurance index:
/// the reports judge by counts and time (user, 2026-11-26).
class _ExerciseSection extends StatelessWidget {
  const _ExerciseSection({required this.metrics});

  final HoldMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final held = HoldMetrics.seconds(metrics.record.held);
    final recentHeld = metrics.recentHeld;
    final recentKcal = metrics.recentKcal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportSectionTitle(
          '운동 분석',
          detail: recentHeld == null ? null : '최근 평균과 비교',
          smallDetail: true,
        ),
        const SizedBox(height: AppSpacing.s12),
        ReportTileRow(
          children: [
            ReportStatTile(
              icon: ReportIcons.clock,
              name: '버틴 시간',
              value: HoldMetrics.oneDecimal(held),
              unit: '초',
              change: recentHeld == null
                  ? null
                  : _change(held - recentHeld, '초'),
            ),
            ReportStatTile(
              icon: ReportIcons.fire,
              name: '예상 소모 칼로리',
              value: HoldMetrics.oneDecimal(metrics.kcal),
              unit: 'kcal',
              change: recentKcal == null
                  ? null
                  : _change(metrics.kcal - recentKcal, ' kcal'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        BodyWeightNote(
          weightKg: metrics.weightKg,
          assumed: metrics.weightAssumed,
        ),
      ],
    );
  }
}

/// 이번 기록 성과 (A20 spec 5.4): badge cards, three to a row: the reached
/// lines with their icons, and the next star in grey.
class _HighlightSection extends StatelessWidget {
  const _HighlightSection({required this.metrics});

  final HoldMetrics metrics;

  static const perRow = 3;

  static IconData iconOf(HoldHighlightKind kind) => switch (kind) {
    HoldHighlightKind.clean => ReportIcons.shield,
    HoldHighlightKind.aboveMean => ReportIcons.rising,
    HoldHighlightKind.best => ReportIcons.trophy,
    HoldHighlightKind.nextStar => ReportIcons.star,
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final next = metrics.nextGoal;
    final cards = [
      for (final (line, kind) in metrics.highlightLines)
        ReportBadgeCard(icon: iconOf(kind), text: line, achieved: true),
      if (next != null)
        ReportBadgeCard(
          icon: iconOf(HoldHighlightKind.nextStar),
          text: next,
          achieved: false,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ReportSectionTitle('이번 기록 성과'),
        const SizedBox(height: AppSpacing.s12),
        if (cards.isEmpty)
          Text('다음 기록부터 비교해 드릴게요.', style: text.feedbackMeta)
        else
          for (var row = 0; row * perRow < cards.length; row++) ...[
            if (row > 0) const SizedBox(height: AppSpacing.s8),
            ReportTileRow(
              children: [
                for (var i = row * perRow; i < (row + 1) * perRow; i++)
                  i < cards.length ? cards[i] : const SizedBox.shrink(),
              ],
            ),
          ],
      ],
    );
  }
}

/// 변화 (A20 spec 5.5): the time held over the last holds of the pose on
/// the report chart, this one last ("이번"); one decimal, ticks by tens,
/// their mean dashed.
class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.metrics});

  final HoldMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final trend = metrics.trend;
    final values = [for (final r in trend) HoldMetrics.seconds(r.held)];
    final pose = metrics.record.pose.label;
    if (metrics.earlier.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportSectionTitle('변화', detail: '$pose 버틴 시간', smallDetail: true),
          const SizedBox(height: AppSpacing.s12),
          Text(noEarlier, style: text.feedbackMeta),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReportSectionTitle(
          '변화',
          detail: '최근 ${trend.length}회 · $pose 버틴 시간',
          smallDetail: true,
        ),
        const SizedBox(height: ReportAxisRow.gap),
        ReportTrendChart(
          values: values,
          labels: [
            for (final (i, r) in trend.indexed)
              i == trend.length - 1 ? '이번' : archiveDay(r.endedAt),
          ],
          unit: '초',
          decimals: 1,
          semanticsLabel:
              '최근 ${trend.length}회 $pose 버틴 시간: '
              '${[for (final v in values) '${HoldMetrics.oneDecimal(v)}초'].join(', ')}',
        ),
      ],
    );
  }
}

/// 코치 한마디 (A20 spec 5.6): the bubble of the character picked now, no
/// button (a hold has no form analysis screen).
class _CoachSection extends StatelessWidget {
  const _CoachSection({required this.metrics, required this.voice});

  final HoldMetrics metrics;
  final CoachVoice voice;

  /// The title to the bubble, as the detailed report's (RpH, Rp8A).
  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ReportSectionTitle('코치 한마디'),
      const SizedBox(height: _gap),
      ReportCoachBubble(
        characterId: voice.characterId,
        name: voice.name,
        pieces: metrics.coachLine(voice),
      ),
    ],
  );
}
