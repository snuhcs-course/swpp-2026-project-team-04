// AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/form_report.dart';
import 'package:gymrats_app/models/match_record.dart';
import 'package:gymrats_app/models/user_profile.dart';
import 'package:gymrats_app/services/api/api_client.dart';
import 'package:gymrats_app/services/feedback/coach_script.dart';
import 'package:gymrats_app/services/feedback/form_analyzer.dart';
import 'package:gymrats_app/services/feedback/form_report_store.dart';
import 'package:gymrats_app/services/feedback/report_coach_line.dart';
import 'package:gymrats_app/services/feedback/report_metrics.dart';
import 'package:gymrats_app/viewmodels/feedback_viewmodel.dart';
import 'package:gymrats_app/viewmodels/login_viewmodel.dart';

import '../support/fakes.dart';
import '../support/feedback_fakes.dart';
import '../support/form_report_fixtures.dart';

final _endedAt = DateTime.utc(2026, 10, 21, 3, 0, 5, 250);

MatchRecord _match({
  int? id = 7,
  DateTime? playedAt,
  ExerciseType exercise = ExerciseType.pushUp,
}) => MatchRecord(
  id: id,
  exercise: exercise,
  opponentName: 'RepBot',
  myReps: 3,
  opponentReps: 1,
  playedAt: playedAt ?? _endedAt.toLocal(),
);

/// A phone store whose reads fail.
class _BrokenStore implements FormReportStore {
  @override
  Future<List<FormReport>> list() => Future.error(Exception('disk'));

  @override
  Future<FormReport?> latest() => Future.error(Exception('disk'));

  @override
  Future<void> save(FormReport report) async {}
}

void main() {
  late FakeUserRepository repository;
  late InMemoryFormReportStore phone;

  setUp(() {
    repository = FakeUserRepository();
    phone = InMemoryFormReportStore();
  });

  FeedbackViewModel vm(MatchRecord match, {FormReportStore? store}) =>
      FeedbackViewModel(
        match: match,
        repository: repository,
        phoneReports: store ?? phone,
      );

  test('starts loading', () {
    expect(vm(_match()).state.phase, FeedbackPhase.loading);
  });

  test("loads the battle's report from the server", () async {
    final report = sampleReport(endedAt: _endedAt);
    repository.reports = {7: report};
    final model = vm(_match());
    await model.load();
    expect(repository.feedbackRequests, [7]);
    expect(model.state.phase, FeedbackPhase.ready);
    expect(model.state.report, same(report));
    expect(model.state.fromPhone, isFalse);
  });

  test('a battle without a stored report is missing', () async {
    final model = vm(_match());
    await model.load();
    expect(model.state.phase, FeedbackPhase.missing);
  });

  test('a battle with no server id is missing without a request', () async {
    final model = vm(_match(id: null));
    await model.load();
    expect(model.state.phase, FeedbackPhase.missing);
    expect(repository.feedbackRequests, isEmpty);
  });

  test("offline, the phone's copy of the same battle is shown", () async {
    final copy = sampleReport(endedAt: _endedAt);
    await phone.save(sampleReport(endedAt: DateTime.utc(2026, 10, 20)));
    await phone.save(copy);
    repository.feedbackError = const ApiException(ApiErrorKind.network);
    final model = vm(_match());
    await model.load();
    expect(model.state.phase, FeedbackPhase.ready);
    expect(model.state.report, same(copy));
    expect(model.state.fromPhone, isTrue);
  });

  test('offline without a phone copy fails with the reason', () async {
    await phone.save(sampleReport(endedAt: DateTime.utc(2026, 10, 20)));
    repository.feedbackError = const ApiException(ApiErrorKind.network);
    final model = vm(_match());
    await model.load();
    expect(model.state.phase, FeedbackPhase.failed);
    expect(
      model.state.errorMessage,
      const ApiException(ApiErrorKind.network).message,
    );
  });

  test('another failure, or an unreadable phone store, fails too', () async {
    repository.feedbackError = Exception('boom');
    final model = vm(_match(), store: _BrokenStore());
    await model.load();
    expect(model.state.phase, FeedbackPhase.failed);
    expect(model.state.errorMessage, genericErrorMessage);
  });

  test('a battle without a time has no phone copy to look for', () async {
    repository.feedbackError = Exception('boom');
    final model = FeedbackViewModel(
      match: const MatchRecord(
        id: 7,
        exercise: ExerciseType.pushUp,
        opponentName: 'RepBot',
        myReps: 1,
        opponentReps: 0,
      ),
      repository: repository,
    );
    await model.load();
    expect(model.state.phase, FeedbackPhase.failed);
  });

  test('retry after a failure loads again', () async {
    repository.feedbackError = Exception('boom');
    final model = vm(_match());
    await model.load();
    repository
      ..feedbackError = null
      ..reports = {7: sampleReport()};
    await model.load();
    expect(model.state.phase, FeedbackPhase.ready);
  });

  test('load while loading fetches only once', () async {
    repository.feedbackGate = Completer();
    final model = vm(_match());
    final first = model.load();
    final second = model.load();
    repository.feedbackGate!.complete();
    await Future.wait([first, second]);
    expect(repository.feedbackRequests, [7]);
  });

  test('a report arriving after dispose is dropped', () async {
    repository
      ..feedbackGate = Completer()
      ..reports = {7: sampleReport()};
    final model = vm(_match());
    final loading = model.load();
    model.dispose();
    repository.feedbackGate!.complete();
    await loading;
    expect(model.state.phase, FeedbackPhase.loading);
    await model.load();
    expect(repository.feedbackRequests, [7]);
  });

  group('feedback values the screen shows', () {
    test('a report loaded from the server comes with its feedback', () async {
      repository.reports = {7: sampleReport(valid: 3, rejected: 1)};
      final model = vm(_match());
      await model.load();
      final form = model.state.form!;
      expect(form.findings.first.title, '깊이 부족 1회');
      expect(form.meanDepth, 1.5);
    });

    test('the phone copy comes with its feedback too', () async {
      repository.feedbackError = Exception('offline');
      await phone.save(sampleReport(endedAt: _endedAt));
      final model = vm(_match());
      await model.load();
      expect(model.state.fromPhone, isTrue);
      expect(model.state.form, isNotNull);
    });

    test('a report in hand is ready at once and never loads', () async {
      final report = squatReport();
      final model = FeedbackViewModel.fromReport(report);
      expect(model.state.phase, FeedbackPhase.ready);
      expect(model.state.report, same(report));
      expect(model.match, isNull);
      await model.load();
      expect(model.state.phase, FeedbackPhase.ready);
      expect(repository.feedbackRequests, isEmpty);
    });

    test(
      'UAT-4 squat run: 4 counted, 2 rejected, the issue, a row per rep',
      () {
        final state = FeedbackViewModel.fromReport(squatReport()).state;
        expect(state.report!.validReps, 4);
        expect(state.report!.invalidReps, 2);
        expect(state.report!.reps, hasLength(6));
        final issue = state.form!.findings.first;
        expect(issue.title, '얕은 스쿼트 2회');
        expect(issue.fix, isNotNull);
        expect(state.form!.meanDepth, 0.9);
        expect(state.form!.armBalance, ArmBalance.unknown);
        expect(state.form!.depthTrend, DepthTrend.kept);
      },
    );

    test('mean depth is over counted reps only, null without one', () {
      expect(
        FormFeedback.of(sampleReport(valid: 0, rejected: 2)).meanDepth,
        isNull,
      );
      final report = FormReport(
        endedAt: _endedAt,
        opponentName: 'RepBot',
        roundLength: const Duration(seconds: 30),
        reps: const [
          RepRecord(index: 1, valid: true, at: Duration.zero, maxDepth: 1),
          RepRecord(index: 2, valid: true, at: Duration.zero, maxDepth: 2),
          RepRecord(index: 3, valid: true, at: Duration.zero),
          RepRecord(index: 4, valid: false, at: Duration.zero, maxDepth: 9),
        ],
        samples: const [],
      );
      expect(FormFeedback.of(report).meanDepth, 1.5);
    });

    test('the reps in time order with their depth and count, one order '
        "for the depth bars and the deepest rep's number (A20 spec 4.3)", () {
      final report = FormReport(
        endedAt: _endedAt,
        opponentName: 'RepBot',
        roundLength: const Duration(seconds: 30),
        reps: const [
          RepRecord(
            index: 3,
            valid: true,
            at: Duration(seconds: 9),
            maxDepth: 1.4,
          ),
          RepRecord(
            index: 1,
            valid: true,
            at: Duration(seconds: 2),
            maxDepth: 1.1,
          ),
          RepRecord(index: 2, valid: false, at: Duration(seconds: 5)),
          RepRecord(
            index: 4,
            valid: false,
            at: Duration(seconds: 12),
            maxDepth: 1.9,
          ),
        ],
        samples: const [],
      );
      final form = FormFeedback.of(report);
      expect(form.repDepths, [
        (depth: 1.1, counted: true),
        (depth: null, counted: false),
        (depth: 1.4, counted: true),
        (depth: 1.9, counted: false),
      ]);
      // The deeper turned-down rep is not the deepest; 1.4 is third in time.
      expect(form.deepest, (depth: 1.4, rep: 3));
      expect(
        FormFeedback.of(sampleReport(valid: 0, rejected: 0)).repDepths,
        isEmpty,
      );
    });

    test('pace: counted reps per 5 s slice of a 30 s round', () {
      final form = FormFeedback.of(sampleReport(valid: 4, rejected: 2));
      // Reps close at 0, 2, 4, 6 s (counted) and 8, 10 s (rejected).
      expect(form.sliceSeconds, 5);
      expect(form.paceBuckets, [3, 1, 0, 0, 0, 0]);
      expect(form.repsPerSecond, closeTo(4 / 30, 1e-9));
    });

    test('a KO round is cut into six shorter slices', () {
      final report = FormReport(
        endedAt: _endedAt,
        opponentName: 'RepBot',
        roundLength: const Duration(seconds: 12),
        reps: const [
          RepRecord(index: 1, valid: true, at: Duration(seconds: 1)),
          RepRecord(index: 2, valid: true, at: Duration(seconds: 11)),
          RepRecord(index: 3, valid: true, at: Duration(seconds: 13)),
        ],
        samples: const [],
      );
      final form = FormFeedback.of(report);
      expect(form.sliceSeconds, 2);
      // The rep at 13 s closed after the 12 s round: still in the last slice.
      expect(form.paceBuckets, [1, 0, 0, 0, 0, 2]);
      expect(form.paceBuckets.length, 6);
    });

    test('a rep closing exactly at the end is in the last slice', () {
      final form = FormFeedback.of(
        FormReport(
          endedAt: _endedAt,
          opponentName: 'RepBot',
          roundLength: const Duration(seconds: 30),
          reps: const [
            RepRecord(index: 1, valid: true, at: Duration(seconds: 29)),
            RepRecord(index: 2, valid: true, at: Duration(seconds: 30)),
            RepRecord(index: 3, valid: false, at: Duration(seconds: 30)),
          ],
          samples: const [],
        ),
      );
      expect(form.paceBuckets, [0, 0, 0, 0, 0, 2]);
      expect(form.paceBuckets.reduce((a, b) => a + b), 2);
    });

    test('a round without length keeps 5 s slices and no rate', () {
      final report = FormReport(
        endedAt: _endedAt,
        opponentName: 'RepBot',
        roundLength: Duration.zero,
        reps: const [RepRecord(index: 1, valid: true, at: Duration.zero)],
        samples: const [],
      );
      final form = FormFeedback.of(report);
      expect(form.sliceSeconds, 5);
      expect(form.repsPerSecond, 0);
      expect(form.paceBuckets.first, 1);
    });

    test('the verdicts use the analyzer the view model was given', () {
      const strict = FormAnalyzer(rules: FormRules(minRepsForTrend: 2));
      final model = FeedbackViewModel.fromReport(
        sampleReport(valid: 2),
        analyzer: strict,
      );
      expect(model.state.form!.depthTrend, DepthTrend.kept);
      expect(
        FeedbackViewModel.fromReport(sampleReport(valid: 2))
            .state
            .form!
            .depthTrend,
        DepthTrend.tooFew,
      );
    });
  });

  group('the report words (P14)', () {
    FormFinding finding(FindingKind kind, String title, {String? fix}) =>
        FormFinding(kind: kind, title: title, detail: '$title 설명', fix: fix);
    FormFeedback feedback(List<FormFinding> findings) => FormFeedback(
      findings: findings,
      meanDepth: null,
      depthTrend: DepthTrend.tooFew,
      armBalance: ArmBalance.unknown,
      paceBuckets: const [0, 0, 0, 0, 0, 0],
      sliceSeconds: 5,
      repsPerSecond: 0,
    );

    test('issues and good points are split in the analyzer order', () {
      final form = feedback([
        finding(FindingKind.issue, 'A'),
        finding(FindingKind.good, 'B'),
        finding(FindingKind.issue, 'C'),
        finding(FindingKind.note, 'D'),
      ]);
      expect(form.issues.map((f) => f.title), ['A', 'C']);
      expect(form.goods.map((f) => f.title), ['B']);
    });

    test("the coach's voice is the played character's; a report that kept "
        'none talks as the mouse (A20 spec 3.7)', () {
      FormReport playedAs(String? id) =>
          FormReport.fromJson(sampleReport().toJson()..['characterId'] = id);
      expect(FeedbackViewModel.voiceOf(playedAs('seal')).characterId, 'seal');
      expect(FeedbackViewModel.voiceOf(playedAs('seal')).ending, '범');
      expect(FeedbackViewModel.voiceOf(playedAs(null)).characterId, 'mouse');
      expect(FeedbackViewModel.voiceOf(playedAs(null)).ending, '찍');
    });

    test('the coach line is the report rule (A20 spec 3.7) on these '
        "findings, in the played character's voice", () {
      final metrics = ReportMetrics.of(sampleReport(valid: 6));
      final voice = CoachVoice.of('seal');
      for (final findings in [
        [
          finding(FindingKind.good, 'B'),
          finding(FindingKind.issue, 'A', fix: '고쳐요'),
        ],
        [finding(FindingKind.issue, 'A')],
        [finding(FindingKind.good, 'B')],
        const <FormFinding>[],
      ]) {
        expect(
          feedback(findings).coachLine(metrics, voice),
          ReportCoachLine.match(
            findings: findings,
            metrics: metrics,
            voice: voice,
          ),
        );
      }
      expect(
        feedback([
          finding(FindingKind.good, 'B'),
          finding(FindingKind.issue, 'A', fix: '고쳐요'),
        ]).coachLine(metrics, voice).map((p) => p.text).join(),
        '‘A’ 하나만 고치면 된다범! 고쳐요',
      );
    });
  });

  group('the post-game report numbers (P14)', () {
    /// Earlier battles kept on the phone, [minutes] before the shown one.
    Future<void> keep(
      List<(int, int)> validAtMinutesBefore, {
      int? account,
    }) async {
      for (final (valid, minutes) in validAtMinutesBefore) {
        await phone.save(
          sampleReport(
            valid: valid,
            endedAt: _endedAt.subtract(Duration(minutes: minutes)),
            accountId: account,
          ),
        );
      }
    }

    /// The shown battle, played by account 7.
    FormReport mine({int valid = 6}) =>
        sampleReport(valid: valid, endedAt: _endedAt, accountId: 7);

    test('a loaded report comes with its metrics and, with earlier battles '
        'of its account on the phone, the comparison', () async {
      await keep([(2, 30), (4, 20)], account: 7);
      repository.reports = {7: mine()};
      final model = vm(_match());
      await model.load();
      final state = model.state;
      expect(state.metrics!.validReps, 6);
      expect(state.metrics!.weightAssumed, isTrue);
      expect(state.history.recentCount, 2);
      expect(state.history.meanValidReps, 3);
      expect(state.history.trend.map((p) => p.validReps), [2, 4, 6]);
    });

    test("only the account's own kept battles are compared: the phone keeps "
        'every account\'s (phone check, 2026-11-26)', () async {
      // 30 and 20 minutes before: only the 20-minute one is this account's.
      await keep([(2, 30), (4, 20)]);
      final account = FakeStatsUserRepository()
        ..reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
      account.stats.points = [
        statsPoint(1, _endedAt.subtract(const Duration(minutes: 20))),
        statsPoint(7, _endedAt),
      ];
      final model = FeedbackViewModel(
        match: _match(),
        repository: account,
        phoneReports: phone,
      );
      await model.load();
      expect(model.state.history.trend.map((p) => p.validReps), [4, 6]);
      expect(model.state.history.meanValidReps, 4);
    });

    test("the account's battles are asked for by the exercise shown", () async {
      final account = FakeStatsUserRepository()
        ..reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
      final model = FeedbackViewModel(
        match: _match(exercise: ExerciseType.squat),
        repository: account,
        phoneReports: phone,
      );
      await model.load();
      expect(account.stats.calls.map((c) => c.exercise), [ExerciseType.squat]);
    });

    test('an account list that takes over two seconds is not waited for: '
        "the account's own kept battles are compared, those of no known "
        'account are not (A10)', () {
      fakeAsync((async) {
        keep([(2, 30)]);
        keep([(4, 20)], account: 7);
        async.flushMicrotasks();
        final account = FakeStatsUserRepository()..reports = {7: mine()};
        account.stats
          ..points = [statsPoint(7, _endedAt)]
          ..gate = Completer<void>();
        final model = FeedbackViewModel(
          match: _match(),
          repository: account,
          phoneReports: phone,
        );
        model.load();
        async.elapse(
          FeedbackViewModel.accountWait - const Duration(milliseconds: 1),
        );
        expect(model.state.phase, FeedbackPhase.loading);
        async.elapse(const Duration(milliseconds: 2));
        expect(model.state.phase, FeedbackPhase.ready);
        expect(model.state.history.trend.map((p) => p.validReps), [4, 6]);
      });
    });

    test("a report in hand is compared only with the account's own kept "
        'battles too', () async {
      await keep([(2, 30), (4, 20)]);
      final account = FakeStatsUserRepository();
      account.stats.points = [
        statsPoint(1, _endedAt.subtract(const Duration(minutes: 30))),
        statsPoint(7, _endedAt),
      ];
      final model = FeedbackViewModel.fromReport(
        sampleReport(valid: 6, endedAt: _endedAt),
        phoneReports: phone,
        profiles: account,
      );
      await model.load();
      expect(model.state.history.trend.map((p) => p.validReps), [2, 6]);
    });

    test("after another account played on this phone, offline: only this "
        "account's kept battles are compared; one saved before accounts "
        'is not, as its owner is unknown (A10)', () async {
      await keep([(2, 30)]);
      await keep([(9, 25)], account: 8);
      await keep([(4, 20)], account: 7);
      final account = FakeStatsUserRepository()..reports = {7: mine()};
      account.stats.error = Exception('offline');
      final model = FeedbackViewModel(
        match: _match(),
        repository: account,
        phoneReports: phone,
      );
      await model.load();
      expect(model.state.history.trend.map((p) => p.validReps), [4, 6]);
    });

    test('a battle saved before accounts counts once the server shows it '
        "was this account's (A10)", () async {
      await keep([(2, 30), (3, 25)]);
      await keep([(9, 22)], account: 8);
      final account = FakeStatsUserRepository()..reports = {7: mine()};
      account.stats.points = [
        statsPoint(1, _endedAt.subtract(const Duration(minutes: 30))),
        statsPoint(7, _endedAt),
      ];
      final model = FeedbackViewModel(
        match: _match(),
        repository: account,
        phoneReports: phone,
      );
      await model.load();
      expect(model.state.history.trend.map((p) => p.validReps), [2, 6]);
    });

    test('a shown report saved before accounts is compared only with '
        "battles the server shows as this account's; none when it cannot "
        'tell, so the report says 비교 기록 없음 (A10)', () async {
      await keep([(2, 30)]);
      await keep([(4, 20)], account: 7);
      final account = FakeStatsUserRepository()
        ..reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
      account.stats.error = Exception('offline');
      final model = FeedbackViewModel(
        match: _match(),
        repository: account,
        phoneReports: phone,
      );
      await model.load();
      expect(model.state.history.hasHistory, isFalse);
      expect(model.state.history.trend.map((p) => p.validReps), [6]);
    });

    test('with no other battle of its account the report has nothing to '
        'compare (A10)', () async {
      await keep([(9, 20)], account: 8);
      repository.reports = {7: mine()};
      final model = vm(_match());
      await model.load();
      expect(model.state.history.hasHistory, isFalse);
    });

    test('the given body weight is used for the estimates', () async {
      repository.reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
      final model = FeedbackViewModel(
        match: _match(),
        repository: repository,
        phoneReports: phone,
        weightKg: 80,
      );
      await model.load();
      expect(model.state.metrics!.weightAssumed, isFalse);
      expect(model.state.metrics!.liftedKg, closeTo(6 * 80 * 0.64, 1e-9));
    });

    test(
      'offline, the phone copy is compared with the other kept battles',
      () async {
        await keep([(1, 10)], account: 7);
        final copy = mine(valid: 3);
        await phone.save(copy);
        repository.feedbackError = const ApiException(ApiErrorKind.network);
        final model = vm(_match());
        await model.load();
        expect(model.state.fromPhone, isTrue);
        expect(model.state.history.recentCount, 1);
        expect(model.state.history.meanValidReps, 1);
      },
    );

    test("offline on a shared phone, the phone copy is compared only with "
        "its own account's kept battles, not another account's nor one "
        'saved before accounts (A10)', () async {
      await keep([(2, 30)]);
      await keep([(9, 25)], account: 8);
      await keep([(4, 20)], account: 7);
      await phone.save(mine(valid: 3));
      repository.feedbackError = const ApiException(ApiErrorKind.network);
      final model = vm(_match());
      await model.load();
      expect(model.state.fromPhone, isTrue);
      expect(model.state.history.trend.map((p) => p.validReps), [4, 3]);
    });

    test('offline, a phone copy saved before accounts has nothing it can '
        'tell is its own: 비교 기록 없음 (A10)', () async {
      await keep([(2, 30)]);
      await keep([(4, 20)], account: 7);
      await phone.save(sampleReport(valid: 3, endedAt: _endedAt));
      repository.feedbackError = const ApiException(ApiErrorKind.network);
      final model = vm(_match());
      await model.load();
      expect(model.state.fromPhone, isTrue);
      expect(model.state.history.hasHistory, isFalse);
    });

    test(
      'an unreadable phone store leaves the report without comparison',
      () async {
        repository.reports = {7: sampleReport(endedAt: _endedAt)};
        final model = vm(_match(), store: _BrokenStore());
        await model.load();
        expect(model.state.phase, FeedbackPhase.ready);
        expect(model.state.metrics, isNotNull);
        expect(model.state.history.hasHistory, isFalse);
      },
    );

    test('a report in hand has its metrics at once; load reads the kept '
        'battles once for the comparison', () async {
      await keep([(4, 5)], account: 7);
      final model = FeedbackViewModel.fromReport(mine(), phoneReports: phone);
      expect(model.state.metrics!.validReps, 6);
      expect(model.state.history.hasHistory, isFalse);
      var notified = 0;
      model.addListener(() => notified++);
      await model.load();
      expect(model.state.history.meanValidReps, 4);
      await model.load();
      expect(notified, 1);
    });

    test('without a given weight, the one in the profile is used, read '
        'alongside the report', () async {
      repository.profile = const UserProfile(name: '우현', weightKg: 80);
      repository.reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
      final model = vm(_match());
      await model.load();
      expect(model.state.metrics!.weightAssumed, isFalse);
      expect(model.state.metrics!.weightKg, 80);
      expect(repository.fetchCount, 1);
      // A retry does not ask again.
      await model.load();
      expect(repository.fetchCount, 1);
    });

    test(
      'no weight in the profile, or no profile, assumes the default',
      () async {
        repository.reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
        final none = vm(_match());
        await none.load();
        expect(none.state.metrics!.weightAssumed, isTrue);
        repository.error = const ApiException(ApiErrorKind.network);
        final unreachable = vm(_match());
        await unreachable.load();
        expect(unreachable.state.phase, FeedbackPhase.ready);
        expect(unreachable.state.metrics!.weightAssumed, isTrue);
      },
    );

    test('a slow profile does not hold the report: past the limit it opens '
        'on the default weight', () {
      fakeAsync((async) {
        repository.reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
        repository.gate = Completer<void>();
        final model = vm(_match());
        model.load();
        async.elapse(
          FeedbackViewModel.weightWait - const Duration(milliseconds: 1),
        );
        expect(model.state.phase, FeedbackPhase.loading);
        async.elapse(const Duration(milliseconds: 2));
        expect(model.state.phase, FeedbackPhase.ready);
        expect(model.state.metrics!.weightAssumed, isTrue);
      });
    });

    test('a given weight is not looked up', () async {
      repository.reports = {7: sampleReport(valid: 6, endedAt: _endedAt)};
      await FeedbackViewModel(
        match: _match(),
        repository: repository,
        weightKg: 70,
      ).load();
      expect(repository.fetchCount, 0);
    });

    test('a report in hand reads the profile weight on load, even with no '
        'kept battles', () async {
      repository.profile = const UserProfile(name: '우현', weightKg: 80);
      final model = FeedbackViewModel.fromReport(
        sampleReport(valid: 6, endedAt: _endedAt),
        phoneReports: phone,
        profiles: repository,
      );
      expect(model.state.metrics!.weightAssumed, isTrue);
      await model.load();
      expect(model.state.metrics!.weightKg, 80);
      expect(model.state.metrics!.liftedKg, closeTo(6 * 80 * 0.64, 1e-9));
    });

    test(
      'a report in hand with no weight anywhere does not change on load',
      () async {
        final model = FeedbackViewModel.fromReport(
          sampleReport(),
          profiles: repository,
        );
        var notified = 0;
        model.addListener(() => notified++);
        await model.load();
        expect(notified, 0);
        expect(repository.fetchCount, 1);
      },
    );

    test(
      'a report in hand without a phone store never changes on load',
      () async {
        final model = FeedbackViewModel.fromReport(sampleReport());
        var notified = 0;
        model.addListener(() => notified++);
        await model.load();
        expect(notified, 0);
        expect(model.state.metrics, isA<ReportMetrics>());
      },
    );
  });
}
