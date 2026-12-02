// AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
import 'package:flutter/foundation.dart';

import '../models/battle_rules.dart';
import '../models/character_rig.dart';
import '../models/exercise_type.dart';
import '../models/form_report.dart';
import '../models/match_record.dart';
import '../services/api/api_client.dart';
import '../services/feedback/coach_script.dart';
import '../services/feedback/feedback_stats.dart';
import '../services/feedback/form_analyzer.dart';
import '../services/feedback/form_report_store.dart';
import '../services/feedback/rep_bottom_angles.dart';
import '../services/feedback/report_coach_line.dart';
import '../services/feedback/report_metrics.dart';
import '../services/user/user_repository.dart';
import 'login_viewmodel.dart';

/// What the stored-feedback screen is showing.
enum FeedbackPhase {
  /// Loading the battle's report.
  loading,

  /// The report is loaded; the feedback screen shows it.
  ready,

  /// The battle has no stored report.
  missing,

  /// Loading failed and the phone has no copy; the user can retry.
  failed,
}

/// What the feedback screen shows of one form report, computed once by the
/// view model with the analyzer's own rules, so the cards and the chart
/// sentences never disagree. Numbers stay in their own units; the screen
/// rounds them and adds the words.
///
/// One known limit (A20, the user's decision of 12/2): the elbow section's
/// arm means are the counted reps' bottom angles (SPEC 4.5), while the
/// arm-balance cards use the analyzer's whole-movement verdict, so in a
/// rare round they can point different ways. The section's own sentence
/// is said only when it agrees with its means ([elbowVerdict]).
class FormFeedback {
  const FormFeedback({
    required this.findings,
    required this.meanDepth,
    required this.depthTrend,
    required this.armBalance,
    required this.paceBuckets,
    required this.sliceSeconds,
    required this.repsPerSecond,
    this.hipRange,
    this.elbowRange,
    this.deepest,
    this.repDepths = const [],
    this.elbowVerdict = ArmBalance.unknown,
  });

  /// The feedback of [report] by [analyzer]'s rules.
  factory FormFeedback.of(
    FormReport report, {
    FormAnalyzer analyzer = const FormAnalyzer(),
  }) {
    final depths = [
      for (final r in report.reps)
        if (r.valid && r.maxDepth != null) r.maxDepth!,
    ];
    // One order for the bars and the deepest rep's number (A20 spec 4.3).
    final ordered = [...report.reps]..sort((a, b) => a.at.compareTo(b.at));
    ({double depth, int rep})? deepest;
    for (final (i, rep) in ordered.indexed) {
      final depth = rep.maxDepth;
      if (!rep.valid || depth == null) continue;
      if (deepest == null || depth > deepest.depth) {
        deepest = (depth: depth, rep: i + 1);
      }
    }
    final roundSeconds = report.roundLength.inMilliseconds / 1000;
    final slice = roundSeconds <= 0 ? 5.0 : roundSeconds / battleTimeSlices;
    final buckets = List<int>.filled(battleTimeSlices, 0);
    for (final rep in report.reps) {
      if (!rep.valid) continue;
      // A rep closing as time runs out, or just after, still scored: it
      // goes in the last slice rather than off the chart.
      final index = (rep.at.inMilliseconds / 1000 / slice).floor();
      buckets[index.clamp(0, battleTimeSlices - 1)]++;
    }
    final armBalance = analyzer.armBalance(report);
    final elbowRange = report.exercise == ExerciseType.pushUp
        ? RepBottomAngles.elbow(report)
        : null;
    return FormFeedback(
      findings: analyzer.analyze(report),
      meanDepth: depths.isEmpty
          ? null
          : depths.reduce((a, b) => a + b) / depths.length,
      depthTrend: analyzer.depthTrend(report),
      armBalance: armBalance,
      paceBuckets: List.unmodifiable(buckets),
      sliceSeconds: slice,
      repsPerSecond: roundSeconds <= 0 ? 0 : report.validReps / roundSeconds,
      hipRange: report.exercise == ExerciseType.squat
          ? RepBottomAngles.hip(report)
          : null,
      elbowRange: elbowRange,
      elbowVerdict:
          elbowRange != null &&
              elbowRange.agreesWith(
                armBalance,
                evenGap: analyzer.rules.maxElbowGap,
              )
          ? armBalance
          : ArmBalance.unknown,
      deepest: deepest,
      repDepths: List.unmodifiable([
        for (final rep in ordered) (depth: rep.maxDepth, counted: rep.valid),
      ]),
    );
  }

  /// The rule findings: issues first, then good points, then notes.
  final List<FormFinding> findings;

  /// Mean depth of the counted reps (push-up: head drop in shoulder widths;
  /// squat: share of the standing thigh); null when none had a depth.
  final double? meanDepth;

  /// Whether the counted reps kept their depth to the end.
  final DepthTrend depthTrend;

  /// Which arm bent more; [ArmBalance.unknown] for a squat or too little data.
  final ArmBalance armBalance;

  /// Counted reps in each of the round's [battleTimeSlices] equal slices;
  /// they add up to [FormReport.validReps] (a rep at or after the end is in
  /// the last slice).
  final List<int> paceBuckets;

  /// Seconds in one slice: 5 for a 30 s round, less for a KO round.
  final double sliceSeconds;

  /// Counted reps per second of the round played.
  final double repsPerSecond;

  /// A squat's hip angle at the bottom of each counted rep (A20 spec 4.4);
  /// null for a push-up or with too few reps seen.
  final RepAngleRange? hipRange;

  /// A push-up's elbow angle at the bottom of each counted rep, with each
  /// arm's mean (A20 spec 4.5); null for a squat or with too few reps seen.
  final ElbowAngleRange? elbowRange;

  /// The deepest counted rep: its depth and its place in the round's reps
  /// (1 first); null when no counted rep has a depth.
  final ({double depth, int rep})? deepest;

  /// Every rep in time order, counted or not: its deepest point (null when
  /// not seen) and whether it counted. [deepest]'s number is its place
  /// here.
  final List<({double? depth, bool counted})> repDepths;

  /// The left-right verdict the elbow section says beside each arm's mean:
  /// [armBalance] when those means, as shown, agree with it
  /// ([ElbowAngleRange.agreesWith]); else [ArmBalance.unknown], and no
  /// sentence (PR #133 review). The analyzer's verdict itself is unchanged.
  final ArmBalance elbowVerdict;

  /// The findings to fix, in the analyzer's order.
  List<FormFinding> get issues => [
    for (final f in findings)
      if (f.kind == FindingKind.issue) f,
  ];

  /// The findings that went well.
  List<FormFinding> get goods => [
    for (final f in findings)
      if (f.kind == FindingKind.good) f,
  ];

  /// The report's 코치 한마디 in [voice], from these findings and
  /// [metrics] by [ReportCoachLine.match] (A20 spec 3.7).
  List<CoachPiece> coachLine(ReportMetrics metrics, CoachVoice voice) =>
      ReportCoachLine.match(findings: findings, metrics: metrics, voice: voice);
}

/// Immutable state rendered by the stored-feedback screen.
class FeedbackState {
  const FeedbackState({
    this.phase = FeedbackPhase.loading,
    this.report,
    this.form,
    this.fromPhone = false,
    this.errorMessage,
    this.metrics,
    this.history = ReportHistory.none,
  });

  final FeedbackPhase phase;

  /// The battle's full form report, for the ready phase.
  final FormReport? report;

  /// What the screen shows of [report]; set with it in the ready phase.
  final FormFeedback? form;

  /// The report is the copy kept on this phone, because the server could
  /// not be reached.
  final bool fromPhone;

  /// Why loading failed, for the failed phase.
  final String? errorMessage;

  /// The post-game report's numbers of [report] (P14); set with it.
  final ReportMetrics? metrics;

  /// [report] against the recent battles kept on this phone; empty until
  /// they are read, and when there are none.
  final ReportHistory history;
}

/// Loads the form report of one past battle, so the same feedback screen
/// the user saw after it can be shown again.
///
/// The server's copy comes first, so it works on any phone. When the server
/// cannot be reached, the copy this phone kept after the battle is used. A
/// phone report matches a battle when its end time equals the battle's
/// [MatchRecord.playedAt] (bot battles store the report's end time, online
/// ones the server's, which the report also uses).
///
/// [FeedbackViewModel.fromReport] shows a report already in hand (the result
/// and the online result), so all three ways in give the same state.
class FeedbackViewModel extends ChangeNotifier {
  FeedbackViewModel({
    required MatchRecord this.match,
    required UserRepository this._repository,
    this._phoneReports,
    this.analyzer = const FormAnalyzer(),
    this.weightKg,
  }) : _profiles = _repository;

  /// Ready at once with [report] on [weightKg]. [load] then reads the
  /// recent battles kept on the phone for the comparisons and, without
  /// [weightKg], the body weight from [profiles]; it does nothing without
  /// either.
  FeedbackViewModel.fromReport(
    FormReport report, {
    this.analyzer = const FormAnalyzer(),
    this._phoneReports,
    this.weightKg,
    this._profiles,
  }) : match = null,
       _repository = null,
       _state = _ready(report, analyzer, weightKg: weightKg);

  /// The past battle whose report is loaded; null for [fromReport].
  final MatchRecord? match;
  final UserRepository? _repository;
  final FormReportStore? _phoneReports;

  /// Where the body weight is read when [weightKg] is not given.
  final UserRepository? _profiles;

  /// The rules the feedback is computed with.
  final FormAnalyzer analyzer;

  /// The user's body weight for the estimates when known up front; null
  /// reads it from the profile, and without one there the report uses
  /// [ReportMetrics.defaultWeightKg] and says it is assumed.
  final double? weightKg;

  /// The weight the numbers use: [weightKg], else the profile's once read.
  double? _weight;

  /// How long a loaded report waits for the profile's body weight.
  static const weightWait = Duration(seconds: 2);

  /// How long the comparison waits for the account's own battles before it
  /// uses every kept report, as offline.
  static const accountWait = Duration(seconds: 2);

  FeedbackState _state = const FeedbackState();
  bool _loading = false;
  bool _disposed = false;

  FeedbackState get state => _state;

  /// Who says [report]'s 코치 한마디 (A20 spec 3.7): the character that
  /// played it; a report that kept none talks as the mouse (the team's
  /// default character).
  static CoachVoice voiceOf(FormReport report) =>
      CoachVoice.of(report.characterId ?? CharacterRig.defaultId);

  static FeedbackState _ready(
    FormReport report,
    FormAnalyzer analyzer, {
    bool fromPhone = false,
    double? weightKg,
    List<FormReport> kept = const [],
  }) => FeedbackState(
    phase: FeedbackPhase.ready,
    report: report,
    form: FormFeedback.of(report, analyzer: analyzer),
    fromPhone: fromPhone,
    metrics: ReportMetrics.of(report, weightKg: weightKg, analyzer: analyzer),
    history: ReportHistory.of(
      report,
      kept,
      weightKg: weightKg,
      analyzer: analyzer,
    ),
  );

  /// Loads the report, then compares it with the recent battles kept on
  /// this phone. Does nothing while a load is running, so a double tap on
  /// retry sends one request. For [fromReport] it only reads the recent
  /// battles, once.
  Future<void> load() async {
    final match = this.match, repository = _repository;
    if (_disposed || _loading) return;
    if (match == null || repository == null) {
      await _compareFromReport();
      return;
    }
    _loading = true;
    _setState(const FeedbackState());
    // Asked alongside the report. The profile read first sends any queued
    // battles, so it gets a short limit and then the default weight is used.
    final weight = _readWeight().timeout(weightWait, onTimeout: () => null);
    // The kept battles and the account's own are read alongside too; the
    // read never fails (see [_kept]).
    final keeping = _kept(match.exercise);
    try {
      final id = match.id;
      final report = id == null ? null : await repository.fetchFeedback(id);
      _setState(
        report == null
            ? const FeedbackState(phase: FeedbackPhase.missing)
            : _ready(
                report,
                analyzer,
                weightKg: await weight,
                kept: _ownOf(report, await keeping),
              ),
      );
    } on Exception catch (e) {
      final kept = await keeping;
      final copy = _phoneCopy(kept.all);
      _setState(
        copy != null
            ? _ready(
                copy,
                analyzer,
                fromPhone: true,
                weightKg: await weight,
                kept: _ownOf(copy, kept),
              )
            : FeedbackState(
                phase: FeedbackPhase.failed,
                errorMessage: e is ApiException
                    ? e.message
                    : genericErrorMessage,
              ),
      );
    } finally {
      _loading = false;
    }
  }

  bool _compared = false;

  Future<void> _compareFromReport() async {
    final report = _state.report;
    if (_compared || report == null) return;
    if (_phoneReports == null && (weightKg != null || _profiles == null)) {
      return;
    }
    _compared = true;
    final reading = _readWeight();
    final kept = _ownOf(report, await _kept(report.exercise));
    final weight = await reading;
    if (kept.isEmpty && weight == weightKg) return;
    _setState(
      _ready(
        report,
        analyzer,
        fromPhone: _state.fromPhone,
        weightKg: weight,
        kept: kept,
      ),
    );
  }

  /// [weightKg], else the body weight in the user's profile; null when the
  /// profile has none or cannot be read, so the report assumes the default.
  Future<double?> _readWeight() async {
    final known = weightKg ?? _weight;
    final profiles = _profiles;
    if (known != null || profiles == null) return known;
    try {
      return _weight = (await profiles.fetchProfile()).weightKg;
    } on Exception {
      return null;
    }
  }

  /// Every battle kept on this phone (none when there is no store or it
  /// cannot be read), with when the account's own [exercise] battles on
  /// the server ended (null when that cannot be read in [accountWait]).
  Future<_Kept> _kept(ExerciseType exercise) async {
    final store = _phoneReports;
    if (store == null) return (all: const <FormReport>[], mine: null);
    final reading = _accountBattles(exercise);
    List<FormReport> all;
    try {
      all = await store.list();
    } on Exception {
      all = const [];
    }
    return (all: all, mine: await reading);
  }

  /// The kept battles that are [shown]'s account's.
  ///
  /// The phone keeps every account's reports in one place, so a phone
  /// shared by testers would compare one account with another's battles
  /// (phone check, 2026-11-26). A10 (PM, 2026-11-27):
  /// - a report that knows its account counts only for the same account as
  ///   [shown], offline or not;
  /// - a report without one (saved before A10), or any report when [shown]
  ///   has none, counts only when the account's server battles have one
  ///   that ended at the same moment; without that list it does not count.
  /// With nothing left the report says 비교 기록 없음.
  static List<FormReport> _ownOf(FormReport shown, _Kept kept) {
    final owner = shown.accountId;
    final mine = kept.mine;
    return [
      for (final r in kept.all)
        if (owner != null && r.accountId != null
            ? r.accountId == owner
            : mine?.contains(r.endedAt.millisecondsSinceEpoch) ?? false)
          r,
    ];
  }

  /// When the signed-in account's [exercise] battles ended, in
  /// milliseconds; null when they cannot be read.
  Future<Set<int>?> _accountBattles(ExerciseType exercise) async {
    final source = _profiles;
    if (source is! FeedbackStatsSource) return null;
    try {
      final points = await (source as FeedbackStatsSource)
          .fetchStatsPoints(exercise: exercise)
          .timeout(accountWait);
      return {for (final p in points) p.playedAt.millisecondsSinceEpoch};
    } on Object {
      return null;
    }
  }

  FormReport? _phoneCopy(List<FormReport> kept) {
    final playedAt = match?.playedAt;
    if (playedAt == null) return null;
    return kept
        .where(
          (r) =>
              r.endedAt.millisecondsSinceEpoch ==
              playedAt.millisecondsSinceEpoch,
        )
        .firstOrNull;
  }

  void _setState(FeedbackState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The phone's kept battles and when the account's own ended on the
/// server (null when unknown).
typedef _Kept = ({List<FormReport> all, Set<int>? mine});
