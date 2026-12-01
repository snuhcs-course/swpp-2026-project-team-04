import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/report_parts.dart';
import 'package:gymrats_app/widgets/result_cards.dart';

ResultRecent _recent({
  List<int> scores = const [80, 95, 110, 105, 130, 150, 185, 240],
  int average = 136,
  int difference = 104,
}) => ResultRecent(
  scores: scores,
  firstPlayedAt: DateTime(2026, 10, 28),
  average: average,
  averageCount: 5,
  difference: difference,
);

void main() {
  Future<void> show(WidgetTester tester, Widget card) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(AppSpacing.s20),
            child: Align(alignment: Alignment.topCenter, child: card),
          ),
        ),
      ),
    );
  }

  group('the personal best (A20 spec 2: a chip, not its own big card)', () {
    const best = ResultNewBest(previous: 185, current: 240, gain: 55);

    testWidgets('the chip: a trophy and "개인 최고 갱신" on lime with an ink '
        'edge, then the old best and the new one in bold ink', (tester) async {
      await show(tester, const ResultBestChip(best));
      expect(find.text('개인 최고 갱신'), findsOneWidget);
      expect(find.byIcon(ReportIcons.trophy), findsOneWidget);
      final pill =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.text('개인 최고 갱신'),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(pill.color, AppColors.accent);
      expect(pill.border, Border.all(color: AppColors.ink, width: 1.5));
      expect(
        tester.getSize(find.byType(ConstrainedBox).first).height,
        greaterThanOrEqualTo(ResultBestChip.height),
      );
      final line = tester.widget<Text>(find.text('185점 → 240점'));
      final spans = (line.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.single.text, '240점');
      expect(spans.single.style?.fontWeight, FontWeight.w700);
      expect(spans.single.style?.color, AppColors.ink);
      expect(line.style?.color, AppColors.textSecondary);
      expect(find.bySemanticsLabel('개인 최고 갱신, 185점에서 240점'), findsOneWidget);
    });

    testWidgets('it heads the latest battles card', (tester) async {
      await show(tester, ResultRecentCard(_recent(), best: best));
      final chip = tester.getRect(find.byType(ResultBestChip));
      final title = tester.getRect(find.text('최근 8판 중 이번 판'));
      expect(chip.bottom, lessThan(title.top));
      expect(
        find.descendant(
          of: find.byType(ResultRecentCard),
          matching: find.byType(ResultBestChip),
        ),
        findsOneWidget,
      );
    });

    testWidgets('without the latest battles: the chip row in a small card', (
      tester,
    ) async {
      await show(tester, const ResultBestCard(best));
      expect(
        find.descendant(
          of: find.byType(ResultBestCard),
          matching: find.byType(Card),
        ),
        findsOneWidget,
      );
      expect(find.byType(ResultBestChip), findsOneWidget);
    });
  });

  group('the latest battles card', () {
    /// The bars, left to right: their boxes.
    List<(Rect, Color)> bars(WidgetTester tester) => [
      for (final element
          in find
              .descendant(
                of: find.byType(ResultRecentCard),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Container &&
                      widget.decoration is BoxDecoration &&
                      (widget.decoration as BoxDecoration).borderRadius != null,
                ),
              )
              .evaluate())
        (
          tester.getRect(find.byElementPredicate((e) => e == element)),
          ((element.widget as Container).decoration! as BoxDecoration).color!,
        ),
    ];

    testWidgets('eight bars: the earlier ones gray, this one ink at the '
        'right; the highest is 88 points tall', (tester) async {
      await show(tester, ResultRecentCard(_recent()));
      final drawn = bars(tester);
      expect(drawn, hasLength(8));
      expect(drawn.map((bar) => bar.$2), [
        for (var i = 0; i < 7; i++) AppColors.inactive,
        AppColors.ink,
      ]);
      expect(drawn.last.$1.height, ResultRecentCard.barsHeight);
      // 80 of 240.
      expect(drawn.first.$1.height, (80 / 240 * 88).roundToDouble());
      // All stand on the same floor.
      expect(drawn.map((bar) => bar.$1.bottom).toSet(), hasLength(1));
    });

    testWidgets('the header, the chip, the dates and the average label', (
      tester,
    ) async {
      await show(tester, ResultRecentCard(_recent()));
      expect(find.text('최근 8판 중 이번 판'), findsOneWidget);
      expect(find.text('평균보다 +104점'), findsOneWidget);
      expect(find.text('최근 5판 평균 136'), findsOneWidget);
      expect(find.text('10/28'), findsOneWidget);
      expect(find.text('이번 판 240'), findsOneWidget);
      final chip =
          tester
                  .widget<DecoratedBox>(
                    find.ancestor(
                      of: find.text('평균보다 +104점'),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as ShapeDecoration;
      expect(chip.color, AppColors.accent.withValues(alpha: 0.6));
    });

    testWidgets('the dashed line sits at the average, the label just above', (
      tester,
    ) async {
      await show(tester, ResultRecentCard(_recent()));
      final chart = tester.getRect(
        find.descendant(
          of: find.byType(ResultRecentCard),
          matching: find.byType(Stack),
        ),
      );
      final line = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is CustomPaint && widget.painter is ResultDashedLine,
        ),
      );
      final at = (136 / 240 * 88).roundToDouble();
      expect(chart.bottom - line.bottom, at);
      expect(
        tester.getRect(find.text('최근 5판 평균 136')).bottom,
        closeTo(chart.bottom - at - AppSpacing.s4, 1),
      );
    });

    testWidgets('a high average puts its label under the line, inside the '
        'chart', (tester) async {
      await show(
        tester,
        ResultRecentCard(_recent(scores: const [200, 210, 220], average: 210)),
      );
      final chart = tester.getRect(
        find.descendant(
          of: find.byType(ResultRecentCard),
          matching: find.byType(Stack),
        ),
      );
      final label = tester.getRect(find.text('최근 5판 평균 210'));
      expect(label.top, greaterThan(chart.top));
      expect(label.bottom, lessThanOrEqualTo(chart.bottom));
    });

    testWidgets('fewer battles fill the slots from the right', (tester) async {
      await show(
        tester,
        ResultRecentCard(_recent(scores: const [100, 120, 90])),
      );
      expect(find.text('최근 3판 중 이번 판'), findsOneWidget);
      expect(find.text('이번 판 90'), findsOneWidget);
      final drawn = bars(tester);
      expect(drawn, hasLength(3));
      final chart = tester.getRect(
        find.descendant(
          of: find.byType(ResultRecentCard),
          matching: find.byType(Stack),
        ),
      );
      expect(drawn.last.$1.right, closeTo(chart.right, 0.5));
      expect(drawn.first.$1.left, greaterThan(chart.center.dx));
    });

    test('more than eight keep the last eight', () {
      final card = ResultRecentCard(
        _recent(scores: const [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]),
      );
      expect(card.shown, [3, 4, 5, 6, 7, 8, 9, 10]);
    });

    for (final (difference, words) in const [
      (-20, '평균보다 -20점'),
      (0, '평균과 같아요'),
    ]) {
      testWidgets('a score $difference from the average: "$words" on a gray '
          'chip', (tester) async {
        await show(tester, ResultRecentCard(_recent(difference: difference)));
        expect(find.text(words), findsOneWidget);
        final chip =
            tester
                    .widget<DecoratedBox>(
                      find.ancestor(
                        of: find.text(words),
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .decoration
                as ShapeDecoration;
        expect(chip.color, AppColors.border);
      });
    }

    testWidgets('a screen reader hears the scores and the average', (
      tester,
    ) async {
      await show(tester, ResultRecentCard(_recent(scores: const [100, 120])));
      expect(
        find.bySemanticsLabel('최근 2판 점수 100, 120, 최근 5판 평균 136'),
        findsOneWidget,
      );
    });
  });

  group('the character card as one row (A10 spec 2, A20 spec 2)', () {
    const entry = ResultCoachEntry(
      characterId: 'seal',
      name: '물렁범',
      ending: '범',
      lineCount: 4,
    );

    testWidgets('the face, "물렁범이 할 말이 4개 있어요" and the two buttons', (
      tester,
    ) async {
      final taps = <String>[];
      await show(
        tester,
        ResultCoachCard(
          entry: entry,
          onListen: () => taps.add('hear'),
          onSkip: () => taps.add('skip'),
        ),
      );
      expect(find.text('물렁범이 할 말이 4개 있어요'), findsOneWidget);
      final face = find.byKey(const ValueKey('result-coach-character'));
      expect(face, findsOne);
      expect(tester.getSize(face), const Size.square(64));
      expect(tester.widget<ReportFace>(face).characterId, 'seal');
      await tester.tap(find.text('이야기 듣기'));
      await tester.tap(find.text('건너뛰기'));
      expect(taps, ['hear', 'skip']);
      // The pill is drawn 32 high; its tap target, like 건너뛰기's, is 48.
      for (final button in [
        find.byType(FilledButton),
        find.byType(TextButton),
      ]) {
        expect(tester.getSize(button).height, greaterThanOrEqualTo(44));
      }
      final pill = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(FilledButton),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(pill.color, AppColors.accent);
      // The buttons sit right of the face.
      expect(
        tester.getRect(find.byType(FilledButton)).left,
        greaterThan(tester.getRect(face).right),
      );
    });

    testWidgets('while the talk loads: no count, and the buttons wait', (
      tester,
    ) async {
      final taps = <String>[];
      await show(
        tester,
        ResultCoachCard(
          entry: const ResultCoachEntry(
            characterId: 'mouse',
            name: 'GYM마우스',
            ending: '찍',
          ),
          onListen: () => taps.add('hear'),
          onSkip: () => taps.add('skip'),
        ),
      );
      expect(find.text('GYM마우스가 할 말이 있어요'), findsOneWidget);
      await tester.tap(find.text('이야기 듣기'));
      await tester.tap(find.text('건너뛰기'));
      expect(taps, isEmpty);
    });

    test('its line fits 이 / 가 to the name', () {
      expect(ResultCoachCard.lineOf(entry), '물렁범이 할 말이 4개 있어요');
      expect(
        ResultCoachCard.lineOf(
          const ResultCoachEntry(
            characterId: 'kangaroo',
            name: '그루',
            ending: '깡',
            lineCount: 2,
          ),
        ),
        '그루가 할 말이 2개 있어요',
      );
    });
  });

  group('the detailed report preview card (A20 spec 2)', () {
    const preview = ResultDetailPreview(
      score: 87,
      scoreChange: 12.4,
      validReps: 24,
      repsChange: 17,
      accuracy: 100,
      accuracyChange: 22,
    );

    testWidgets('DETAIL REPORT, the three numbers with their units and '
        'changes, and 상세 리포트 보기; the card and the button open the '
        'report', (tester) async {
      var opened = 0;
      await show(
        tester,
        ResultDetailCard(preview: preview, onOpen: () => opened++),
      );
      expect(find.text('DETAIL REPORT'), findsOneWidget);
      expect(find.text('자세 · 운동 · 변화'), findsOneWidget);
      for (final name in ['자세 점수', '인정', '정확도']) {
        expect(find.text(name), findsOneWidget);
      }
      String said(String value) => tester
          .widget<Text>(
            find.byWidgetPredicate(
              (w) =>
                  w is Text &&
                  (w.textSpan?.toPlainText().startsWith(value) ?? false),
            ),
          )
          .textSpan!
          .toPlainText();
      expect(said('87'), '87\uFFFC점');
      expect(said('24'), '24\uFFFC회');
      expect(said('100'), '100\uFFFC%');
      for (final chip in ['+12점', '+17회', '+22%p']) {
        expect(find.text(chip), findsOneWidget);
      }
      expect(find.text('상세 리포트 보기'), findsOneWidget);
      expect(
        find.bySemanticsLabel('상세 리포트 보기, 자세 점수 87점, 인정 24회, 정확도 100%'),
        findsOneWidget,
      );
      await tester.tap(find.text('상세 리포트 보기'));
      await tester.tap(find.text('DETAIL REPORT'));
      expect(opened, 2);
      final button = tester.widget<ReportWideButton>(
        find.byType(ReportWideButton),
      );
      expect(button.tone, ReportButtonTone.lime);
    });

    testWidgets('while the earlier battles are read, the chips\' row is '
        'kept empty, so the card does not grow when they come', (tester) async {
      await show(
        tester,
        ResultDetailCard(
          preview: const ResultDetailPreview(
            score: 87,
            validReps: 24,
            accuracy: 100,
            comparing: true,
          ),
          onOpen: () {},
        ),
      );
      expect(find.byType(ReportDeltaChip), findsNothing);
      expect(
        find.byKey(const ValueKey('result-detail-chip-room')),
        findsNWidgets(3),
      );
      final waiting = tester.getSize(find.byType(ResultDetailCard)).height;
      await show(
        tester,
        ResultDetailCard(
          preview: const ResultDetailPreview(
            score: 87,
            scoreChange: 12,
            validReps: 24,
            repsChange: 17,
            accuracy: 100,
            accuracyChange: 22,
          ),
          onOpen: () {},
        ),
      );
      expect(
        tester.getSize(find.byType(ResultDetailCard)).height,
        closeTo(waiting, 0.5),
      );
    });

    testWidgets('without earlier battles: no chips', (tester) async {
      await show(
        tester,
        ResultDetailCard(
          preview: const ResultDetailPreview(
            score: 87,
            validReps: 24,
            accuracy: 100,
          ),
          onOpen: () {},
        ),
      );
      expect(find.byType(ReportDeltaChip), findsNothing);
    });

    testWidgets('without a form score: "—" and its chip left out', (
      tester,
    ) async {
      await show(
        tester,
        ResultDetailCard(
          preview: const ResultDetailPreview(
            score: null,
            scoreChange: null,
            validReps: 0,
            repsChange: -3,
            accuracy: null,
          ),
          onOpen: () {},
        ),
      );
      expect(find.text('—', findRichText: true), findsNWidgets(2));
      expect(find.byType(ReportDeltaChip), findsOneWidget);
      expect(find.text('−3회'), findsOneWidget);
      expect(
        find.bySemanticsLabel('상세 리포트 보기, 자세 점수 없음, 인정 0회, 정확도 없음'),
        findsOneWidget,
      );
    });

    testWidgets('a long number fits its third of a 320 screen', (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 780),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(AppSpacing.s20),
                child: ResultDetailCard(
                  preview: const ResultDetailPreview(
                    score: 100,
                    scoreChange: -100,
                    validReps: 12345,
                    repsChange: 12000,
                    accuracy: 100,
                    accuracyChange: -100,
                  ),
                  onOpen: () {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the placeholder while the earlier battles load', () {
    testWidgets('one muted line in a card: no number, no chart', (
      tester,
    ) async {
      await show(tester, const ResultComparisonPlaceholder());
      Finder inside(Finder matching) => find.descendant(
        of: find.byType(ResultComparisonPlaceholder),
        matching: matching,
      );
      final line = tester.widget<Text>(
        find.text(ResultComparisonPlaceholder.text),
      );
      expect(line.style?.color, AppColors.textMuted);
      expect(inside(find.byType(Card)), findsOneWidget);
      expect(inside(find.byType(Text)), findsOneWidget);
      expect(inside(find.textContaining(RegExp(r'\d'))), findsNothing);
      expect(inside(find.byType(ResultRecentCard)), findsNothing);
      expect(
        inside(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is ResultDashedLine,
          ),
        ),
        findsNothing,
      );
    });
  });
}
