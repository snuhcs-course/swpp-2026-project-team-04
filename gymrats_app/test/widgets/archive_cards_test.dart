import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/arcade_stage.dart';
import 'package:gymrats_app/models/feedback_stats.dart';
import 'package:gymrats_app/models/hold_record.dart';
import 'package:gymrats_app/models/rep_event.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/history_viewmodel.dart';
import 'package:gymrats_app/widgets/archive_cards.dart';
import 'package:gymrats_app/widgets/archive_chart.dart';
import 'package:gymrats_app/widgets/body_weight_note.dart';

import 'battle_test_support.dart';

/// The drawn [pictogram]s, in the order they are built.
Finder _picture(ArchivePictogram pictogram) => find.byWidgetPredicate(
  (w) => w is ArchivePictogramView && w.pictogram == pictogram,
);

Future<void> _show(WidgetTester tester, Widget child, {double width = 412}) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: ListView(children: [child])),
    ),
  );
}

ArchiveGrowth _growth({
  int matches = 3,
  double perMatch = 5.5,
  int? best = 240,
  List<ArchivePoint> points = const [],
}) => ArchiveGrowth(
  period: StatsPeriod.week,
  exercise: ExerciseType.pushUp,
  matches: matches,
  repsPerMatch: perMatch,
  bestScore: best,
  points: points,
  bests: const [],
  issues: const [],
);

void main() {
  setUpAll(loadBattleFonts);

  group('the period picker', () {
    testWidgets('이번 주 · 이번 달 · 전체 기간, the chosen one selected; a tap '
        'chooses', (tester) async {
      final semantics = tester.ensureSemantics();
      StatsPeriod? chosen;
      await _show(
        tester,
        ArchivePeriodPicker(
          value: StatsPeriod.week,
          onChanged: (p) => chosen = p,
        ),
      );
      expect(find.text('이번 주'), findsOneWidget);
      expect(find.text('이번 달'), findsOneWidget);
      expect(find.text('전체 기간'), findsOneWidget);
      bool selected(String label) =>
          isSemantics(isSelected: true)
              .matches(tester.getSemantics(find.text(label)), {});
      expect(selected('이번 주'), isTrue);
      expect(selected('이번 달'), isFalse);
      await tester.tap(find.text('이번 달'));
      expect(chosen, StatsPeriod.month);
      // The design's pill, 38 high (A18 spec 5), the chosen one in ink.
      expect(
        tester.getSize(find.byType(ArchivePeriodPicker)).height,
        ArchivePeriodPicker.height,
      );
      Color fill(String label) => tester
          .widget<Material>(
            find
                .ancestor(of: find.text(label), matching: find.byType(Material))
                .first,
          )
          .color!;
      expect(fill('이번 주'), AppColors.ink);
      expect(fill('이번 달'), AppColors.card);
      semantics.dispose();
    });

    test('the period words', () {
      expect(StatsPeriod.values.map(archivePeriodLabel), [
        '전체 기간',
        '이번 달',
        '이번 주',
      ]);
    });
  });

  group('the chips', () {
    testWidgets('the chosen chip lime with an ink edge, the others white '
        'with a light edge; a tap picks', (tester) async {
      ArchiveScope? picked;
      await _show(
        tester,
        ArchiveScopeChips(
          selected: ArchiveScope.pushUp,
          onSelected: (e) => picked = e,
        ),
      );
      ShapeDecoration pill(String label) =>
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: find.text(label),
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration!
              as ShapeDecoration;
      StadiumBorder edge(String label) => pill(label).shape as StadiumBorder;
      expect(pill('푸시업').color, AppColors.accent);
      expect(edge('푸시업').side.color, AppColors.ink);
      expect(pill('스쿼트').color, AppColors.card);
      expect(edge('스쿼트').side.color, AppColors.border);
      await tester.tap(find.text('스쿼트'));
      expect(picked, ArchiveScope.squat);
      // The pill is the design's 32; taps land 44 high around it.
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('스쿼트'),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .height,
        ArchiveChips.pillHeight,
      );
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text('스쿼트'),
                matching: find.byType(GestureDetector),
              ),
            )
            .height,
        greaterThanOrEqualTo(44),
      );
    });

    testWidgets('many chips scroll sideways on a narrow phone', (tester) async {
      await _show(
        tester,
        ArchiveChips<ArchiveFilter>(
          values: ArchiveFilter.values,
          labelOf: (f) => f.label,
          selected: ArchiveFilter.all,
          onSelected: (_) {},
        ),
        width: 300,
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  group('the summary', () {
    testWidgets('battles, reps per battle and best score, each read as one', (
      tester,
    ) async {
      await _show(tester, ArchiveSummary(growth: _growth()));
      expect(find.bySemanticsLabel('경기 3판'), findsOneWidget);
      // The middle figure is 평균 (A18 spec 5), on an ink card.
      expect(find.bySemanticsLabel('평균 5.5회'), findsOneWidget);
      expect(find.text('경기당 인정'), findsNothing);
      expect(find.bySemanticsLabel('최고 점수 240점'), findsOneWidget);
    });

    testWidgets('no score kept: a dash', (tester) async {
      await _show(tester, ArchiveSummary(growth: _growth(best: null)));
      expect(find.bySemanticsLabel('최고 점수 –'), findsOneWidget);
      // One exercise: no split to hear.
      expect(find.bySemanticsLabel(RegExp('판 · ')), findsNothing);
    });

    test('reps per battle: one decimal, none when whole', () {
      expect(ArchiveSummary.perMatch(5.5), '5.5');
      expect(ArchiveSummary.perMatch(16.25), '16.3');
      expect(ArchiveSummary.perMatch(6), '6');
      expect(ArchiveSummary.perMatch(0), '0');
    });
  });

  group('the score chart', () {
    final points = [
      ArchivePoint(playedAt: DateTime(2026, 11, 10, 9), reps: 4, score: 60),
      ArchivePoint(playedAt: DateTime(2026, 11, 11, 9), reps: 6),
      ArchivePoint(playedAt: DateTime(2026, 11, 12, 9), reps: 7, score: 110),
    ];

    testWidgets('scores, leaving out a battle without one; 인정 횟수 shows '
        'every battle', (tester) async {
      await _show(tester, ArchiveScoreChart(points: points));
      expect(find.text('경기별 점수'), findsOneWidget);
      expect(find.bySemanticsLabel('경기별 점수: 60점, 110점'), findsOneWidget);
      expect(find.text('11.10'), findsOneWidget);
      expect(find.text('11.11'), findsNothing);
      // Bars (A18 spec 5), each with its exercise's picture under it.
      final bars = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is ArchiveBarPainter,
      );
      expect(
        (tester.widget<CustomPaint>(bars).painter! as ArchiveBarPainter).values,
        [60, 110],
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is ArchivePictogramView &&
              w.pictogram == ArchivePictogram.pushUp,
        ),
        findsNWidgets(2),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(ArchiveSegments<ArchiveMeasure>),
          matching: find.text('인정'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('경기별 인정 횟수'), findsOneWidget);
      expect(find.bySemanticsLabel('경기별 인정 횟수: 4회, 6회, 7회'), findsOneWidget);
      expect(find.text('11.11'), findsOneWidget);
    });

    testWidgets('no battle: a line instead of the chart', (tester) async {
      await _show(tester, const ArchiveScoreChart(points: []));
      expect(find.text('이 기간에 기록된 경기가 없어요.'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is ArchiveBarPainter,
        ),
        findsNothing,
      );
    });

    test('the day under a point', () {
      expect(archiveDay(DateTime(2026, 11, 3, 9)), '11.03');
      expect(archiveDay(DateTime(2026, 12, 24, 9)), '12.24');
    });
  });

  group('개인 최고', () {
    testWidgets('a tile per exercise with its score, reps and day', (
      tester,
    ) async {
      await _show(
        tester,
        ArchiveBests(
          bests: [
            ArchiveBest(
              exercise: ExerciseType.pushUp,
              score: 170,
              reps: 18,
              playedAt: DateTime(2026, 11, 23, 9),
            ),
            ArchiveBest(
              exercise: ExerciseType.squat,
              score: 90,
              reps: 10,
              playedAt: DateTime(2026, 11, 21, 9),
            ),
          ],
        ),
      );
      expect(
        find.bySemanticsLabel('푸시업 최고 170점, 인정 18회 · 11.23'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('스쿼트 최고 90점, 인정 10회 · 11.21'),
        findsOneWidget,
      );
    });

    testWidgets('none yet: one line', (tester) async {
      await _show(tester, const ArchiveBests(bests: []));
      expect(find.text('기록된 최고 기록이 아직 없어요.'), findsOneWidget);
    });
  });

  group('자주 나온 자세 문제', () {
    testWidgets('each reason with its count and a bar against the most', (
      tester,
    ) async {
      await _show(
        tester,
        const ArchiveIssues(
          issues: [
            ArchiveIssue(reason: RejectReason.insufficientDepth, count: 6),
            ArchiveIssue(reason: RejectReason.kneesDown, count: 2),
          ],
        ),
      );
      expect(find.text('가슴을 더 내려요'), findsOneWidget);
      expect(find.text('6회'), findsOneWidget);
      expect(find.text('2회'), findsOneWidget);
      final bars = [
        for (final box in tester.renderObjectList<RenderBox>(
          find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).color == AppColors.warning,
          ),
        ))
          box.size.width,
      ];
      expect(bars, hasLength(2));
      expect(bars.last / bars.first, closeTo(2 / 6, 0.01));
    });

    testWidgets('none: one line', (tester) async {
      await _show(tester, const ArchiveIssues(issues: []));
      expect(find.text('이 기간에 무효 처리된 횟수가 없어요.'), findsOneWidget);
    });
  });

  group('sections', () {
    testWidgets('a section is white; its title is a header with its detail', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _show(
        tester,
        const ArchiveSection(
          child: ArchiveSectionTitle('개인 최고', detail: '이번 주'),
        ),
      );
      expect(
        tester
            .widget<ColoredBox>(
              find
                  .descendant(
                    of: find.byType(ArchiveSection),
                    matching: find.byType(ColoredBox),
                  )
                  .first,
            )
            .color,
        AppColors.card,
      );
      expect(
        tester.getSemantics(find.text('개인 최고')),
        isSemantics(isHeader: true),
      );
      expect(find.text('이번 주'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('the retry line calls back', (tester) async {
      var retried = 0;
      await _show(tester, ArchiveStatsRetry(onRetry: () => retried++));
      expect(find.text('기간별 기록을 불러오지 못했어요'), findsOneWidget);
      await tester.tap(find.text('다시 시도'));
      expect(retried, 1);
    });

    testWidgets('the old bordered card stays for the statistics', (
      tester,
    ) async {
      await _show(tester, const ArchiveCard(child: Text('x')));
      final box = tester.widget<DecoratedBox>(
        find.ancestor(of: find.text('x'), matching: find.byType(DecoratedBox)),
      );
      expect((box.decoration as BoxDecoration).color, AppColors.card);
    });
  });
  group('버티기 on the 전체 tab, laid out as an exercise (P13)', () {
    HoldRecord hold(HoldPose pose, int day, int ms) => HoldRecord(
      endedAt: DateTime(2026, 11, day, 9),
      pose: pose,
      stage: 3,
      held: Duration(milliseconds: ms),
      elapsed: Duration(milliseconds: ms),
      stars: 1,
      starSeconds: const [15, 20, 30],
    );

    testWidgets('the summary: holds, time held and the longest hold', (
      tester,
    ) async {
      await _show(
        tester,
        const ArchiveHoldFigures(
          holds: ArchiveHolds(
            count: 3,
            held: Duration(milliseconds: 69600),
            bests: [],
            bestHeld: Duration(milliseconds: 24600),
          ),
        ),
      );
      expect(find.bySemanticsLabel('횟수 3회'), findsOneWidget);
      expect(find.bySemanticsLabel('버틴 시간 1분 10초'), findsOneWidget);
      expect(find.bySemanticsLabel('최고 버틴 시간 24.6초'), findsOneWidget);
      await _show(
        tester,
        const ArchiveHoldFigures(
          holds: ArchiveHolds(count: 0, held: Duration.zero, bests: []),
        ),
      );
      expect(find.bySemanticsLabel('최고 버틴 시간 –'), findsOneWidget);
    });

    testWidgets('경기별 버틴 시간: every hold in time as bars; each pose\'s '
        'picture under its bar', (tester) async {
      await _show(
        tester,
        ArchiveHoldChart(
          holds: [
            hold(HoldPose.plank, 24, 20100),
            hold(HoldPose.chair, 25, 15000),
            hold(HoldPose.plank, 26, 24600),
          ],
        ),
      );
      expect(find.text('경기별 버틴 시간'), findsOneWidget);
      expect(
        find.bySemanticsLabel('경기별 버틴 시간: 20.1초, 15초, 24.6초'),
        findsOneWidget,
      );
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.byWidgetPredicate(
                      (w) => w is CustomPaint && w.painter is ArchiveBarPainter,
                    ),
                  )
                  .painter!
              as ArchiveBarPainter;
      expect(painter.values, [20.1, 15, 24.6]);
      // The poses told apart by their pictures (A18 spec 5), as the colours
      // and legend did on the line chart.
      expect(
        [
          for (final view in tester.widgetList<ArchivePictogramView>(
            find.byType(ArchivePictogramView),
          ))
            view.pictogram,
        ],
        [
          holdPictogram(HoldPose.plank),
          holdPictogram(HoldPose.chair),
          holdPictogram(HoldPose.plank),
        ],
      );
    });

    testWidgets('one pose: one bar, no legend; none: one line', (tester) async {
      await _show(
        tester,
        ArchiveHoldChart(holds: [hold(HoldPose.plank, 26, 24600)]),
      );
      expect(find.text('하이 플랭크'), findsNothing);
      await _show(tester, const ArchiveHoldChart(holds: []));
      expect(find.text('이 기간에 기록된 버티기가 없어요.'), findsOneWidget);
    });

    testWidgets('개인 최고 has a tile per pose, two to a row with the '
        'exercises', (tester) async {
      await _show(
        tester,
        ArchiveBests(
          bests: [
            ArchiveBest(
              exercise: ExerciseType.pushUp,
              score: 170,
              reps: 18,
              playedAt: DateTime(2026, 11, 23, 9),
            ),
          ],
          holds: [hold(HoldPose.plank, 26, 40000)],
        ),
      );
      expect(
        find.bySemanticsLabel('하이 플랭크 최고 40초, 버티기 · 11.26'),
        findsOneWidget,
      );
      final push = tester.getTopLeft(find.text('푸시업'));
      final plank = tester.getTopLeft(find.text('하이 플랭크'));
      expect(plank.dy, push.dy);
      expect(plank.dx, greaterThan(push.dx));
    });

    testWidgets('자주 받은 경고: the warnings as bars, most first; none says '
        'so', (tester) async {
      await _show(
        tester,
        const ArchiveHoldWarnings(
          warnings: [(words: '무릎 떼요', count: 4), (words: '팔 펴요', count: 1)],
        ),
      );
      expect(find.text('무릎 떼요'), findsOneWidget);
      expect(find.text('4회'), findsOneWidget);
      await _show(tester, const ArchiveHoldWarnings(warnings: []));
      expect(find.text('이 기간에 받은 경고가 없어요.'), findsOneWidget);
    });

    test('a hold\'s time', () {
      expect(archiveHoldTime(const Duration(milliseconds: 24600)), '24.6초');
      expect(archiveHoldTime(const Duration(seconds: 30)), '30초');
      expect(archiveHoldTime(const Duration(seconds: 72)), '1분 12초');
    });
  });

  group('scopes and 운동량 (P13)', () {
    testWidgets('전체 · 푸시업 · 스쿼트 · 버티기 chips', (tester) async {
      ArchiveScope? picked;
      await _show(
        tester,
        ArchiveScopeChips(
          selected: ArchiveScope.all,
          onSelected: (s) => picked = s,
        ),
      );
      for (final s in ArchiveScope.values) {
        expect(find.text(s.label), findsOneWidget);
      }
      await tester.tap(find.text('버티기'));
      expect(picked, ArchiveScope.hold);
    });

    testWidgets('전체\'s summary has the holds; the split by exercise is '
        'heard, not written (A18 spec 5)', (tester) async {
      await _show(
        tester,
        const ArchiveSummary(
          growth: ArchiveGrowth(
            period: StatsPeriod.week,
            exercise: null,
            matches: 4,
            repsPerMatch: 6,
            bestScore: 170,
            points: [],
            bests: [],
            issues: [],
            perExercise: {ExerciseType.pushUp: 3, ExerciseType.squat: 1},
          ),
          holds: 2,
        ),
      );
      expect(find.bySemanticsLabel('버티기 2회'), findsOneWidget);
      // No words under the numbers (A18 spec 5): the split is heard only.
      expect(find.text('푸시업 3판 · 스쿼트 1판 · 버티기 2회'), findsNothing);
      expect(find.bySemanticsLabel('푸시업 3판 · 스쿼트 1판 · 버티기 2회'), findsOneWidget);
    });

    const amount = ArchiveAmount(
      battles: 3,
      kcal: 26,
      liftedKg: 4200,
      holds: 1,
    );

    testWidgets('운동량: calories and lifted weight against the '
        'period before, the weight it assumed; no other note', (tester) async {
      await _show(
        tester,
        const ArchiveVolumeSection(
          volume: ArchiveVolume(
            current: amount,
            previous: ArchiveAmount(battles: 2, kcal: 22, liftedKg: 3600),
            weightKg: 65,
            weightAssumed: true,
          ),
          period: StatsPeriod.week,
        ),
      );
      expect(find.text('이번 주 운동량'), findsOneWidget);
      expect(find.text('지난 주'), findsOneWidget);
      expect(
        find.bySemanticsLabel('예상 소모 칼로리 26kcal, 증가 4, 버티기 1회 포함'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('들어 올린 무게 4.2t, 증가 600 kg'), findsOneWidget);
      expect(find.text('근지구력 지수'), findsNothing);
      // Under the card (A18 spec 5), not inside it, in the reports'
      // sentence (spec 12.3, 12.4).
      expect(find.text('체중이 입력되지 않아 65 kg으로 추정했어요'), findsOneWidget);
      expect(find.textContaining('kg 기준'), findsNothing);
      final card = tester.getRect(find.byType(ArchiveLogCard));
      expect(
        tester.getRect(find.text('체중이 입력되지 않아 65 kg으로 추정했어요')).top,
        greaterThan(card.bottom),
      );
      expect(
        find.descendant(
          of: find.byType(ArchiveLogCard),
          matching: find.text('체중이 입력되지 않아 65 kg으로 추정했어요'),
        ),
        findsNothing,
      );
      // The change chips with their arrows; inside the card the names are
      // heard only (the line under it names the pictures, spec 12.3).
      expect(find.text('▲ 4 kcal'), findsOneWidget);
      expect(find.text('▲ 600 kg'), findsOneWidget);
      for (final name in ['예상 소모 칼로리', '들어 올린 무게']) {
        expect(
          find.descendant(
            of: find.byType(ArchiveLogCard),
            matching: find.text(name),
          ),
          findsNothing,
          reason: name,
        );
      }
      expect(find.text('버티기 1회 포함'), findsNothing);
      expect(find.textContaining('이 폰에 남은'), findsNothing);
      expect(find.textContaining('= 100'), findsNothing);
    });

    testWidgets('운동량 under its card: first its pictures named as the '
        'reports name the rows, each in a 20 x 20 tile like the card\'s, '
        'then the weight sentence; 8 under the card, 5 between, 4 in; the '
        'names are not heard (spec 12.3)', (tester) async {
      await _show(
        tester,
        const ArchiveVolumeSection(
          volume: ArchiveVolume(
            current: amount,
            previous: ArchiveAmount(battles: 2, kcal: 22, liftedKg: 3600),
            weightKg: 70,
            weightAssumed: false,
          ),
          period: StatsPeriod.week,
        ),
      );
      final text = Theme.of(tester.element(find.byType(ArchiveVolumeSection)))
          .textTheme;
      final card = tester.getRect(find.byType(ArchiveLogCard));
      final kcal = find.text('예상 소모 칼로리');
      final lifted = find.text('들어 올린 무게');
      expect(kcal, findsOneWidget);
      expect(lifted, findsOneWidget);
      for (final name in [kcal, lifted]) {
        expect(
          tester.widget<Text>(name).style,
          text.logNote.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        );
      }
      // One line: the calories first, then the weight, 14 apart.
      final kcalTile = tester.getRect(
        find
            .ancestor(
              of: _picture(ArchivePictogram.flame).last,
              matching: find.byType(Container),
            )
            .first,
      );
      final liftedTile = tester.getRect(
        find
            .ancestor(
              of: _picture(ArchivePictogram.dumbbell).last,
              matching: find.byType(Container),
            )
            .first,
      );
      for (final tile in [kcalTile, liftedTile]) {
        expect(tile.size, const Size(20, 20));
        expect(tile.top, closeTo(card.bottom + 8, 1e-9));
      }
      expect(kcalTile.left, card.left + 4);
      expect(tester.getRect(kcal).left, kcalTile.right + 5);
      expect(liftedTile.left, closeTo(tester.getRect(kcal).right + 14, 1e-9));
      expect(tester.getRect(lifted).left, liftedTile.right + 5);
      for (final pictogram in [
        ArchivePictogram.flame,
        ArchivePictogram.dumbbell,
      ]) {
        final tile = tester.widget<Container>(
          find
              .ancestor(
                of: _picture(pictogram).last,
                matching: find.byType(Container),
              )
              .first,
        );
        final box = tile.decoration! as BoxDecoration;
        expect(box.color, AppColors.cardHigh, reason: '$pictogram');
        expect(
          box.border,
          Border.all(color: AppColors.ink, width: 1.5),
          reason: '$pictogram',
        );
        expect(
          box.borderRadius,
          const BorderRadius.all(Radius.circular(6)),
          reason: '$pictogram',
        );
        expect(
          tester.widget<ArchivePictogramView>(_picture(pictogram).last).size,
          12,
          reason: '$pictogram',
        );
      }
      // The sentence 5 under the line.
      final sentence = tester.getRect(find.text('입력한 체중 70 kg으로 계산했어요'));
      expect(sentence.top, closeTo(kcalTile.bottom + 5, 1e-9));
      expect(sentence.left, card.left + 4);
      // A screen reader hears the rows (their names with their numbers) and
      // then the sentence on its own, not the line's names.
      final heard = find.bySemanticsLabel('입력한 체중 70 kg으로 계산했어요');
      expect(heard, findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^이번 주 운동량\$')), findsOneWidget);
      for (final name in ['예상 소모 칼로리', '들어 올린 무게']) {
        expect(
          find.bySemanticsLabel(RegExp('(^|\n)$name(\$|\n)')),
          findsNothing,
          reason: name,
        );
        expect(
          find.bySemanticsLabel(RegExp('^$name [0-9.]+(kcal|t|kg)')),
          findsOneWidget,
          reason: name,
        );
      }
    });

    for (final (textScale, oneLine) in [(1.0, true), (2.0, false)]) {
      testWidgets('운동량 legend on a 320 phone inside the page\'s 20 sides at '
          '$textScale× text: ${oneLine ? 'one line' : 'the weight breaks to a '
                    'second line'}, nothing cut', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _show(
          tester,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.s20),
            child: ArchiveVolumeSection(
              volume: ArchiveVolume(
                current: amount,
                weightKg: 65,
                weightAssumed: true,
              ),
              period: StatsPeriod.all,
            ),
          ),
          width: 320,
        );
        expect(tester.takeException(), isNull);
        for (final name in ['예상 소모 칼로리', '들어 올린 무게']) {
          expect(
            tester.getRect(find.text(name)).right,
            lessThanOrEqualTo(320 - 20),
            reason: name,
          );
        }
        Rect tile(ArchivePictogram pictogram) => tester.getRect(
          find
              .ancestor(
                of: _picture(pictogram).last,
                matching: find.byType(Container),
              )
              .first,
        );
        final kcal = tile(ArchivePictogram.flame);
        final lifted = tile(ArchivePictogram.dumbbell);
        if (oneLine) {
          expect(lifted.top, kcal.top);
        } else {
          expect(lifted.top, greaterThan(kcal.bottom));
          expect(lifted.left, kcal.left);
        }
      });
    }

    testWidgets('버티기: calories only, no lifted weight or endurance', (
      tester,
    ) async {
      await _show(
        tester,
        const ArchiveVolumeSection(
          volume: ArchiveVolume(
            current: ArchiveAmount(
              battles: 0,
              kcal: 1.8,
              liftedKg: 0,
              holds: 1,
            ),
            weightKg: 80,
            weightAssumed: false,
          ),
          period: StatsPeriod.all,
          holdsOnly: true,
        ),
      );
      expect(find.text('들어 올린 무게'), findsNothing);
      expect(find.text('근지구력 지수'), findsNothing);
      // Its line names only the picture its card shows (user, 12/1).
      expect(find.text('예상 소모 칼로리'), findsOneWidget);
      expect(_picture(ArchivePictogram.dumbbell), findsNothing);
      expect(find.text('입력한 체중 80 kg으로 계산했어요'), findsOneWidget);
      expect(find.textContaining('추정했어요'), findsNothing);
      expect(
        tester.getRect(find.text('입력한 체중 80 kg으로 계산했어요')).top,
        greaterThan(tester.getRect(find.byType(ArchiveLogCard)).bottom),
      );
    });

    testWidgets('nothing on this phone in the period: one line, and no '
        'weight sentence under it (spec 12.3)', (tester) async {
      await _show(
        tester,
        const ArchiveVolumeSection(
          volume: ArchiveVolume(
            current: ArchiveAmount(battles: 0, kcal: 0, liftedKg: 0),
            previous: ArchiveAmount(battles: 2, kcal: 12, liftedKg: 300),
            weightKg: 80,
            weightAssumed: false,
          ),
          period: StatsPeriod.week,
        ),
      );
      expect(find.text('이 기간에 이 폰에 남은 기록이 없어요.'), findsOneWidget);
      expect(find.byType(BodyWeightNote), findsNothing);
      expect(find.text('예상 소모 칼로리'), findsNothing);
      expect(find.text('들어 올린 무게'), findsNothing);
      expect(find.textContaining('체중'), findsNothing);
    });

    testWidgets('nothing in the period: one line', (tester) async {
      await _show(
        tester,
        const ArchiveVolumeSection(
          volume: ArchiveVolume(
            current: ArchiveAmount(battles: 0, kcal: 0, liftedKg: 0),
            weightKg: 65,
            weightAssumed: true,
          ),
          period: StatsPeriod.week,
          holdsOnly: true,
        ),
      );
      expect(find.text('이 기간에 버티기 기록이 없어요.'), findsOneWidget);
      // Nothing to explain without records (spec 12.3).
      expect(find.byType(BodyWeightNote), findsNothing);
      expect(find.text('예상 소모 칼로리'), findsNothing);
      expect(find.textContaining('체중'), findsNothing);
    });
  });
}
