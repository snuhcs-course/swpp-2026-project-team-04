import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:gymrats_app/main.dart';
import 'package:gymrats_app/models/battle_result.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/form_report.dart';
import 'package:gymrats_app/models/match_record.dart';
import 'package:gymrats_app/models/matchup.dart';
import 'package:gymrats_app/models/rep_event.dart';
import 'package:gymrats_app/screens/feedback_screen.dart';
import 'package:gymrats_app/screens/history_screen.dart';
import 'package:gymrats_app/screens/result_screen.dart';
import 'package:gymrats_app/services/feedback/form_analyzer.dart';
import 'package:gymrats_app/services/feedback/form_report_store.dart';
import 'package:gymrats_app/services/feedback/form_summary.dart';
import 'package:gymrats_app/services/feedback/report_metrics.dart';
import 'package:gymrats_app/services/user/user_repository.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/feedback_viewmodel.dart';
import 'package:gymrats_app/widgets/coach_parts.dart';
import 'package:gymrats_app/widgets/report_figures.dart';
import 'package:gymrats_app/widgets/report_parts.dart';
import 'package:gymrats_app/widgets/report_charts.dart';
import 'package:gymrats_app/services/feedback/coach_script.dart';

import '../support/fakes.dart';
import '../widgets/feedback_test_reports.dart';

const _matchup = Matchup(
  exercise: ExerciseType.pushUp,
  playerName: '우현',
  opponent: Opponent(name: 'RepBot', isBot: true),
);

final _report = FormReport(
  endedAt: DateTime(2026, 10, 11, 9, 5),
  opponentName: 'RepBot',
  roundLength: const Duration(seconds: 30),
  reps: const [
    RepRecord(
      index: 1,
      valid: true,
      at: Duration(seconds: 4),
      maxDepth: 1.6,
      minElbowAngle: 147,
    ),
    RepRecord(
      index: 2,
      valid: false,
      at: Duration(seconds: 8),
      reason: RejectReason.kneesDown,
      maxDepth: 1.3,
    ),
  ],
  samples: [
    for (var i = 0; i < 30; i++)
      FormSample(
        at: Duration(milliseconds: i * 300),
        depth: (i % 10) / 6,
        leftElbow: 140,
        rightElbow: 168,
      ),
  ],
);

/// Routes the feedback screen like the app does, under [home].
Widget app(Widget home) => MaterialApp(
  theme: AppTheme.dark,
  home: home,
  onGenerateRoute: (settings) => switch (settings.name) {
    GymRatsApp.feedbackRoute => MaterialPageRoute<void>(
      builder: (_) => FeedbackScreen(report: settings.arguments! as FormReport),
    ),
    _ => null,
  },
);

/// Earlier battles of [exercise] with [valid] counted reps each, the latest
/// first, all before [feedbackReport]'s end.
List<FormReport> earlier(
  List<int> valid, {
  ExerciseType exercise = ExerciseType.pushUp,
}) => [
  for (final (i, n) in valid.indexed)
    feedbackReport(
      exercise: exercise,
      depths: List.filled(n, 1.2),
      repGap: 1,
      endedAt: DateTime(2026, 11, 14 - i, 9, 5),
    ),
];

void main() {
  void phone(WidgetTester tester, {double height = 915}) {
    tester.view.physicalSize = Size(412, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// The report of [report] as the view model makes it, with [kept] as the
  /// phone's earlier battles, on a screen tall enough for every part.
  Future<void> show(
    WidgetTester tester,
    FormReport report, {
    List<FormReport> kept = const [],
    double height = 4000,
  }) async {
    phone(tester, height: height);
    final state = FeedbackViewModel.fromReport(report).state;
    await tester.pumpWidget(
      app(
        FeedbackScreen(
          report: report,
          form: state.form,
          metrics: ReportMetrics.of(report),
          history: ReportHistory.of(report, kept),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> openDetail(WidgetTester tester) async {
    await tester.ensureVisible(find.text('자세 분석 자세히 보기'));
    await tester.tap(find.text('자세 분석 자세히 보기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('the post-game report (P14, D-3; drawn as A20 spec 3)', () {
    testWidgets('the date once in the ink head, the form score on its bar '
        'and the battle line', (tester) async {
      final report = feedbackReport(rejected: [RejectReason.kneesDown]);
      await show(tester, report);
      final score = ReportMetrics.of(report).score!;
      expect(find.text('REPORT'), findsOneWidget);
      // A20 spec 3.1: the body no longer repeats the date.
      expect(find.text('26.11.15(일) 09:05'), findsOneWidget);
      expect(
        tester.getRect(find.text('26.11.15(일) 09:05')).top,
        lessThan(tester.getRect(find.text('FORM SCORE')).top),
      );
      expect(find.text('$score'), findsWidgets);
      expect(find.bySemanticsLabel('자세 점수 $score점'), findsOneWidget);
      expect(
        tester
            .widget<FractionallySizedBox>(
              find.byKey(const ValueKey('report-score-fill')),
            )
            .widthFactor,
        closeTo(score / 100, 1e-9),
      );
      expect(find.text('푸시업 · vs AI 봇 · 고수 · 30초'), findsOneWidget);
      expect(find.text('인정 4 · 무효 1'), findsOneWidget);
    });

    testWidgets('without a form score: "—" and no bar', (tester) async {
      // A squat with no rep: no part measured (no arms in a squat).
      await show(
        tester,
        feedbackReport(exercise: ExerciseType.squat, depths: const []),
      );
      expect(find.text('—'), findsWidgets);
      expect(find.bySemanticsLabel('자세 점수 없음'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-score-fill')), findsNothing);
    });

    testWidgets('the section titles are Black Han Sans 22', (tester) async {
      await show(tester, feedbackReport(), kept: earlier([4]));
      for (final title in ['자세 분석', '운동 분석', '변화', '코치 한마디']) {
        final style = tester.widget<Text>(find.text(title)).style!;
        expect((style.fontFamily, style.fontSize), (AppFonts.headline, 22.0));
      }
    });

    testWidgets('without earlier battles: no legend, mean marks, changes or '
        'chips; 변화 says 비교 기록 없음', (tester) async {
      await show(tester, feedbackReport());
      expect(find.text('최근 평균과 비교'), findsNothing);
      expect(find.byType(ReportAxisLegend), findsNothing);
      expect(find.byKey(const ValueKey('report-axis-mean')), findsNothing);
      expect(find.byType(ReportDeltaChip), findsNothing);
      expect(find.bySemanticsLabel('개인 최고 갱신'), findsNothing);
      expect(find.text('비교 기록 없음'), findsOneWidget);
      expect(find.text('근지구력 지수'), findsNothing);
    });

    testWidgets('운동 분석: counted reps, calories and lifted weight with '
        'their units and changes; the body weight sentence once under the '
        'cards, inside the section; no endurance index', (tester) async {
      final report = feedbackReport(depths: List.filled(6, 1.2));
      final kept = earlier([4, 4]);
      await show(tester, report, kept: kept);
      final metrics = ReportMetrics.of(report);
      final history = ReportHistory.of(report, kept);
      expect(find.text('최근 평균과 비교'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^인정 횟수 6회, 최근 평균보다 \+2회$')),
        findsOneWidget,
      );
      final kcal = metrics.kcal.toStringAsFixed(1);
      final kcalChange = reportSigned(
        metrics.kcal - history.meanKcal!,
        decimals: 1,
        unit: ' kcal',
      );
      expect(
        find.bySemanticsLabel('예상 소모 칼로리 ${kcal}kcal, 최근 평균보다 $kcalChange'),
        findsOneWidget,
      );
      final kg = (6 * 65 * 0.64).round();
      expect(
        find.bySemanticsLabel(RegExp('^들어 올린 무게 ${kg}kg, 최근 평균보다 \\+')),
        findsOneWidget,
      );
      for (final chip in ['+2회', kcalChange]) {
        expect(find.text(chip), findsOneWidget);
      }
      expect(find.textContaining(' kg'), findsWidgets);
      // Both are estimates on the default weight, said once under the
      // cards (A18 spec 12.4).
      const sentence = '체중이 입력되지 않아 65 kg으로 추정했어요';
      expect(find.text(sentence), findsOneWidget);
      expect(find.textContaining('kg 기준'), findsNothing);
      final section = find.byWidgetPredicate(
        (w) => '${w.runtimeType}' == '_ExerciseSection',
      );
      final cards = tester.getRect(
        find.descendant(of: section, matching: find.byType(ReportTileRow)),
      );
      final line = tester.getRect(find.text(sentence));
      expect(line.top, greaterThan(cards.bottom));
      expect(line.left, cards.left);
      expect(
        find.descendant(of: section, matching: find.text(sentence)),
        findsOneWidget,
      );
      expect(find.text('근지구력 지수'), findsNothing);
      expect(find.text('평균 이하'), findsNothing);
    });

    testWidgets('자세 분석 with earlier battles: a row per part, no tabs and no '
        'pentagon; the legend, a mean mark and the change on each part '
        'measured both times', (tester) async {
      final report = feedbackReport(depths: List.filled(6, 1.2));
      final kept = earlier([4, 5, 6]);
      await show(tester, report, kept: kept);
      expect(
        find.byType(ReportAxisRow),
        findsNWidgets(ReportAxis.values.length),
      );
      expect(find.text('이번 경기'), findsOneWidget); // the legend's only
      expect(find.text('최근 5경기 평균'), findsOneWidget);
      final metrics = ReportMetrics.of(report);
      final history = ReportHistory.of(report, kept);
      final both = [
        for (final axis in ReportAxis.values)
          if (history.axisChange(metrics, axis) != null) axis,
      ];
      expect(both, isNotEmpty);
      expect(
        find.byKey(const ValueKey('report-axis-mean')),
        findsNWidgets(both.length),
      );
      for (final axis in both) {
        final change = history.axisChange(metrics, axis)!;
        expect(
          find.bySemanticsLabel(
            ReportAxisRow.wordsOf(
              axis.label,
              metrics.statusOf(axis)!.label,
              change,
            ),
          ),
          findsOneWidget,
          reason: axis.label,
        );
      }
    });

    testWidgets("each part's pill says 우수 · 표준 · 부족; a squat has no 좌우 "
        '균형 row and no part is 템포 (12/2, the user)', (tester) async {
      final report = feedbackReport(
        exercise: ExerciseType.squat,
        depths: const [0.95, 0.95, 0.95, 0.95],
      );
      await show(tester, report);
      for (final name in ['깊이', '정확도', '후반 유지력']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.byType(ReportAxisRow), findsNWidgets(3));
      expect(find.text('좌우 균형'), findsNothing);
      expect(find.text('템포'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^좌우 균형')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^템포')), findsNothing);
      // Every part a squat has was measured: nothing hatched.
      expect(find.text('측정 안 됨'), findsNothing);
      expect(find.byKey(const ValueKey('report-axis-hatch')), findsNothing);
      expect(find.text('우수'), findsWidgets);
    });

    testWidgets('a push-up whose arms were not seen: 좌우 균형 stays, 측정 안 됨 '
        'on a hatched bar', (tester) async {
      final report = feedbackReport(leftElbow: null, rightElbow: null);
      expect(
        FeedbackViewModel.fromReport(report).state.form!.armBalance,
        ArmBalance.unknown,
      );
      await show(tester, report);
      expect(find.byType(ReportAxisRow), findsNWidgets(4));
      expect(find.text('측정 안 됨'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-axis-hatch')), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('좌우 균형')).style!.color,
        AppColors.inactive,
      );
      expect(find.bySemanticsLabel('좌우 균형 측정 안 됨'), findsOneWidget);
      expect(find.text('템포'), findsNothing);
    });

    testWidgets('이번 경기 유형 is its own section: the pace, its icon and the '
        'first and last thirds in 회', (tester) async {
      // Reps at 2, 4, ..., 12 s: four in the first third, none in the last.
      await show(tester, feedbackReport(depths: List.filled(6, 1.2)));
      expect(find.text('초반 집중형'), findsOneWidget);
      expect(find.byIcon(ReportIcons.falling), findsOneWidget);
      expect(find.text('처음 10초'), findsOneWidget);
      expect(find.text('마지막 10초'), findsOneWidget);
      expect(
        find.bySemanticsLabel('이번 경기 유형 초반 집중형, 처음 10초 4회, 마지막 10초 0회'),
        findsOneWidget,
      );
    });

    for (final (late, icon) in [
      (true, ReportIcons.rising),
      (false, ReportIcons.flat),
    ]) {
      testWidgets('the pace icon: ${late ? 'late' : 'steady'}', (tester) async {
        await show(
          tester,
          feedbackReport(
            // Late: reps at 2, 11, 20 and 29 s, one in the first third and
            // two in the last. Steady: 2, 12 and 22 s, one in each.
            depths: List.filled(late ? 4 : 3, 1.2),
            repGap: late ? 9 : 10,
          ),
        );
        expect(find.byIcon(icon), findsOneWidget);
      });
    }

    testWidgets('highlights as badge cards: each kind its icon, the next goal '
        'grey, at one width', (tester) async {
      await show(
        tester,
        feedbackReport(depths: List.filled(6, 1.2)),
        kept: earlier([4, 7]),
      );
      expect(find.text('이번 경기 성과'), findsOneWidget);
      for (final (line, icon) in [
        ('첫 10초 무효 없이 4회', ReportIcons.target),
        ('최근 평균보다 1회 더', ReportIcons.rising),
        ('개인 최고까지 2회', ReportIcons.trophy),
      ]) {
        final card = find.byWidgetPredicate(
          (w) => w is ReportBadgeCard && w.text == line,
        );
        expect(
          find.descendant(of: card, matching: find.byIcon(icon)),
          findsOneWidget,
          reason: line,
        );
      }
      final next = tester.widget<ReportBadgeCard>(
        find.byWidgetPredicate(
          (w) => w is ReportBadgeCard && w.text == '개인 최고까지 2회',
        ),
      );
      expect(next.achieved, isFalse);
      final widths = {
        for (final e in find.byType(ReportBadgeCard).evaluate())
          tester.getSize(find.byElementPredicate((x) => x == e)).width,
      };
      expect(widths, hasLength(1));
    });

    testWidgets('변화: the chart, then the table with the dates, the form '
        'scores and the round lengths in their units, this battle last', (
      tester,
    ) async {
      await show(
        tester,
        feedbackReport(depths: List.filled(6, 1.2)),
        kept: earlier([4, 5]),
      );
      expect(find.text('최근 3경기 · 인정 횟수'), findsOneWidget);
      expect(find.bySemanticsLabel('최근 3경기 인정 횟수: 5, 4, 6'), findsOneWidget);
      final chart = tester.widget<ReportTrendChart>(
        find.byType(ReportTrendChart),
      );
      expect(chart.values, [5, 4, 6]);
      expect(chart.labels, ['11.13', '11.14', '이번']);
      expect(chart.unit, '회');
      // The head row took the old bottom row of dates.
      expect(find.text('항목'), findsOneWidget);
      expect(find.text('11.13'), findsOneWidget);
      expect(find.text('11.14'), findsOneWidget);
      expect(find.text('이번'), findsOneWidget);
      expect(find.text('날짜'), findsNothing);
      expect(find.text('경기 시간'), findsOneWidget);
      expect(find.text('30초'), findsNWidgets(3));
      expect(
        find.descendant(
          of: find.byType(ReportTrendTable),
          matching: find.textContaining(RegExp(r'^\d+점$')),
        ),
        findsNWidgets(3),
      );
      expect(
        tester.getRect(find.text('항목')).top,
        greaterThan(tester.getRect(find.byType(ReportTrendChart)).bottom),
      );
    });

    testWidgets('the coach line is how to fix the first issue', (tester) async {
      final report = feedbackReport(
        rejected: [RejectReason.kneesDown, RejectReason.kneesDown],
      );
      await show(tester, report);
      final form = FeedbackViewModel.fromReport(report).state.form!;
      final issue = form.findings.firstWhere(
        (f) => f.kind == FindingKind.issue,
      );
      expect(find.text('코치 한마디'), findsOneWidget);
      // A20 spec 3.7: the issue named, then how to fix it, as the coach
      // says it in 반말 (phone check 12/3).
      final said = tester
          .widget<CoachMarkedText>(find.byType(CoachMarkedText))
          .pieces
          .map((p) => p.text)
          .join();
      expect(said, contains('‘${issue.title}’'));
      expect(
        said,
        endsWith(CoachFix.of(issue, report.exercise, CoachVoice.of('mouse'))!),
      );
      expect(said, endsWith('발끝으로 버티고, 힘들면 횟수를 줄여라찍!'));
    });

    testWidgets("the coach is the played character's face and voice; a "
        'report that kept none talks as GYM마우스', (tester) async {
      await show(
        tester,
        FormReport.fromJson(
          feedbackReport().toJson()..['characterId'] = 'seal',
        ),
      );
      var bubble = tester.widget<ReportCoachBubble>(
        find.byType(ReportCoachBubble),
      );
      expect((bubble.characterId, bubble.name), ('seal', '물렁범'));
      await show(tester, feedbackReport());
      bubble = tester.widget<ReportCoachBubble>(find.byType(ReportCoachBubble));
      expect(bubble.characterId, 'mouse');
      expect(bubble.name, CoachVoice.of('mouse').name);
      expect(bubble.pieces.map((p) => p.text).join(), contains('찍!'));
    });

    testWidgets("opened with only a report, it reads the kept battles from the "
        "app's store for the comparison", (tester) async {
      phone(tester, height: 4000);
      // Both played by account 7: since A10 a report is compared only with
      // its own account's battles.
      FormReport mine(FormReport r) =>
          FormReport.fromJson(r.toJson()..['accountId'] = 7);
      final store = InMemoryFormReportStore();
      for (final r in earlier([4])) {
        await store.save(mine(r));
      }
      await tester.pumpWidget(
        Provider<FormReportStore>.value(
          value: store,
          child: app(
            FeedbackScreen(
              report: mine(feedbackReport(depths: List.filled(6, 1.2))),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('최근 평균과 비교'), findsOneWidget);
      // 6 counted reps against the kept battle's 4.
      expect(find.text('+2회'), findsOneWidget);
    });

    testWidgets('opened with only a report and no store, it still shows the '
        'report', (tester) async {
      phone(tester, height: 4000);
      await tester.pumpWidget(app(FeedbackScreen(report: _report)));
      await tester.pump();
      expect(find.text('FORM SCORE'), findsOneWidget);
      expect(find.text('최근 평균과 비교'), findsNothing);
    });
  });

  group('the report reads honestly (P14 review)', () {
    testWidgets('a part above and one below the recent mean show ▲ and ▼ '
        'with the points, without a tab to tap', (tester) async {
      // Before: every rep deep (depth 1.0) but 2 of 6 rejected (accuracy
      // 0.67). Now: 4 of 4 counted (1.0) at good depth only (0.67).
      final before = feedbackReport(
        depths: List.filled(4, 2.0),
        rejected: [RejectReason.kneesDown, RejectReason.kneesDown],
        endedAt: DateTime(2026, 11, 14, 9, 5),
      );
      await show(tester, feedbackReport(), kept: [before]);
      expect(find.text('▲ 33'), findsOneWidget);
      expect(find.text('▼ 33'), findsOneWidget);
      expect(find.text('평균'), findsWidgets);
      expect(ReportAxisRow.changeText(0), '평균');
    });

    testWidgets('a part not measured is a hatched bar with no fill, not a bar '
        'at 0', (tester) async {
      // A push-up whose arms were not seen (a squat has no 좌우 균형 row
      // since 12/2).
      await show(
        tester,
        feedbackReport(depths: const [1.2], leftElbow: null, rightElbow: null),
      );
      final row = find.ancestor(
        of: find.text('좌우 균형'),
        matching: find.byType(ReportAxisRow),
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byKey(const ValueKey('report-axis-hatch')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byKey(const ValueKey('report-axis-fill')),
        ),
        findsNothing,
      );
    });

    testWidgets('a round cut short by a KO names its own thirds', (
      tester,
    ) async {
      await show(
        tester,
        feedbackReport(
          depths: List.filled(6, 1.2),
          round: const Duration(seconds: 17),
        ),
      );
      // Reps at 2, 4, ..., 12 s: two before 5.7 s, one after 11.3 s; the
      // thirds are 6, 5 and 6 s long.
      expect(
        find.bySemanticsLabel(RegExp(r'처음 6초 2회, 마지막 6초 1회$')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('첫 6초 무효 없이 2회'), findsOneWidget);
      expect(find.textContaining('17초'), findsWidgets);
      await openDetail(tester);
      // 6, 5 and 6 s parts: not all "6초".
      expect(find.text('구간별 횟수'), findsOneWidget);
      expect(find.text('6초 구간'), findsNothing);
      expect(find.text('6–11초'), findsOneWidget);
    });

    testWidgets('the way into the detail is an ink button, announced as one', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await show(tester, feedbackReport());
      expect(
        tester.widget<ReportWideButton>(find.byType(ReportWideButton)).tone,
        ReportButtonTone.ink,
      );
      expect(
        tester.getSemantics(find.text('자세 분석 자세히 보기')),
        matchesSemantics(
          label: '자세 분석 자세히 보기',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      semantics.dispose();
    });
  });

  testWidgets('with a body weight, the estimates use it and say so', (
    tester,
  ) async {
    phone(tester, height: 4000);
    final report = feedbackReport(depths: List.filled(6, 1.2));
    await tester.pumpWidget(
      app(
        FeedbackScreen(
          report: report,
          form: FeedbackViewModel.fromReport(report).state.form,
          metrics: ReportMetrics.of(report, weightKg: 80),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('입력한 체중 80 kg으로 계산했어요'), findsOneWidget);
    expect(find.textContaining('추정했어요'), findsNothing);
    expect(find.textContaining('kg 기준'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('^들어 올린 무게 ${(6 * 80 * 0.64).round()}kg')),
      findsOneWidget,
    );
  });

  testWidgets('an entered weight with a decimal is named as entered, as the '
      'hold report and the archive name it (2026-11-30)', (tester) async {
    phone(tester, height: 4000);
    final report = feedbackReport(depths: List.filled(6, 1.2));
    await tester.pumpWidget(
      app(
        FeedbackScreen(
          report: report,
          form: FeedbackViewModel.fromReport(report).state.form,
          metrics: ReportMetrics.of(report, weightKg: 72.5),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('입력한 체중 72.5 kg으로 계산했어요'), findsOneWidget);
    expect(find.text('입력한 체중 73 kg으로 계산했어요'), findsNothing);
  });

  group('자세 분석 자세히 보기 (D-3 detail)', () {
    testWidgets('opens from the report and goes back', (tester) async {
      await show(tester, feedbackReport());
      await openDetail(tester);
      expect(find.byType(FeedbackDetailScreen), findsOneWidget);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(FeedbackDetailScreen), findsNothing);
      expect(find.text('FORM SCORE'), findsOneWidget);
    });

    testWidgets('an issue shows its side-view example, without the front-view '
        'stick figure of the moment or a how-to line', (tester) async {
      const pose = FormPose(
        at: Duration(seconds: 3),
        points: {
          'leftShoulder': FormPoint(-0.5, 0),
          'rightShoulder': FormPoint(0.5, 0),
          'leftElbow': FormPoint(-1.5, 0.3),
          'nose': FormPoint(0, -0.4),
        },
      );
      final report = FormReport(
        endedAt: DateTime(2026, 10, 11, 9, 5),
        opponentName: 'RepBot',
        roundLength: const Duration(seconds: 60),
        reps: const [],
        samples: [
          for (var i = 0; i < 12; i++)
            FormSample(
              at: Duration(milliseconds: i * 100),
              depth: 1.2,
              leftSpread: 1.2,
            ),
        ],
        leftFlarePose: pose,
      );
      await show(tester, report);
      await openDetail(tester);
      expect(find.text('고칠 점'), findsOneWidget);
      expect(find.text('팔꿈치 벌어짐'), findsOneWidget);
      // The phone check (2026-11-26) found the front-view figure beside the
      // side-view example only repeated it: the report keeps the pose, the
      // screen no longer draws it.
      expect(find.bySemanticsLabel(RegExp('순간의 자세 그림')), findsNothing);
      expect(find.text('예시 동작 · 누르면 멈춤'), findsOneWidget);
      expect(find.textContaining('→ '), findsNothing);
      expect(find.textContaining('이렇게 해 보세요'), findsNothing);
    });

    testWidgets('무효 사유 counts each reason; the parts as rows, turned-down '
        'reps in amber after the counted; no rep table', (tester) async {
      await show(
        tester,
        feedbackReport(
          rejected: [
            RejectReason.insufficientDepth,
            RejectReason.insufficientDepth,
            RejectReason.kneesDown,
          ],
        ),
      );
      await openDetail(tester);
      expect(find.text('무효 사유'), findsOneWidget);
      expect(find.text('7회 중 3회'), findsOneWidget);
      expect(find.text('가슴을 더 내려요'), findsOneWidget);
      expect(find.text('2회'), findsOneWidget);
      expect(find.text('무릎을 바닥에서 떼요'), findsOneWidget);
      expect(find.text('10초 구간'), findsOneWidget);
      // Counted at 2-8 s, rejected at 10, 12 and 14 s.
      expect(
        find.bySemanticsLabel(
          '0–10초 인정 4회 무효 0회, 10–20초 인정 0회 무효 3회, 20–30초 인정 0회 무효 0회',
        ),
        findsOneWidget,
      );
      double width(String key) =>
          tester.getSize(find.byKey(ValueKey(key))).width;
      expect(width('report-split-valid-0'), greaterThan(0));
      expect(width('report-split-invalid-0'), 0);
      expect(width('report-split-valid-1'), 0);
      expect(width('report-split-invalid-1'), greaterThan(0));
      // The busiest part fills 1/1.1 of its bar.
      final track = tester.getSize(
        find.byKey(const ValueKey('report-split-track-0')),
      );
      expect(width('report-split-valid-0'), closeTo(track.width / 1.1, 0.5));
      expect(find.text('무효 3회'), findsOneWidget);
      expect(find.text('횟수별 기록'), findsNothing);
    });

    testWidgets('잘한 점 as cards: a check disc, the title and the line behind '
        'it', (tester) async {
      await show(tester, feedbackReport(depths: List.filled(6, 1.2)));
      await openDetail(tester);
      final form = FeedbackViewModel.fromReport(
        feedbackReport(depths: List.filled(6, 1.2)),
      ).state.form!;
      expect(form.goods, isNotEmpty);
      for (final good in form.goods) {
        expect(find.text(good.title), findsOneWidget);
        // Shown with whole words per line (keep-all).
        expect(
          find.text(CoachMarkedText.keepWords(good.detail)),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('${good.title}, ${good.detail}'),
          findsOneWidget,
        );
      }
      expect(
        tester.widget<Text>(find.text('잘한 점')).style!.fontFamily,
        AppFonts.headline,
      );
    });

    testWidgets('a push-up: 깊이 per shoulder width as a bar per rep, its mean '
        'and the deepest counted rep; too few reps for the elbows: the note', (
      tester,
    ) async {
      await show(tester, _report);
      await openDetail(tester);
      expect(find.text('깊이'), findsWidgets);
      expect(find.text('어깨 너비 = 1'), findsOneWidget);
      final chart = tester.widget<ReportDepthChart>(
        find.byType(ReportDepthChart),
      );
      expect(chart.depths, [for (final r in _report.reps) r.maxDepth]);
      expect(chart.counted, [for (final r in _report.reps) r.valid]);
      expect(find.text('가로: 몇 번째 회'), findsOneWidget);
      expect(
        find.text('가장 깊게 1.60배 (1회째)', findRichText: true),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(find.text('팔꿈치 각도'), 300);
      expect(find.byType(LineChart), findsNothing);
      expect(find.text('실선 왼팔 · 점선 오른팔'), findsNothing);
      expect(find.text('이 구간은 카메라에 잡히지 않았어요.'), findsOneWidget);
    });

    testWidgets('a squat is titled 앉은 깊이 and shows its hip angle as the '
        'figure, no elbow section', (tester) async {
      await show(tester, issue58Squat());
      await openDetail(tester);
      expect(find.text('앉은 깊이'), findsOneWidget);
      expect(find.text('허벅지 길이 = 1'), findsOneWidget);
      // The analyzer's verdict stays under the chart.
      expect(find.text('후반으로 갈수록 깊이가 줄었어요.'), findsOneWidget);
      expect(find.textContaining('회색 점선은'), findsNothing);
      await tester.scrollUntilVisible(find.text('엉덩이 각도'), 300);
      expect(find.text('팔꿈치 각도'), findsNothing);
      expect(find.byType(ReportHipFigure), findsOneWidget);
      // Every sample holds 150°: four reps alike.
      expect(find.text('4회 모두 비슷한 각도로 앉았어요'), findsOneWidget);
      expect(find.text('150°'), findsNWidgets(3));
      expect(find.text('점선: 가장 깊게 · 가장 얕게 앉은 회'), findsOneWidget);
      expect(
        find.text(
          CoachMarkedText.keepWords(
            '상체와 허벅지 사이 각도예요. 서 있으면 180°에 가깝고, 앉을수록 작아져요.',
          ),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('끊긴 곳은'), findsNothing);
      expect(
        find.bySemanticsLabel(
          '엉덩이 각도, 4회 모두 비슷한 각도로 앉았어요, 가장 깊게 150도, 평균 150도, '
          '가장 얕게 150도',
        ),
        findsOneWidget,
      );
    });

    testWidgets('reps with a depth but no samples over time still get their '
        'bars: each comes from the rep itself (#59)', (tester) async {
      await show(tester, feedbackReport(depthSamples: false));
      await openDetail(tester);
      expect(find.byType(ReportDepthChart), findsOneWidget);
      expect(find.textContaining('시간별 깊이는 저장되지 않았어요.'), findsNothing);
    });

    testWidgets('hip angles that differ by more than 30°: "회마다 앉은 각도가 '
        '달랐어요"', (tester) async {
      await show(
        tester,
        feedbackReport(
          exercise: ExerciseType.squat,
          hipAngle: null,
          extraSamples: [
            for (final (at, angle) in [(1.5, 60.0), (3.5, 80.0), (5.5, 95.0)])
              FormSample(
                at: Duration(milliseconds: (at * 1000).round()),
                hipAngle: angle,
              ),
          ],
          depths: const [1.0, 1.0, 1.0],
        ),
      );
      await openDetail(tester);
      await tester.scrollUntilVisible(find.text('엉덩이 각도'), 300);
      expect(find.text('회마다 앉은 각도가 달랐어요'), findsOneWidget);
      expect(find.text('60°'), findsOneWidget);
      expect(find.text('78°'), findsOneWidget);
      expect(find.text('95°'), findsOneWidget);
    });

    for (final (left, right, sentence) in [
      (100.0, 104.0, '좌우 각도가 비슷해요'),
      (90.0, 120.0, '왼팔이 더 굽혀졌어요'),
      (120.0, 90.0, '오른팔이 더 굽혀졌어요'),
    ]) {
      testWidgets('the elbow line: each arm\'s mean and "$sentence"', (
        tester,
      ) async {
        await show(tester, feedbackReport(leftElbow: left, rightElbow: right));
        await openDetail(tester);
        await tester.scrollUntilVisible(find.text('팔꿈치 각도'), 300);
        expect(find.byType(ReportElbowFigure), findsOneWidget);
        expect(find.text(sentence), findsOneWidget);
        expect(
          find.text(
            '왼팔 평균 ${left.round()}°   |   오른팔 평균 ${right.round()}°',
            findRichText: true,
          ),
          findsOneWidget,
        );
        expect(find.text('4회 모두 비슷하게 굽혔어요'), findsOneWidget);
        expect(find.text('점선: 가장 깊게 · 가장 얕게 굽힌 회'), findsOneWidget);
        expect(
          find.text(
            CoachMarkedText.keepWords(
              '위팔과 아래팔 사이 각도예요. 팔을 쭉 펴면 180°에 가깝고, 깊이 내려갈수록 작아져요.',
            ),
          ),
          findsOneWidget,
        );
        final mean = ((left + right) / 2).round();
        expect(
          find.bySemanticsLabel(
            '팔꿈치 각도, 4회 모두 비슷하게 굽혔어요, 가장 깊게 $mean도, 평균 $mean도, '
            '가장 얕게 $mean도, 왼팔 평균 ${left.round()}도, '
            '오른팔 평균 ${right.round()}도, $sentence',
          ),
          findsOneWidget,
        );
        expect(find.byType(LineChart), findsNothing);
        expect(find.text('실선 왼팔 · 점선 오른팔'), findsNothing);
      });
    }

    testWidgets('elbow angles that differ by more than 30°: "회마다 굽힌 각도가 '
        '달랐어요"', (tester) async {
      await show(
        tester,
        feedbackReport(
          leftElbow: null,
          rightElbow: null,
          extraSamples: [
            for (final (at, angle) in [(1.5, 60.0), (3.5, 80.0), (5.5, 95.0)])
              FormSample(
                at: Duration(milliseconds: (at * 1000).round()),
                leftElbow: angle,
                rightElbow: angle,
              ),
          ],
          depths: const [1.2, 1.2, 1.2],
        ),
      );
      await openDetail(tester);
      await tester.scrollUntilVisible(find.text('팔꿈치 각도'), 300);
      expect(find.text('회마다 굽힌 각도가 달랐어요'), findsOneWidget);
      expect(find.text('3회 모두 비슷하게 굽혔어요'), findsNothing);
      expect(find.text('60°'), findsOneWidget);
      expect(find.text('78°'), findsOneWidget);
      expect(find.text('95°'), findsOneWidget);
    });

    testWidgets("the left-right sentence is left out when the arms' shown "
        'means disagree with it (PR #133 review)', (tester) async {
      // Over the whole round the left arm bends more (the right sits at
      // 120°), but at each rep's bottom the right dips to 60°: the means
      // beside the sentence say the right bent more.
      final report = feedbackReport(
        leftElbow: 90,
        rightElbow: 120,
        extraSamples: [
          for (final at in [1.9, 3.9, 5.9, 7.9])
            FormSample(
              at: Duration(milliseconds: (at * 1000).round()),
              depth: 1.0,
              leftElbow: 90,
              rightElbow: 60,
            ),
        ],
      );
      final form = FeedbackViewModel.fromReport(report).state.form!;
      expect(form.armBalance, ArmBalance.leftDeeper);
      expect(
        (form.elbowRange!.leftMean, form.elbowRange!.rightMean),
        (90.0, 60.0),
      );
      expect(form.elbowVerdict, ArmBalance.unknown);
      await show(tester, report);
      await openDetail(tester);
      await tester.scrollUntilVisible(find.text('팔꿈치 각도'), 300);
      expect(
        find.text('왼팔 평균 90°   |   오른팔 평균 60°', findRichText: true),
        findsOneWidget,
      );
      for (final words in ['좌우 각도가 비슷해요', '왼팔이 더 굽혀졌어요', '오른팔이 더 굽혀졌어요']) {
        expect(find.text(words), findsNothing);
      }
      expect(find.bySemanticsLabel(RegExp('오른팔 평균 60도\$')), findsOneWidget);
    });

    testWidgets('one arm seen: its mean, the other "—", and no left-right '
        'verdict when the analyzer cannot tell', (tester) async {
      await show(tester, feedbackReport(leftElbow: 100, rightElbow: null));
      await openDetail(tester);
      await tester.scrollUntilVisible(find.text('팔꿈치 각도'), 300);
      expect(
        find.text('왼팔 평균 100°   |   오른팔 평균 —', findRichText: true),
        findsOneWidget,
      );
      for (final words in ['좌우 각도가 비슷해요', '왼팔이 더 굽혀졌어요', '오른팔이 더 굽혀졌어요']) {
        expect(find.text(words), findsNothing);
      }
    });

    testWidgets('nothing judged and nothing seen: the notes say so', (
      tester,
    ) async {
      final empty = FormReport(
        endedAt: _report.endedAt,
        opponentName: 'RepBot',
        roundLength: const Duration(seconds: 60),
        reps: const [],
        samples: const [],
      );
      await show(tester, empty);
      expect(find.text('—'), findsWidgets);
      await openDetail(tester);
      expect(find.byType(ReportDepthChart), findsNothing);
      expect(find.text('이 구간은 카메라에 잡히지 않았어요.'), findsNWidgets(2));
      expect(find.text('무효 사유'), findsNothing);
    });
  });

  for (final (exercise, scale, width) in [
    (ExerciseType.pushUp, 1.3, 360.0),
    (ExerciseType.pushUp, 2.0, 360.0),
    (ExerciseType.squat, 1.3, 360.0),
    (ExerciseType.squat, 2.0, 360.0),
    (ExerciseType.pushUp, 1.3, 320.0),
    (ExerciseType.squat, 1.3, 320.0),
  ]) {
    testWidgets('${exercise.name} at ${scale}x text on a ${width.round()} x '
        '780 phone: nothing overflows on the report or the detail', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 780);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final report = feedbackReport(
        exercise: exercise,
        rejected: [RejectReason.insufficientDepth],
        endedAt: DateTime(2026, 12, 31, 23, 59),
      );
      final kept = earlier([3, 5], exercise: exercise);
      await tester.pumpWidget(
        app(
          FeedbackScreen(
            report: report,
            form: FeedbackViewModel.fromReport(report).state.form,
            metrics: ReportMetrics.of(report),
            history: ReportHistory.of(report, kept),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.scrollUntilVisible(
        find.text('자세 분석 자세히 보기'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('자세 분석 자세히 보기'));
      await tester.pump();
      await tester.tap(find.text('자세 분석 자세히 보기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.scrollUntilVisible(
        find.text(exercise == ExerciseType.squat ? '엉덩이 각도' : '팔꿈치 각도'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the result screen opens the feedback and comes back', (
    tester,
  ) async {
    phone(tester);
    final result = BattleResult(
      matchup: _matchup,
      myReps: 1,
      myInvalidReps: 1,
      opponentReps: 0,
      endedAt: _report.endedAt,
      form: _report,
    );
    await tester.pumpWidget(app(ResultScreen(result: result)));
    await tester.tap(find.text('상세 리포트 보기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FeedbackScreen), findsOneWidget);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('승리'), findsOneWidget);
  });

  testWidgets('a result without a form report has no feedback button', (
    tester,
  ) async {
    phone(tester);
    final result = BattleResult(
      matchup: _matchup,
      myReps: 1,
      myInvalidReps: 0,
      opponentReps: 0,
      endedAt: _report.endedAt,
    );
    await tester.pumpWidget(app(ResultScreen(result: result)));
    expect(find.text('자세 피드백 보기'), findsNothing);
  });

  // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
  // Home no longer lists the phone's latest report on its own: each of its
  // recent battles carries its feedback (task: match history with feedback).
  // Updated for the game lobby (W1): home lists no battles now; they are in
  // 기록보관소, the /history page.
  testWidgets('a battle in 기록보관소 opens the same feedback screen', (
    tester,
  ) async {
    phone(tester);
    final repository = FakeUserRepository()
      ..historyPages = [
        [
          MatchRecord(
            id: 5,
            exercise: ExerciseType.pushUp,
            opponentName: 'RepBot',
            myReps: 1,
            opponentReps: 0,
            playedAt: _report.endedAt,
            feedbackSummary: summarizeForm(_report),
          ),
        ],
      ]
      ..reports = {5: _report};
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<UserRepository>.value(value: repository),
          Provider<FormReportStore>.value(value: InMemoryFormReportStore()),
        ],
        // What the /history route opens.
        child: app(const HistoryScreen()),
      ),
    );
    await tester.pumpAndSettle();
    // The archive opens on its 전체 tab; the battles are under 경기 (P13).
    await tester.tap(find.widgetWithText(Tab, '경기'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('vs RepBot'));
    await tester.pumpAndSettle();
    // Since W5 (team decision 2026-11-08) the row opens the battle's report;
    // its 상세 리포트 보기 opens the feedback.
    expect(find.byType(ResultScreen), findsOneWidget);
    await tester.ensureVisible(find.text('상세 리포트 보기'));
    await tester.tap(find.text('상세 리포트 보기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(FeedbackScreen), findsOneWidget);
    expect(
      tester.widget<FeedbackScreen>(find.byType(FeedbackScreen)).report,
      same(_report),
    );
  });
}
