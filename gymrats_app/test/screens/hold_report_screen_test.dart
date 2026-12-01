import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/arcade_stage.dart';
import 'package:gymrats_app/models/hold_record.dart';
import 'package:gymrats_app/screens/hold_report_screen.dart';
import 'package:gymrats_app/services/feedback/hold_record_store.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:gymrats_app/widgets/report_parts.dart';
import 'package:gymrats_app/widgets/report_charts.dart';
import 'package:gymrats_app/services/user/character_store.dart';
import 'package:gymrats_app/viewmodels/character_viewmodel.dart';

import '../models/hold_record_test.dart' show holdRecord;
import '../widgets/battle_test_support.dart';

HoldRecord _earlier(int day, int heldMs) => holdRecord(
  endedAt: DateTime(2026, 11, day, 9),
  heldMs: heldMs,
  elapsedMs: heldMs,
  warnings: const [],
  pauses: const [],
  endedByWarnings: false,
);

void main() {
  setUpAll(loadBattleFonts);

  final record = holdRecord();

  Future<void> open(
    WidgetTester tester, {
    HoldRecordStore? store,
    double? weightKg,
    Size size = const Size(412, 915),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => HoldReportScreen(
                    record: record,
                    store: store,
                    weightKg: weightKg,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  final vertical = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  );

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 200, scrollable: vertical.first);

  group('the hold report (P13, design H-A)', () {
    testWidgets('REPORT and the date once on ink, the hold score on its bar, '
        'the pose, floor and stars', (tester) async {
      await open(tester);
      final score = (100 * 0.7 * 24.6 / 26.7).round();
      expect(find.text('REPORT'), findsOneWidget);
      expect(find.text('26.11.26(목) 21:10'), findsOneWidget);
      expect(find.text('HOLD SCORE'), findsOneWidget);
      expect(find.bySemanticsLabel('유지 점수 $score점'), findsOneWidget);
      expect(
        tester
            .widget<FractionallySizedBox>(
              find.byKey(const ValueKey('report-score-fill')),
            )
            .widthFactor,
        closeTo(score / 100, 1e-9),
      );
      expect(find.text('STAGE 3 · 하이 플랭크 · 별 2/3'), findsOneWidget);
      // No earlier hold: no change chip on the score.
      expect(find.bySemanticsLabel(RegExp('^최근 평균보다')), findsNothing);
      // The section titles are the reports' Black Han Sans 22, not 운동일지's.
      final title = tester.widget<Text>(find.text('자세 분석')).style!;
      expect((title.fontFamily, title.fontSize), (AppFonts.headline, 22.0));
    });

    testWidgets('자세 분석: the time line, the cards with their grade pills and '
        'the most frequent warning', (tester) async {
      await open(tester);
      expect(find.text('경고 2 · 멈춤 2.1초'), findsOneWidget);
      expect(find.bySemanticsLabel(HoldTimeline.words(record)), findsOneWidget);
      expect(find.bySemanticsLabel('유지율 92%, 우수'), findsOneWidget);
      expect(find.bySemanticsLabel('경고 2회, 부족'), findsOneWidget);
      expect(find.bySemanticsLabel('목표 달성 24.6/30초, 표준'), findsOneWidget);
      for (final grade in ['우수', '부족', '표준']) {
        expect(find.text(grade), findsOneWidget);
      }
      expect(find.text('가장 많이 받은 경고'), findsOneWidget);
      expect(find.text('무릎 떼요'), findsOneWidget);
      expect(find.text('이번 기록'), findsOneWidget);
      expect(find.text('버틴 시간'), findsWidgets);
      expect(find.text('경고로 멈춤'), findsOneWidget);
      expect(find.text('별 받은 때'), findsOneWidget);
      // The warning's chip on amber at 18 %.
      final chip =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.text('무릎 떼요'),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(chip.color, AppColors.warning.withValues(alpha: 0.18));
    });

    testWidgets('운동 분석 without earlier holds: time held and calories on '
        '65 kg as two cards; the weight sentence once under them; no '
        'endurance index (user, 2026-11-26)', (tester) async {
      await open(tester);
      await scrollTo(tester, find.text('운동 분석'));
      expect(find.bySemanticsLabel('버틴 시간 24.6초'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^예상 소모 칼로리 1\.8kcal$')),
        findsOneWidget,
      );
      expect(find.text('최근 평균과 비교'), findsNothing);
      // Said once under the cards (A18 spec 12.4).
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
      expect(find.textContaining('= 100'), findsNothing);
      expect(find.textContaining('들어 올린 무게'), findsNothing);
    });

    testWidgets('a given body weight is named', (tester) async {
      await open(tester, weightKg: 80);
      await scrollTo(tester, find.text('입력한 체중 80 kg으로 계산했어요'));
      expect(find.text('입력한 체중 80 kg으로 계산했어요'), findsOneWidget);
      expect(find.textContaining('추정했어요'), findsNothing);
      expect(find.textContaining('kg 기준'), findsNothing);
    });

    testWidgets('성과 as badge cards: the clean start with a shield and the '
        'next star grey; 변화 says 비교 기록 없음 without earlier holds; the '
        'coach line', (tester) async {
      await open(tester);
      await scrollTo(tester, find.text('코치 한마디'));
      expect(find.bySemanticsLabel('처음 12초 경고 없이'), findsOneWidget);
      expect(find.bySemanticsLabel('아직, 세 번째 별까지 5.4초'), findsOneWidget);
      final clean = tester.widget<ReportBadgeCard>(
        find.byWidgetPredicate(
          (w) => w is ReportBadgeCard && w.text == '처음 12초 경고 없이',
        ),
      );
      expect((clean.icon, clean.achieved), (ReportIcons.shield, true));
      final next = tester.widget<ReportBadgeCard>(
        find.byWidgetPredicate(
          (w) => w is ReportBadgeCard && w.text == '세 번째 별까지 5.4초',
        ),
      );
      expect((next.icon, next.achieved), (ReportIcons.star, false));
      expect(find.text('변화'), findsOneWidget);
      expect(find.text('하이 플랭크 버틴 시간'), findsOneWidget);
      expect(find.text(noEarlier), findsOneWidget);
      // A20 spec 5.6: the same facts in the character's voice (the mouse
      // without a picked character), in its bubble.
      final bubble = tester.widget<ReportCoachBubble>(
        find.byType(ReportCoachBubble),
      );
      expect(bubble.characterId, 'mouse');
      expect(
        bubble.pieces.map((p) => p.text).join(),
        '아깝다찍! 12초쯤 ‘무릎 떼요’ 경고가 나왔어. 다음엔 그 순간을 넘겨 30초 별을 노려 보자.',
      );
      // No button: a hold has no form analysis screen.
      expect(find.byType(ReportWideButton), findsNothing);
    });

    testWidgets('the coach is the character picked now', (tester) async {
      final characters = CharacterViewModel(store: MemoryCharacterStore());
      await characters.choose('seal');
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider<CharacterViewModel>.value(
          value: characters,
          child: MaterialApp(
            theme: AppTheme.light,
            home: HoldReportScreen(record: record),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byType(ReportCoachBubble));
      final bubble = tester.widget<ReportCoachBubble>(
        find.byType(ReportCoachBubble),
      );
      expect((bubble.characterId, bubble.name), ('seal', '물렁범'));
      expect(bubble.pieces.first.text, startsWith('아깝다범!'));
    });

    testWidgets('with earlier holds: changes against the recent mean and 변화 '
        'on the report chart, this one "이번"', (tester) async {
      final store = InMemoryHoldRecordStore();
      for (final (day, ms) in [(23, 22300), (24, 20100), (25, 23000)]) {
        await store.save(_earlier(day, ms));
      }
      await store.save(record);
      await open(tester, store: store);
      // The score fell below the mean of three holds without a warning.
      expect(find.bySemanticsLabel(RegExp(r'^최근 평균보다 −\d+점$')), findsOneWidget);
      await scrollTo(tester, find.text('운동 분석'));
      expect(
        find.bySemanticsLabel(RegExp(r'^버틴 시간 24\.6초, 최근 평균보다 \+')),
        findsOneWidget,
      );
      expect(find.text('근지구력 지수'), findsNothing);
      await scrollTo(tester, find.text('변화'));
      expect(find.text('최근 4회 · 하이 플랭크 버틴 시간'), findsOneWidget);
      expect(
        find.bySemanticsLabel('최근 4회 하이 플랭크 버틴 시간: 22.3초, 20.1초, 23초, 24.6초'),
        findsOneWidget,
      );
      final chart = tester.widget<ReportTrendChart>(
        find.byType(ReportTrendChart),
      );
      expect(chart.labels.last, '이번');
      expect(chart.unit, '초');
      expect(chart.decimals, 1);
      expect(find.bySemanticsLabel('개인 최고 기록'), findsOneWidget);
      // Above the mean: rising; a best: the trophy (A20 spec 5.4).
      await scrollTo(tester, find.text('이번 기록 성과'));
      for (final (words, icon) in [
        ('최근 평균보다', ReportIcons.rising),
        ('개인 최고 기록', ReportIcons.trophy),
      ]) {
        final badge = tester.widget<ReportBadgeCard>(
          find.byWidgetPredicate(
            (w) => w is ReportBadgeCard && w.text.startsWith(words),
          ),
        );
        expect((badge.icon, badge.achieved), (icon, true));
      }
    });

    testWidgets('a first record with every star and no clean start has no '
        'badge: "다음 기록부터 비교해 드릴게요."', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: HoldReportScreen(
            record: holdRecord(
              stars: 3,
              warnings: const [
                HoldRecordWarning(
                  at: Duration(seconds: 2),
                  faultId: 'plank.kneeDown',
                  words: '무릎 떼요',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('다음 기록부터 비교해 드릴게요.'));
      expect(find.text('다음 기록부터 비교해 드릴게요.'), findsOneWidget);
      expect(find.byType(ReportBadgeCard), findsNothing);
    });

    testWidgets('back returns', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('뒤로'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
    });

    for (final (width, scale) in [(360.0, 1.3), (360.0, 2.0), (320.0, 1.3)]) {
      testWidgets('fits a ${width.round()} x 780 phone at ${scale}x text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final store = InMemoryHoldRecordStore();
        await store.save(_earlier(25, 23000));
        await store.save(record);
        await open(tester, store: store, size: Size(width, 780));
        expect(tester.takeException(), isNull);
        await tester.drag(vertical.first, const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the time line', () {
    test('a star is reached later by each pause before it', () {
      expect(holdStarTimes(record), [
        const Duration(milliseconds: 17100),
        const Duration(milliseconds: 22100),
      ]);
      expect(holdStarTimes(holdRecord(stars: 0)), isEmpty);
    });

    test('with held spans a star sits where the time held reached it: a '
        "chair's 5 s entry moves the 10 s star to 15 s (PR #106 Codex "
        'review)', () {
      final chair = HoldRecord(
        endedAt: DateTime(2026, 11, 27, 9),
        pose: HoldPose.chair,
        stage: 5,
        held: const Duration(seconds: 17),
        elapsed: const Duration(seconds: 24),
        stars: 2,
        starSeconds: const [10, 15, 30],
        heldSpans: const [
          HoldRecordSpan(
            start: Duration(seconds: 5),
            end: Duration(seconds: 17),
          ),
          HoldRecordSpan(
            start: Duration(seconds: 19),
            end: Duration(seconds: 24),
          ),
        ],
      );
      // 10 s held at 15 s; 15 s held: 12 s in the first span, 3 s more at 22 s.
      expect(holdStarTimes(chair), const [
        Duration(seconds: 15),
        Duration(seconds: 22),
      ]);
      // Spans a frame short of the star: the last moment held.
      final short = HoldRecord(
        endedAt: DateTime(2026, 11, 27, 9),
        pose: HoldPose.chair,
        stage: 5,
        held: const Duration(seconds: 10),
        elapsed: const Duration(seconds: 12),
        stars: 1,
        starSeconds: const [10, 15, 30],
        heldSpans: const [
          HoldRecordSpan(
            start: Duration(seconds: 2),
            end: Duration(milliseconds: 11950),
          ),
        ],
      );
      expect(holdStarTimes(short), const [Duration(milliseconds: 11950)]);
    });

    test('a moment on the bar, from GO to the end', () {
      final painter = HoldTimelinePainter(
        record: record,
        starStyle: const TextStyle(),
        warningStyle: const TextStyle(),
        axisStyle: const TextStyle(),
      );
      expect(painter.xOf(Duration.zero, 267), 0);
      expect(painter.xOf(const Duration(seconds: 12), 267), closeTo(120, 0.01));
      expect(painter.xOf(const Duration(minutes: 1), 267), 267);
      expect(painter.shouldRepaint(painter), isFalse);
    });

    test('the bar fills only the held spans; a record kept before them '
        'fills all but the pauses (PR #106 Codex review)', () {
      List<Rect> rectsOf(HoldRecord r) {
        final canvas = _RecordingCanvas();
        HoldTimelinePainter(
          record: r,
          starStyle: const TextStyle(),
          warningStyle: const TextStyle(),
          axisStyle: const TextStyle(),
        ).paint(canvas, const Size(200, 80));
        return canvas.rects;
      }

      final spanned = HoldRecord(
        endedAt: DateTime(2026, 11, 27, 9),
        pose: HoldPose.chair,
        stage: 5,
        held: const Duration(seconds: 17),
        elapsed: const Duration(seconds: 20),
        stars: 1,
        starSeconds: const [15, 20, 30],
        heldSpans: const [
          HoldRecordSpan(
            start: Duration(seconds: 2),
            end: Duration(seconds: 12),
          ),
          HoldRecordSpan(
            start: Duration(seconds: 13),
            end: Duration(seconds: 20),
          ),
        ],
      );
      final held = rectsOf(spanned);
      expect(held.map((r) => (r.left, r.right)), [
        (20.0, 120.0),
        (130.0, 200.0),
      ]);
      final old = rectsOf(record);
      expect((old.first.left, old.first.right), (0.0, 200.0));
    });

    test("each held span rounds its own ends, as RpH's rx 6", () {
      final canvas = _RecordingCanvas();
      HoldTimelinePainter(
        record: HoldRecord(
          endedAt: DateTime(2026, 11, 27, 9),
          pose: HoldPose.plank,
          stage: 3,
          held: const Duration(seconds: 17),
          elapsed: const Duration(seconds: 20),
          stars: 1,
          starSeconds: const [10, 20, 30],
          heldSpans: const [
            HoldRecordSpan(start: Duration.zero, end: Duration(seconds: 10)),
            HoldRecordSpan(
              start: Duration(seconds: 13),
              end: Duration(seconds: 20),
            ),
          ],
        ),
        starStyle: const TextStyle(),
        warningStyle: const TextStyle(),
        axisStyle: const TextStyle(),
      ).paint(canvas, const Size(200, 80));
      expect(canvas.radii, hasLength(2));
      expect(canvas.radii, everyElement(const Radius.circular(AppRadius.bar)));
    });

    HoldTimelinePainter painterOf(HoldRecord r) => HoldTimelinePainter(
      record: r,
      starStyle: const TextStyle(),
      warningStyle: const TextStyle(),
      axisStyle: const TextStyle(),
    );

    test('A20 spec 5.2: a grey track, held time green, a pause amber at 18 % '
        'with its edge, a star an ink line under a lime pill, a warning an '
        'amber tick', () {
      expect(
        (Canvas c) => painterOf(record).paint(c, const Size(267, 110)),
        paints
          ..rrect(color: AppColors.cardHigh)
          ..rrect(
            rrect: RRect.fromRectAndRadius(
              const Rect.fromLTWH(0, 38, 267, 22),
              const Radius.circular(AppRadius.bar),
            ),
            color: AppColors.statusGood,
          )
          ..rect(color: AppColors.cardHigh)
          ..rect(
            color: AppColors.warning.withValues(
              alpha: HoldTimelinePainter.pauseAlpha,
            ),
          )
          ..rect(color: AppColors.warning, style: PaintingStyle.stroke)
          ..rrect(color: AppColors.border, style: PaintingStyle.stroke)
          ..line(
            p1: const Offset(171, 28),
            p2: const Offset(171, 64),
            color: AppColors.ink,
          )
          ..rrect(
            rrect: RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: const Offset(171, 14),
                width: 52,
                height: 20,
              ),
              const Radius.circular(10),
            ),
            color: AppColors.accent,
          )
          ..rrect(color: AppColors.ink, style: PaintingStyle.stroke)
          ..line(color: AppColors.ink)
          ..line(
            p1: const Offset(120, 60),
            p2: const Offset(120, 74),
            color: AppColors.warning,
          ),
      );
      expect(HoldTimelinePainter.pauseAlpha, 0.18);
    });

    test("a star's pill stays inside the bar at its end", () {
      final pills = _PillCanvas();
      // The 20 s star at 22.1 of 26.7 s: x 82.8 on a 100 bar.
      painterOf(record).paint(pills, const Size(100, 110));
      // One pill per star reached: two of three.
      expect(pills.rrects, hasLength(2));
      expect(
        pills.rrects.map((r) => r.right),
        everyElement(lessThanOrEqualTo(100)),
      );
      expect(pills.rrects.last.center.dx, 74);
    });

    testWidgets('the legend: held green, a pause amber with its edge, the '
        'lime star dot', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: HoldTimeline(record: record)),
        ),
      );
      final marks = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(HoldTimeline),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((b) => b.decoration as BoxDecoration)
          .toList();
      expect(marks.map((d) => d.color), [
        AppColors.statusGood,
        AppColors.warning.withValues(alpha: HoldTimelinePainter.pauseAlpha),
        AppColors.accent,
      ]);
      expect(marks.last.shape, BoxShape.circle);
      for (final label in ['버틴 시간', '경고로 멈춤', '별 받은 때']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.getSize(find.byType(CustomPaint).last).height, 110);
    });

    test('the words a screen reader hears', () {
      expect(
        HoldTimeline.words(record),
        '버틴 시간 흐름, 24.6초 버팀, 전체 26.7초, 17.1초에 15초 별, 22.1초에 20초 별, '
        '12초에 "무릎 떼요" 경고, 26.7초에 "머리 들어요" 경고, 2.1초 멈춤',
      );
    });

    test('the report date', () {
      expect(
        holdReportDate(DateTime(2026, 11, 26, 21, 10)),
        '26.11.26(목) 21:10',
      );
      expect(holdReportDate(DateTime(2027, 1, 4, 8, 5)), '27.01.04(월) 08:05');
    });
  });
}

/// Keeps the held time's green boxes a painter draws (round-ended since
/// A20); ignores everything else.
class _RecordingCanvas implements Canvas {
  final rects = <Rect>[];

  /// Each green box's corner, the same at its four corners.
  final radii = <Radius>[];

  @override
  void drawRRect(RRect rrect, Paint paint) {
    if (paint.color.toARGB32() == AppColors.statusGood.toARGB32()) {
      rects.add(rrect.outerRect);
      radii.add(rrect.tlRadius);
      assert(
        rrect.trRadius == rrect.tlRadius &&
            rrect.brRadius == rrect.tlRadius &&
            rrect.blRadius == rrect.tlRadius,
      );
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Keeps the lime pills a painter draws.
class _PillCanvas implements Canvas {
  final rrects = <RRect>[];

  @override
  void drawRRect(RRect rrect, Paint paint) {
    if (paint.color.toARGB32() == AppColors.accent.toARGB32()) {
      rrects.add(rrect);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
