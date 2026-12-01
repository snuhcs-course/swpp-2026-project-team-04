// AI-assisted: Cursor, Grok 4.7, 2026-10-16, 송현우
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/character_rig.dart';
import '../models/exercise_type.dart';
import '../models/exercise_type_korean.dart';
import '../models/form_report.dart';
import '../models/reject_reason_korean.dart';
import '../models/rep_event.dart';
import '../services/feedback/coach_script.dart';
import '../services/feedback/form_analyzer.dart';
import '../services/feedback/form_report_store.dart';
import '../services/feedback/report_metrics.dart';
import '../services/user/user_repository.dart';
import '../theme/app_theme.dart';
import '../viewmodels/feedback_viewmodel.dart';
import '../widgets/body_weight_note.dart';
import '../widgets/report_charts.dart';
import '../widgets/report_parts.dart';
import '../widgets/feedback_charts.dart';
import '../widgets/feedback_parts.dart';
import '../widgets/form_fault_clip.dart';

/// The post-game report of one battle (P14, design D-3): the form score, the
/// five-axis form analysis against the recent battles, the counted reps and
/// the estimated calories and lifted weight, the highlights, the trend and
/// the coach's line. 자세 분석 자세히 보기 opens the evidence ([FeedbackDetailScreen]).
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
    // The character that played; a report that kept none talks as the
    // mouse, as the team's rule (A20 spec 3.7).
    final voice = CoachVoice.of(report.characterId ?? CharacterRig.defaultId);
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

/// A white band the width of the screen: every part of 자세 분석 자세히 보기
/// is one.
class _Section extends StatelessWidget {
  const _Section({required this.child});

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.s20,
    AppSpacing.s20,
    AppSpacing.s20,
    AppSpacing.s16,
  );

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.card,
    child: Padding(padding: _padding, child: child),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.detail});

  final String title;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detail = this.detail;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: text.lobbyCardTitle),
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
      ],
    );
  }
}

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
          for (final axis in ReportAxis.values)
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

/// What the depth is called and measured in for an exercise, in the
/// analyzer's own words.
class _DepthWords {
  const _DepthWords(this.title, this.unit);

  factory _DepthWords.of(ExerciseType exercise) => switch (exercise) {
    ExerciseType.pushUp => const _DepthWords('깊이', '어깨 너비 기준'),
    ExerciseType.squat => const _DepthWords('앉은 깊이', '서 있을 때 허벅지 길이 기준'),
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

/// 자세 분석 자세히 보기 (P14, design D-3 detail): the evidence behind the
/// report. What to fix with the moment it happened, what went well, why reps
/// did not count, the reps per third of the round, and the depth and joint
/// angle over time. The rep-by-rep table is gone.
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
              _Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionTitle('고칠 점'),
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
              _Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionTitle('잘한 점'),
                    for (final f in good) ...[
                      const SizedBox(height: AppSpacing.s12),
                      _CheckLine(f.title),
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
            _SplitSection(report: report, metrics: metrics),
            _gap,
            _depthSection(),
            _gap,
            _angleSection(),
          ],
        ),
      ),
    );
  }

  Widget _depthSection() {
    final words = _DepthWords.of(report.exercise);
    final verdict = _trendSentence(form.depthTrend);
    final Widget body;
    if (FeedbackDepthPlot.hasData(
      report.samples,
      sliceSeconds: form.sliceSeconds,
    )) {
      body = FeedbackChartPanel(
        label: '${words.title} 그래프',
        chart: FeedbackDepthPlot(
          samples: report.samples,
          reps: report.reps,
          sliceSeconds: form.sliceSeconds,
          squat: report.exercise == ExerciseType.squat,
        ),
        caption: ['회색 점선은 인정, 주황 칸이 붙은 점선은 무효 횟수예요.', ?verdict].join('\n'),
      );
    } else if (report.reps.any((r) => r.maxDepth != null)) {
      body = FeedbackNote(['시간별 깊이는 저장되지 않았어요.', ?verdict].join('\n'));
    } else {
      body = const FeedbackNote(_unseen);
    }
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(words.title, detail: words.unit),
          const SizedBox(height: AppSpacing.s12),
          body,
        ],
      ),
    );
  }

  Widget _angleSection() {
    final squat = report.exercise == ExerciseType.squat;
    final Widget body;
    if (squat) {
      body =
          FeedbackHipPlot.hasData(
            report.samples,
            sliceSeconds: form.sliceSeconds,
          )
          ? FeedbackChartPanel(
              label: '엉덩이 각도 그래프',
              chart: FeedbackHipPlot(
                samples: report.samples,
                sliceSeconds: form.sliceSeconds,
              ),
              caption:
                  '똑바로 서면 180°에 가깝고, 깊이 앉을수록 작아져요.\n'
                  '끊긴 곳은 몸이 안 보인 때예요.',
            )
          : const FeedbackNote(_unseen);
    } else if (FeedbackElbowPlot.hasData(
      report.samples,
      sliceSeconds: form.sliceSeconds,
    )) {
      final verdict = switch (form.armBalance) {
        ArmBalance.even => '좌우 각도가 비슷해요.',
        ArmBalance.leftDeeper => '왼팔이 더 굽혀졌어요.',
        ArmBalance.rightDeeper => '오른팔이 더 굽혀졌어요.',
        ArmBalance.unknown => null,
      };
      body = FeedbackChartPanel(
        label: '팔꿈치 각도 그래프',
        chart: FeedbackElbowPlot(
          samples: report.samples,
          sliceSeconds: form.sliceSeconds,
        ),
        caption: ['위가 쭉 편 팔(180°), 아래로 갈수록 많이 굽힌 팔이에요.', ?verdict].join('\n'),
        legend: const FeedbackLegend(),
      );
    } else {
      body = const FeedbackNote(_unseen);
    }
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            squat ? '엉덩이 각도' : '팔꿈치 각도',
            detail: squat ? null : '실선 왼팔 · 점선 오른팔',
          ),
          const SizedBox(height: AppSpacing.s12),
          body,
        ],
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

class _CheckLine extends StatelessWidget {
  const _CheckLine(this.line);

  final String line;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        const Icon(
          Icons.check_rounded,
          size: AppSpacing.s20,
          color: AppColors.statusGood,
        ),
        const SizedBox(width: AppSpacing.s8),
        Expanded(child: Text(line, style: text.reportCardTitle)),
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
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle('무효 사유', detail: '$judged회 중 $invalid회'),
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

/// 10초 구간: counted reps in green with the rejected ones stacked on top in
/// the warning color, for each third of the round.
class _SplitSection extends StatelessWidget {
  const _SplitSection({required this.report, required this.metrics});

  final FormReport report;
  final ReportMetrics metrics;

  static const _barsHeight = 120.0;
  static const _barWidth = 52.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bounds = metrics.splitBounds;
    final valid = metrics.splitValid, invalid = metrics.splitInvalid;
    final most = [
      for (var i = 0; i < valid.length; i++) valid[i] + invalid[i],
      1,
    ].reduce((a, b) => a > b ? a : b);
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(
            // Equal parts (a full round) are named by their length; a KO
            // round's uneven parts are not.
            bounds[2] == 2 * bounds[1] && bounds[3] == 3 * bounds[1]
                ? '${bounds[1]}초 구간'
                : '구간별 횟수',
            detail: '초록 인정 · 주황 무효',
          ),
          const SizedBox(height: AppSpacing.s12),
          Semantics(
            label: [
              for (var i = 0; i < valid.length; i++)
                '${bounds[i]}–${bounds[i + 1]}초 인정 ${valid[i]}회 무효 ${invalid[i]}회',
            ].join(', '),
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < valid.length; i++)
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            invalid[i] == 0
                                ? '${valid[i]}'
                                : '${valid[i]} +${invalid[i]}',
                            style: text.coachChipNumber,
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          SizedBox(
                            width: _barWidth,
                            height: _barsHeight,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              // Without it the bars get no width and the
                              // chart is empty (phone check, 2026-11-26).
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (invalid[i] > 0)
                                  SizedBox(
                                    height: _barsHeight * invalid[i] / most,
                                    child: const ColoredBox(
                                      color: AppColors.warning,
                                    ),
                                  ),
                                SizedBox(
                                  height: _barsHeight * valid[i] / most,
                                  child: const ColoredBox(
                                    color: AppColors.statusGood,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s8),
                          Text(
                            '${bounds[i]}–${bounds[i + 1]}초',
                            style: text.statsAxis,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
