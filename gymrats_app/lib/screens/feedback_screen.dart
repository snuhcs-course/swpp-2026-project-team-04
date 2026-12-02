// AI-assisted: Cursor, Grok 4.7, 2026-10-16, 송현우
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/exercise_type.dart';
import '../models/exercise_type_korean.dart';
import '../models/form_report.dart';
import '../models/reject_reason_korean.dart';
import '../models/rep_event.dart';
import '../services/feedback/coach_script.dart';
import '../services/feedback/form_analyzer.dart';
import '../services/feedback/form_report_store.dart';
import '../services/feedback/rep_bottom_angles.dart';
import '../services/feedback/report_metrics.dart';
import '../services/user/user_repository.dart';
import '../theme/app_theme.dart';
import '../viewmodels/feedback_viewmodel.dart';
import '../widgets/body_weight_note.dart';
import '../widgets/coach_parts.dart';
import '../widgets/report_charts.dart';
import '../widgets/report_figures.dart';
import '../widgets/report_parts.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/form_fault_clip.dart';

/// The post-game report of one battle (P14, design D-3): the form score, the
/// form analysis by part (four, three for a squat, since 12/2) against the
/// recent battles, the counted reps and the estimated calories and lifted
/// weight, the highlights, the trend and the coach's line. 자세 분석 자세히
/// 보기 opens the evidence ([FeedbackDetailScreen]).
///
/// It draws what [FeedbackViewModel] made of [report] and only words it.
/// Opened with only a report (the result screen's route), it makes that view
/// model itself, which reads the recent battles kept on the phone and the
/// body weight in the user's profile, when the app provides them. Back
/// returns to where it was opened.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({
    super.key,
    required this.report,
    this.form,
    this.metrics,
    this.history,
    this.analyzer = const FormAnalyzer(),
  });

  final FormReport report;

  /// What the view model that loaded [report] made of it; with [metrics],
  /// both null to make that view model here from [report] with [analyzer].
  final FormFeedback? form;

  /// The report's numbers and the comparison, from the same view model.
  final ReportMetrics? metrics;
  final ReportHistory? history;

  /// The rules the screen's own view model uses when [form] is null.
  final FormAnalyzer analyzer;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  FeedbackViewModel? _own;

  FeedbackViewModel get _model {
    final own = _own;
    if (own != null) return own;
    T? provided<T>() {
      try {
        return context.read<T>();
      } on ProviderNotFoundException {
        return null;
      }
    }

    final made = FeedbackViewModel.fromReport(
      widget.report,
      analyzer: widget.analyzer,
      phoneReports: provided<FormReportStore>(),
      profiles: provided<UserRepository>(),
    )..addListener(_changed);
    made.load();
    return _own = made;
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(FeedbackScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report != widget.report ||
        oldWidget.analyzer != widget.analyzer) {
      _own?.dispose();
      _own = null;
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final given = widget.form, givenMetrics = widget.metrics;
    final FormFeedback form;
    final ReportMetrics metrics;
    final ReportHistory history;
    if (given != null && givenMetrics != null) {
      form = given;
      metrics = givenMetrics;
      history = widget.history ?? ReportHistory.none;
    } else {
      final state = _model.state;
      form = state.form!;
      metrics = state.metrics!;
      history = state.history;
    }
    final report = widget.report;
    final voice = FeedbackViewModel.voiceOf(report);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.s24),
          children: [
            // A20 spec 3.1: the date only in the ink head.
            ReportHeaderBand(date: reportDate(report.endedAt)),
            ReportScorePanel(
              tag: 'FORM SCORE',
              line:
                  '${report.exercise.koreanName} · '
                  'vs ${report.opponentName} · ${report.roundLength.inSeconds}초',
              score: metrics.score,
              change: history.scoreChange(metrics),
              label: '자세 점수',
            ),
            _gap,
            _FormSection(report: report, metrics: metrics, history: history),
            _gap,
            _PaceSection(metrics: metrics),
            _gap,
            _ExerciseSection(metrics: metrics, history: history),
            ..._highlights(metrics, history),
            _gap,
            _TrendSection(history: history),
            _gap,
            _CoachSection(
              voice: voice,
              line: form.coachLine(metrics, voice),
              onDetail: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => FeedbackDetailScreen(
                    report: report,
                    form: form,
                    metrics: metrics,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _highlights(ReportMetrics metrics, ReportHistory history) {
    final lines = history.highlights(metrics);
    if (lines.isEmpty) return const [];
    return [_gap, _HighlightSection(lines: lines)];
  }
}

const _gap = SizedBox(height: AppSpacing.s8);

/// Back, and the screen's name.
class _Header extends StatelessWidget {
  const _Header({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final trailing = this.trailing;
    return ColoredBox(
      color: AppColors.card,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
        child: Row(
          children: [
            IconButton(
              tooltip: '뒤로',
              onPressed: () => Navigator.maybePop(context),
              color: AppColors.textPrimary,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(child: Text(title, style: text.reportCardTitle)),
            if (trailing != null)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.s12),
                  child: Text(
                    trailing,
                    textAlign: TextAlign.end,
                    style: text.feedbackMeta,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "26.11.23(월) 14:30".
String reportDate(DateTime time) {
  final t = time.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  return '${two(t.year % 100)}.${two(t.month)}.${two(t.day)}'
      '(${days[t.weekday - 1]}) ${two(t.hour)}:${two(t.minute)}';
}

/// 자세 분석 (A20 spec 3.2, `Rp2B`): a bar per part of the form score in
/// the parts' order, its grade and, with earlier battles, a mark at their
/// mean and the change from it. No tabs: this battle and the mean show
/// together.
class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.report,
    required this.metrics,
    required this.history,
  });

  final FormReport report;
  final ReportMetrics metrics;
  final ReportHistory history;

  static ReportGrade gradeOf(ReportStatus? status) => switch (status) {
    ReportStatus.high => ReportGrade.high,
    ReportStatus.standard => ReportGrade.standard,
    ReportStatus.low => ReportGrade.low,
    null => ReportGrade.unmeasured,
  };

  @override
  Widget build(BuildContext context) {
    final compare = history.hasHistory;
    return ReportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportSectionTitle(
            '자세 분석',
            detail: '인정 ${report.validReps} · 무효 ${report.invalidReps}',
          ),
          if (compare) ...[
            const SizedBox(height: ReportAxisRow.gap),
            const ReportAxisLegend(meanLabel: '최근 5경기 평균'),
          ],
          const SizedBox(height: ReportAxisRow.gap),
          // An axis the exercise does not have at all (a squat's 좌우
          // 균형) gets no row; one it has but did not measure this round
          // is hatched '측정 안 됨' (12/2, the user's decision).
          for (final axis in ReportAxis.values)
            if (axis.appliesTo(report.exercise))
              ReportAxisRow(
                name: axis.label,
                value: metrics.axes[axis],
                grade: gradeOf(metrics.statusOf(axis)),
                gradeLabel: metrics.statusOf(axis)?.label ?? '측정 안 됨',
                mean: compare && metrics.axes.containsKey(axis)
                    ? history.meanAxes[axis]
                    : null,
                change: compare ? history.axisChange(metrics, axis) : null,
              ),
        ],
      ),
    );
  }
}

/// 이번 경기 유형 (A20 spec 3.3, `Rp3C`): an ink box with the pace's line,
/// its name, and the first and last thirds' counts.
class _PaceSection extends StatelessWidget {
  const _PaceSection({required this.metrics});

  final ReportMetrics metrics;

  static const _box = 44.0;
  static const _boxRadius = 12.0;
  static const _icon = 24.0;
  static const _arrow = 16.0;
  static const _numberGap = 6.0;
  static const _nameGap = 2.0;
  static const _countsShare = 0.5;

  static IconData iconOf(ReportPace pace) => switch (pace) {
    ReportPace.late => ReportIcons.rising,
    ReportPace.early => ReportIcons.falling,
    ReportPace.steady => ReportIcons.flat,
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bounds = metrics.splitBounds;
    final split = metrics.splitValid;
    final quiet = AppColors.textSecondary;
    Widget count(int value, String name, {required bool last}) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ReportNumber(
          value: '$value',
          unit: '회',
          unitGap: 1,
          style: text.statsCount.copyWith(color: last ? AppColors.ink : quiet),
          unitStyle: text.coachSmall.copyWith(
            color: last ? AppColors.ink : quiet,
          ),
        ),
        Text(name, style: text.feedbackAxis.copyWith(color: quiet)),
      ],
    );
    final first = '처음 ${bounds[1] - bounds[0]}초';
    final lastName = '마지막 ${bounds[3] - bounds[2]}초';
    final width = MediaQuery.sizeOf(context).width - 2 * AppSpacing.s20;
    return ReportSection(
      child: Semantics(
        container: true,
        label:
            '이번 경기 유형 ${metrics.pace.label}, '
            '$first ${split.first}회, $lastName ${split.last}회',
        child: ExcludeSemantics(
          child: Row(
            children: [
              SizedBox.square(
                dimension: _box,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.all(Radius.circular(_boxRadius)),
                  ),
                  child: Icon(
                    iconOf(metrics.pace),
                    size: _icon,
                    color: AppColors.accent,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '이번 경기 유형',
                      style: text.coachSmall.copyWith(color: quiet),
                    ),
                    const SizedBox(height: _nameGap),
                    Text(metrics.pace.label, style: text.reportPaceName),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              // The counts keep their size up to half the row, then shrink.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * _countsShare),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      count(split.first, first, last: false),
                      const SizedBox(width: _numberGap),
                      Icon(ReportIcons.arrow, size: _arrow, color: quiet),
                      const SizedBox(width: _numberGap),
                      count(split.last, lastName, last: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 운동 분석 (A20 spec 3.4, `Rp4A`): the counted reps, the estimated
/// calories and lifted weight as three number cards, each with its change
/// from the recent mean; under them, once, the body weight the estimates
/// use (A18 spec 12.4).
class _ExerciseSection extends StatelessWidget {
  const _ExerciseSection({required this.metrics, required this.history});

  final ReportMetrics metrics;
  final ReportHistory history;

  @override
  Widget build(BuildContext context) {
    ReportStatTile tile(ReportRow row) {
      final change = row.change;
      final (
        icon,
        name,
        value,
        unit,
        changeUnit,
        decimals,
      ) = switch (row.kind) {
        ReportRowKind.validReps => (
          ReportIcons.reps,
          '인정 횟수',
          '${row.value.round()}',
          '회',
          '회',
          0,
        ),
        ReportRowKind.kcal => (
          ReportIcons.fire,
          '예상 소모 칼로리',
          row.value.toStringAsFixed(1),
          'kcal',
          ' kcal',
          1,
        ),
        ReportRowKind.liftedKg => (
          ReportIcons.dumbbell,
          '들어 올린 무게',
          '${row.value.round()}',
          'kg',
          ' kg',
          0,
        ),
      };
      return ReportStatTile(
        icon: icon,
        name: name,
        value: value,
        unit: unit,
        change: change == null
            ? null
            : ReportDeltaChip.of(change, decimals: decimals, unit: changeUnit),
      );
    }

    return ReportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportSectionTitle(
            '운동 분석',
            detail: history.hasHistory ? '최근 평균과 비교' : null,
            smallDetail: true,
          ),
          const SizedBox(height: AppSpacing.s12),
          ReportTileRow(
            children: [for (final row in history.rowsOf(metrics)) tile(row)],
          ),
          const SizedBox(height: AppSpacing.s12),
          BodyWeightNote(
            weightKg: metrics.weightKg,
            assumed: metrics.weightAssumed,
          ),
        ],
      ),
    );
  }
}

/// 이번 경기 성과 (A20 spec 3.5, `Rp5B`): a badge card per line, side by
/// side at the same width; the one not reached yet in grey.
class _HighlightSection extends StatelessWidget {
  const _HighlightSection({required this.lines});

  final List<ReportHighlight> lines;

  static IconData iconOf(ReportHighlightKind kind) => switch (kind) {
    ReportHighlightKind.cleanStart => ReportIcons.target,
    ReportHighlightKind.aboveMean => ReportIcons.rising,
    ReportHighlightKind.best => ReportIcons.trophy,
  };

  @override
  Widget build(BuildContext context) => ReportSection(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ReportSectionTitle('이번 경기 성과'),
        const SizedBox(height: AppSpacing.s12),
        ReportTileRow(
          children: [
            for (final line in lines)
              ReportBadgeCard(
                icon: iconOf(line.kind),
                text: line.text,
                achieved: line.achieved,
              ),
          ],
        ),
      ],
    ),
  );
}

/// 변화 (A20 spec 3.6, `Rp7A`): the counted reps of the latest battles on
/// gridlines from 0, this one last and lime, their mean dashed; under it
/// the form scores and round lengths by date.
class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.history});

  final ReportHistory history;

  /// "11.29".
  static String day(DateTime t) {
    final l = t.toLocal();
    return '${l.month}.${l.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final trend = history.trend;
    // Without an earlier battle there is nothing to compare: the section
    // stays and says so (user, 2026-11-26).
    if (trend.length < 2) {
      return ReportSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ReportSectionTitle('변화', detail: '인정 횟수', smallDetail: true),
            const SizedBox(height: AppSpacing.s12),
            Text('비교 기록 없음', style: text.feedbackMeta),
          ],
        ),
      );
    }
    final dates = [
      for (final (i, p) in trend.indexed)
        i == trend.length - 1 ? '이번' : day(p.endedAt),
    ];
    return ReportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportSectionTitle(
            '변화',
            detail: '최근 ${trend.length}경기 · 인정 횟수',
            smallDetail: true,
          ),
          const SizedBox(height: ReportAxisRow.gap),
          ReportTrendChart(
            values: [for (final p in trend) p.validReps],
            labels: dates,
            unit: '회',
            semanticsLabel:
                '최근 ${trend.length}경기 인정 횟수: '
                '${trend.map((p) => p.validReps).join(', ')}',
          ),
          const SizedBox(height: ReportAxisRow.gap),
          ReportTrendTable(
            dates: dates,
            rows: [
              (
                '자세 점수',
                [for (final p in trend) p.score == null ? '—' : '${p.score}점'],
              ),
              (
                '경기 시간',
                [
                  for (final p in trend)
                    '${(p.roundLength.inMilliseconds / 1000).round()}초',
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 코치 한마디 (A20 spec 3.7, `Rp8A`): the played character's bubble, then
/// the ink button into the evidence (자세 분석 자세히 보기).
class _CoachSection extends StatelessWidget {
  const _CoachSection({
    required this.voice,
    required this.line,
    required this.onDetail,
  });

  final CoachVoice voice;
  final List<CoachPiece> line;
  final VoidCallback onDetail;

  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) => ReportSection(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ReportSectionTitle('코치 한마디'),
        const SizedBox(height: _gap),
        ReportCoachBubble(
          characterId: voice.characterId,
          name: voice.name,
          pieces: line,
        ),
        const SizedBox(height: _gap),
        ReportWideButton(
          label: '자세 분석 자세히 보기',
          onPressed: onDetail,
          tone: ReportButtonTone.ink,
        ),
      ],
    ),
  );
}

/// What the depth is called and measured in for an exercise (A20 spec
/// 4.3).
class _DepthWords {
  const _DepthWords(this.title, this.unit);

  factory _DepthWords.of(ExerciseType exercise) => switch (exercise) {
    ExerciseType.pushUp => const _DepthWords('깊이', '어깨 너비 = 1'),
    ExerciseType.squat => const _DepthWords('앉은 깊이', '허벅지 길이 = 1'),
  };

  final String title;
  final String unit;
}

const _unseen = '이 구간은 카메라에 잡히지 않았어요.';

/// The analyzer's verdict on the depth, as a sentence; none with too few
/// counted reps to tell.
String? _trendSentence(DepthTrend trend) => switch (trend) {
  DepthTrend.kept => '깊이는 끝까지 유지됐어요.',
  DepthTrend.dropped => '후반으로 갈수록 깊이가 줄었어요.',
  DepthTrend.tooFew => null,
};

/// "1.26배".
String _times(double depth) => '${depth.toStringAsFixed(2)}배';

/// 자세 분석 자세히 보기 (P14, design D-3 detail; drawn as A20 spec 4): the
/// evidence behind the report. What to fix with its example, what went
/// well, why reps did not count, the reps per part of the round, the depth
/// of each rep, and the joint's angle at the bottom of the counted reps.
class FeedbackDetailScreen extends StatelessWidget {
  const FeedbackDetailScreen({
    super.key,
    required this.report,
    required this.form,
    required this.metrics,
  });

  final FormReport report;
  final FormFeedback form;
  final ReportMetrics metrics;

  /// Between the good-point cards.
  static const _cardGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final issues = form.issues, good = form.goods;
    final reasons = metrics.rejectCounts;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.s24),
          children: [
            _Header(title: '자세 분석', trailing: reportDate(report.endedAt)),
            if (issues.isNotEmpty) ...[
              _gap,
              ReportSection(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ReportSectionTitle('고칠 점'),
                    for (final (i, f) in issues.indexed) ...[
                      if (i > 0) const Divider(color: AppColors.cardHigh),
                      const SizedBox(height: AppSpacing.s12),
                      _IssueRow(finding: f),
                    ],
                  ],
                ),
              ),
            ],
            if (good.isNotEmpty) ...[
              _gap,
              ReportSection(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ReportSectionTitle('잘한 점'),
                    for (final f in good) ...[
                      const SizedBox(height: _cardGap),
                      _GoodCard(finding: f),
                    ],
                  ],
                ),
              ),
            ],
            if (reasons.isNotEmpty) ...[
              _gap,
              _ReasonSection(
                reasons: reasons,
                judged: report.reps.length,
                invalid: report.invalidReps,
              ),
            ],
            _gap,
            _SplitSection(metrics: metrics),
            _gap,
            _depthSection(context),
            _gap,
            report.exercise == ExerciseType.squat
                ? _HipSection(range: form.hipRange)
                : _ElbowSection(
                    range: form.elbowRange,
                    balance: form.elbowVerdict,
                  ),
          ],
        ),
      ),
    );
  }

  /// 앉은 깊이 / 깊이 (A20 spec 4.3): a bar per rep, its mean and the
  /// deepest counted rep, then the analyzer's verdict.
  Widget _depthSection(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = _DepthWords.of(report.exercise);
    final verdict = _trendSentence(form.depthTrend);
    final reps = form.repDepths;
    final quiet = text.coachSmall.copyWith(color: AppColors.textSecondary);
    final deepest = form.deepest;
    final Widget body;
    if (reps.any((r) => r.depth != null)) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ReportSwatchLegend(
            items: [(AppColors.statusGood, '인정한 회'), (AppColors.warning, '무효')],
          ),
          const SizedBox(height: ReportAxisRow.gap),
          ReportDepthChart(
            depths: [for (final r in reps) r.depth],
            counted: [for (final r in reps) r.counted],
            mean: form.meanDepth,
            semanticsLabel: [
              '회마다 가장 깊이 ${report.exercise == ExerciseType.squat ? '앉은' : '내려간'} 값',
              if (form.meanDepth case final mean?) '평균 ${_times(mean)}',
            ].join(', '),
          ),
          const SizedBox(height: ReportAxisRow.gap),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: AppSpacing.s4,
            spacing: AppSpacing.s8,
            children: [
              Text('가로: 몇 번째 회', style: quiet),
              if (deepest != null)
                Text.rich(
                  TextSpan(
                    text: '가장 깊게 ',
                    children: [
                      TextSpan(
                        text: _times(deepest.depth),
                        style: text.logChange,
                      ),
                      TextSpan(text: ' (${deepest.rep}회째)'),
                    ],
                  ),
                  style: quiet,
                ),
            ],
          ),
          if (verdict != null) ...[
            const SizedBox(height: AppSpacing.s8),
            Text(verdict, style: quiet),
          ],
        ],
      );
    } else {
      body = const FeedbackNote(_unseen);
    }
    return ReportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportSectionTitle(
            words.title,
            detail: words.unit,
            smallDetail: true,
          ),
          const SizedBox(height: ReportAxisRow.gap),
          body,
        ],
      ),
    );
  }
}

/// One thing done well as a card (A20 spec 4.1, `Rp9A`): a lime check
/// disc, its title and the line behind it.
class _GoodCard extends StatelessWidget {
  const _GoodCard({required this.finding});

  final FormFinding finding;

  static const _disc = 34.0;
  static const _check = 18.0;
  static const _edge = 1.5;
  static const _side = 14.0;
  static const _lineGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '${finding.title}, ${finding.detail}',
      child: ExcludeSemantics(
        child: ReportTile(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.s12,
            horizontal: _side,
          ),
          child: Row(
            children: [
              Container(
                width: _disc,
                height: _disc,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ink, width: _edge),
                ),
                child: const Icon(
                  ReportIcons.check,
                  size: _check,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(finding.title, style: text.reportCardTitle),
                    const SizedBox(height: _lineGap),
                    // Whole words per line, as the boards (keep-all).
                    Text(
                      CoachMarkedText.keepWords(finding.detail),
                      style: text.coachSmall.copyWith(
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

/// One thing to fix: the title, the measured detail and, when there is one,
/// the prepared side-view example of the fault. The front-view figure of the
/// moment is not drawn: beside the example it only repeated it (phone check,
/// 2026-11-26).
class _IssueRow extends StatelessWidget {
  const _IssueRow({required this.finding});

  final FormFinding finding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(finding.title, style: text.reportCardTitle),
        const SizedBox(height: AppSpacing.s4),
        Text(finding.detail, style: text.feedbackBody),
        if (finding.demo case final demo?) ...[
          const SizedBox(height: AppSpacing.s12),
          FormFaultClip(demo: demo),
        ],
      ],
    );
  }
}

/// 무효 사유: how many reps each reason turned down, as warning bars.
class _ReasonSection extends StatelessWidget {
  const _ReasonSection({
    required this.reasons,
    required this.judged,
    required this.invalid,
  });

  /// Most often first, as [ReportMetrics.rejectCounts].
  final List<(RejectReason, int)> reasons;
  final int judged;
  final int invalid;

  static const _barHeight = 10.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final most = reasons.first.$2;
    return ReportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReportSectionTitle('무효 사유', detail: '$judged회 중 $invalid회'),
          for (final (reason, count) in reasons) ...[
            const SizedBox(height: AppSpacing.s12),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(reason.koreanMessage, style: text.statsIssueName),
                ),
                Expanded(
                  flex: 2,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(
                      Radius.circular(AppRadius.small),
                    ),
                    child: SizedBox(
                      height: _barHeight,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: AppColors.cardHigh),
                          ),
                          FractionallySizedBox(
                            widthFactor: count / most,
                            heightFactor: 1,
                            child: const ColoredBox(color: AppColors.warning),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text('$count회', style: text.coachChipNumber),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 10초 구간 (A20 spec 4.2, `Rp10B`): a row per part of the round, counted
/// reps in green with the turned-down ones in amber after them; the
/// legend at the right of the title and the turned-down count under them.
class _SplitSection extends StatelessWidget {
  const _SplitSection({required this.metrics});

  final ReportMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bounds = metrics.splitBounds;
    final valid = metrics.splitValid, invalid = metrics.splitInvalid;
    final names = [
      for (var i = 0; i < valid.length; i++) '${bounds[i]}–${bounds[i + 1]}초',
    ];
    return ReportSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: ReportSectionTitle(
                  // Equal parts (a full round) are named by their length; a
                  // KO round's uneven parts are not.
                  bounds[2] == 2 * bounds[1] && bounds[3] == 3 * bounds[1]
                      ? '${bounds[1]}초 구간'
                      : '구간별 횟수',
                ),
              ),
              const ReportSwatchLegend(
                items: [
                  (AppColors.statusGood, '인정'),
                  (AppColors.warning, '무효'),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Semantics(
            container: true,
            label: [
              for (var i = 0; i < valid.length; i++)
                '${names[i]} 인정 ${valid[i]}회 무효 ${invalid[i]}회',
            ].join(', '),
            child: ExcludeSemantics(
              child: ReportSplitRows(
                names: names,
                valid: valid,
                invalid: invalid,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            '무효 ${metrics.invalidReps}회',
            style: text.coachSmall.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// 엉덩이 각도 (A20 spec 4.4, `Rp12E`): one sentence on whether the reps
/// folded alike, the figure at the mean, the three numbers, the dotted
/// lines' legend and what the angle is.
class _HipSection extends StatelessWidget {
  const _HipSection({required this.range});

  final RepAngleRange? range;

  @override
  Widget build(BuildContext context) {
    final range = this.range;
    if (range == null) {
      return const ReportSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportSectionTitle('엉덩이 각도'),
            SizedBox(height: AppSpacing.s12),
            FeedbackNote(_unseen),
          ],
        ),
      );
    }
    final verdict = range.even
        ? '${range.count}회 모두 비슷한 각도로 앉았어요'
        : '회마다 앉은 각도가 달랐어요';
    return _AngleSection(
      title: '엉덩이 각도',
      verdict: verdict,
      range: range,
      figure: ReportHipFigure(
        mean: range.mean,
        deepest: range.deepest,
        shallowest: range.shallowest,
      ),
      legend: '점선: 가장 깊게 · 가장 얕게 앉은 회',
      note: '상체와 허벅지 사이 각도예요. 서 있으면 180°에 가깝고, 앉을수록 작아져요.',
    );
  }
}

/// 팔꿈치 각도 (A20 spec 4.5, `RpPA`): as [_HipSection], with each arm's
/// mean and the left-right verdict on a grey line.
class _ElbowSection extends StatelessWidget {
  const _ElbowSection({required this.range, required this.balance});

  final ElbowAngleRange? range;
  final ArmBalance balance;

  /// The analyzer's left-right verdict; none when it cannot tell.
  static String? balanceWords(ArmBalance balance) => switch (balance) {
    ArmBalance.even => '좌우 각도가 비슷해요',
    ArmBalance.leftDeeper => '왼팔이 더 굽혀졌어요',
    ArmBalance.rightDeeper => '오른팔이 더 굽혀졌어요',
    ArmBalance.unknown => null,
  };

  @override
  Widget build(BuildContext context) {
    final range = this.range;
    if (range == null) {
      return const ReportSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReportSectionTitle('팔꿈치 각도'),
            SizedBox(height: AppSpacing.s12),
            FeedbackNote(_unseen),
          ],
        ),
      );
    }
    final verdict = range.even
        ? '${range.count}회 모두 비슷하게 굽혔어요'
        : '회마다 굽힌 각도가 달랐어요';
    final arms = balanceWords(balance);
    String degrees(double? value) => value == null ? '—' : '${value.round()}°';
    String heard(double? value) => value == null ? '없음' : '${value.round()}도';
    return _AngleSection(
      title: '팔꿈치 각도',
      verdict: verdict,
      range: range,
      figure: ReportElbowFigure(
        mean: range.mean,
        deepest: range.deepest,
        shallowest: range.shallowest,
      ),
      legend: '점선: 가장 깊게 · 가장 얕게 굽힌 회',
      note: '위팔과 아래팔 사이 각도예요. 팔을 쭉 펴면 180°에 가깝고, 깊이 내려갈수록 작아져요.',
      armsLine: _ArmsLine(
        left: degrees(range.leftMean),
        right: degrees(range.rightMean),
        verdict: arms,
      ),
      heardAfter: [
        '왼팔 평균 ${heard(range.leftMean)}',
        '오른팔 평균 ${heard(range.rightMean)}',
        ?arms,
      ],
    );
  }
}

/// The shared body of the two angle sections.
class _AngleSection extends StatelessWidget {
  const _AngleSection({
    required this.title,
    required this.verdict,
    required this.range,
    required this.figure,
    required this.legend,
    required this.note,
    this.armsLine,
    this.heardAfter = const [],
  });

  final String title;
  final String verdict;
  final RepAngleRange range;
  final Widget figure;
  final String legend;
  final String note;
  final Widget? armsLine;
  final List<String> heardAfter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final armsLine = this.armsLine;
    final deepest = range.deepest.round();
    final mean = range.mean.round();
    final shallowest = range.shallowest.round();
    return ReportSection(
      child: Semantics(
        container: true,
        label: [
          title,
          verdict,
          '가장 깊게 $deepest도',
          '평균 $mean도',
          '가장 얕게 $shallowest도',
          ...heardAfter,
        ].join(', '),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReportSectionTitle(title),
              const SizedBox(height: AppSpacing.s12),
              Text(verdict, style: text.reportCardTitle),
              const SizedBox(height: AppSpacing.s12),
              figure,
              const SizedBox(height: AppSpacing.s12),
              ReportAngleNumbers(
                deepest: deepest,
                mean: mean,
                shallowest: shallowest,
              ),
              const SizedBox(height: AppSpacing.s12),
              ReportDottedLegend(legend),
              if (armsLine != null) ...[
                const SizedBox(height: AppSpacing.s12),
                armsLine,
              ],
              const SizedBox(height: AppSpacing.s12),
              // Whole words per line, as the boards (keep-all): not
              // '앉을수 / 록'.
              Text(
                CoachMarkedText.keepWords(note),
                style: text.feedbackCaption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "왼팔 평균 87° | 오른팔 평균 90°" and the left-right verdict, on grey.
class _ArmsLine extends StatelessWidget {
  const _ArmsLine({
    required this.left,
    required this.right,
    required this.verdict,
  });

  final String left;
  final String right;
  final String? verdict;

  static const _side = AppSpacing.s12;
  static const _top = 10.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = text.feedbackMeta;
    final value = text.coachChipNumber;
    final verdict = this.verdict;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.cardHigh,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.small)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _top, horizontal: _side),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s4,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '왼팔 평균 ', style: name),
                  TextSpan(text: left, style: value),
                  TextSpan(
                    text: '   |   ',
                    style: name.copyWith(color: AppColors.border),
                  ),
                  TextSpan(text: '오른팔 평균 ', style: name),
                  TextSpan(text: right, style: value),
                ],
              ),
            ),
            if (verdict != null) Text(verdict, style: text.coachSmallBold),
          ],
        ),
      ),
    );
  }
}
