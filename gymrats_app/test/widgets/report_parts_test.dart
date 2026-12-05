import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/services/feedback/coach_script.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/character_figure.dart';
import 'package:gymrats_app/widgets/coach_parts.dart';
import 'package:gymrats_app/widgets/report_parts.dart';

Future<void> _pump(WidgetTester tester, Widget child, {double width = 360}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

BoxDecoration _decorationAbove(WidgetTester tester, Finder finder) =>
    tester
            .widget<DecoratedBox>(
              find
                  .ancestor(of: finder, matching: find.byType(DecoratedBox))
                  .first,
            )
            .decoration
        as BoxDecoration;

void main() {
  group('reportSigned (SPEC 1: every number with its unit)', () {
    test('a rise, a fall and no change, rounded, with the unit', () {
      expect(reportSigned(12.4, unit: '점'), '+12점');
      expect(reportSigned(-3, unit: '점'), '−3점');
      expect(reportSigned(0.3, unit: '회'), '0회');
      expect(reportSigned(2.94, decimals: 1, unit: ' kcal'), '+2.9 kcal');
      expect(reportSigned(1012, unit: ' kg'), '+1012 kg');
      expect(reportSigned(22, unit: '%p'), '+22%p');
    });

    test('up only when the rounded value is above zero', () {
      expect(reportUp(0.4), isFalse);
      expect(reportUp(0.6), isTrue);
      expect(reportUp(0.04, decimals: 1), isFalse);
      expect(reportUp(-2), isFalse);
    });
  });

  testWidgets('the section title is a header in Black Han Sans 22 with its '
      'quiet line at the right', (tester) async {
    await _pump(
      tester,
      const ReportSectionTitle('자세 분석', detail: '인정 24 · 무효 0'),
    );
    final title = tester.widget<Text>(find.text('자세 분석'));
    expect(title.style!.fontFamily, AppFonts.headline);
    expect(title.style!.fontSize, 22);
    expect(
      tester.getSemantics(find.text('자세 분석')),
      matchesSemantics(label: '자세 분석', isHeader: true),
    );
    final detail = tester.widget<Text>(find.text('인정 24 · 무효 0'));
    expect(detail.style!.fontSize, 13);
    expect(detail.style!.color, AppColors.textSecondary);
  });

  testWidgets('a small detail is 12', (tester) async {
    await _pump(
      tester,
      const ReportSectionTitle(
        '변화',
        detail: '최근 2경기 · 인정 횟수',
        smallDetail: true,
      ),
    );
    expect(
      tester.widget<Text>(find.text('최근 2경기 · 인정 횟수')).style!.fontSize,
      12,
    );
  });

  testWidgets('a change chip is lime-tinted when it went up, grey otherwise', (
    tester,
  ) async {
    await _pump(
      tester,
      Column(
        children: [
          ReportDeltaChip.of(17, unit: '회'),
          ReportDeltaChip.of(-3, unit: '점'),
        ],
      ),
    );
    expect(
      _decorationAbove(tester, find.text('+17회')).color,
      AppColors.selectedFill,
    );
    expect(
      _decorationAbove(tester, find.text('−3점')).color,
      AppColors.cardHigh,
    );
    expect(
      tester.getSize(find.byType(ReportDeltaChip).first).height,
      greaterThanOrEqualTo(ReportDeltaChip.height),
    );
  });

  testWidgets('the grade pills: 우수 lime, 표준 grey, 부족 amber at 18 % with '
      'an amber edge, 측정 안 됨 white and quiet', (tester) async {
    await _pump(
      tester,
      const Wrap(
        children: [
          ReportGradePill(grade: ReportGrade.high, label: '우수'),
          ReportGradePill(grade: ReportGrade.standard, label: '표준'),
          ReportGradePill(grade: ReportGrade.low, label: '부족'),
          ReportGradePill(grade: ReportGrade.unmeasured, label: '측정 안 됨'),
        ],
      ),
    );
    BoxBorder? edge(String label) =>
        _decorationAbove(tester, find.text(label)).border;
    expect(_decorationAbove(tester, find.text('우수')).color, AppColors.accent);
    expect((edge('우수')! as Border).top.color, AppColors.ink);
    expect(_decorationAbove(tester, find.text('표준')).color, AppColors.cardHigh);
    expect(
      _decorationAbove(tester, find.text('부족')).color,
      AppColors.warning.withValues(alpha: 0.18),
    );
    expect((edge('부족')! as Border).top.color, AppColors.warning);
    expect(_decorationAbove(tester, find.text('측정 안 됨')).color, AppColors.card);
    final quiet = tester.widget<Text>(find.text('측정 안 됨')).style!;
    expect((quiet.fontSize, quiet.color), (11.0, AppColors.textSecondary));
    expect(tester.widget<Text>(find.text('우수')).style!.fontSize, 12);
  });

  testWidgets('a stat tile reads as one line and a long value shrinks to fit '
      'a third of a 320 screen', (tester) async {
    await _pump(
      tester,
      ReportStatTile(
        icon: ReportIcons.dumbbell,
        name: '들어 올린 무게',
        value: '12345',
        unit: 'kg',
        change: ReportDeltaChip.of(1012, unit: ' kg'),
      ),
      width: 96,
    );
    expect(tester.takeException(), isNull);
    expect(
      find.bySemanticsLabel('들어 올린 무게 12345kg, 최근 평균보다 +1012 kg'),
      findsOneWidget,
    );
    expect(find.text('+1012 kg'), findsOneWidget);
    expect(find.byIcon(ReportIcons.dumbbell), findsOneWidget);
  });

  testWidgets('a badge card: an ink box with a lime icon when reached, grey '
      'when not', (tester) async {
    await _pump(
      tester,
      const ReportTileRow(
        children: [
          ReportBadgeCard(
            icon: ReportIcons.target,
            text: '첫 10초 무효 없이 7회',
            achieved: true,
          ),
          ReportBadgeCard(
            icon: ReportIcons.trophy,
            text: '개인 최고까지 3회',
            achieved: false,
          ),
        ],
      ),
    );
    final reached = tester.widget<Icon>(find.byIcon(ReportIcons.target));
    expect(reached.color, AppColors.accent);
    expect(
      _decorationAbove(tester, find.byIcon(ReportIcons.target)).color,
      AppColors.ink,
    );
    final next = tester.widget<Icon>(find.byIcon(ReportIcons.trophy));
    expect(next.color, AppColors.textSecondary);
    expect(
      _decorationAbove(tester, find.byIcon(ReportIcons.trophy)).color,
      AppColors.cardHigh,
    );
    final line = tester.widget<Text>(
      find.text(CoachMarkedText.keepWords('개인 최고까지 3회')),
    );
    expect(line.style!.color, AppColors.textSecondary);
    // Lines break only between words: a joiner between a word's letters.
    expect(line.data, isNot('개인 최고까지 3회'));
    expect(line.data!.replaceAll('⁠', ''), '개인 최고까지 3회');
    expect(find.bySemanticsLabel('아직, 개인 최고까지 3회'), findsOneWidget);
    // Same width side by side.
    final a = tester.getSize(find.byType(ReportBadgeCard).first);
    final b = tester.getSize(find.byType(ReportBadgeCard).last);
    expect(a.width, b.width);
  });

  testWidgets('the head band: ink, white REPORT, the date in grey, back pops', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => const Scaffold(
                  body: ReportHeaderBand(date: '26.11.30(월) 13:52'),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('REPORT')).style!.color,
      AppColors.onInk,
    );
    expect(
      tester.widget<Text>(find.text('26.11.30(월) 13:52')).style!.color,
      AppColors.inactive,
    );
    expect(
      tester.getSize(find.byType(ReportHeaderBand)).height,
      greaterThanOrEqualTo(ReportHeaderBand.height),
    );
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  group('score panel (SPEC 3.1)', () {
    testWidgets('the lime score, a bar filled to the score and the chip', (
      tester,
    ) async {
      await _pump(
        tester,
        const ReportScorePanel(
          tag: 'FORM SCORE',
          line: '스쿼트 · vs ths · 30초',
          score: 87,
          change: 12,
          label: '자세 점수',
        ),
      );
      expect(
        tester.widget<Text>(find.text('87')).style!.color,
        AppColors.accent,
      );
      expect(tester.widget<Text>(find.text('87')).style!.fontSize, 56);
      final fill = tester.widget<FractionallySizedBox>(
        find.byKey(const ValueKey('report-score-fill')),
      );
      expect(fill.widthFactor, closeTo(0.87, 1e-9));
      for (final tick in ['0', '50', '100']) {
        expect(find.text(tick), findsOneWidget);
      }
      expect(
        tester.widget<Text>(find.text('+12점')).style!.color,
        AppColors.accent,
      );
      expect(find.bySemanticsLabel('자세 점수 87점'), findsOneWidget);
      expect(find.bySemanticsLabel('최근 평균보다 +12점'), findsOneWidget);
    });

    testWidgets('a fall is white; without a mean there is no chip', (
      tester,
    ) async {
      await _pump(
        tester,
        const ReportScorePanel(
          tag: 'FORM SCORE',
          line: '',
          score: 60,
          change: -3,
          label: '자세 점수',
        ),
      );
      expect(
        tester.widget<Text>(find.text('−3점')).style!.color,
        AppColors.onInk,
      );
      await _pump(
        tester,
        const ReportScorePanel(
          tag: 'FORM SCORE',
          line: '',
          score: 60,
          change: null,
          label: '자세 점수',
        ),
      );
      expect(find.textContaining('점', findRichText: false), findsOneWidget);
    });

    testWidgets('without a score: "—" and no bar', (tester) async {
      await _pump(
        tester,
        const ReportScorePanel(
          tag: 'FORM SCORE',
          line: '',
          score: null,
          change: null,
          label: '자세 점수',
        ),
      );
      expect(find.text('—'), findsOneWidget);
      expect(find.byKey(const ValueKey('report-score-fill')), findsNothing);
      expect(find.text('50'), findsNothing);
      expect(find.bySemanticsLabel('자세 점수 없음'), findsOneWidget);
    });
  });

  testWidgets('the coach bubble: the played character\'s face, its name and '
      'the marked line', (tester) async {
    await _pump(
      tester,
      const ReportCoachBubble(
        characterId: 'seal',
        name: '물렁범',
        pieces: [CoachPiece('24번 모두', marked: true), CoachPiece(' 인정받았다범!')],
      ),
    );
    expect(
      tester.widget<CharacterFigure>(find.byType(CharacterFigure)).characterId,
      'seal',
    );
    expect(find.text('물렁범'), findsOneWidget);
    expect(
      tester.widget<CoachMarkedText>(find.byType(CoachMarkedText)).pieces.first,
      const CoachPiece('24번 모두', marked: true),
    );
    expect(find.bySemanticsLabel('물렁범, 24번 모두 인정받았다범!'), findsOneWidget);
    expect(tester.getSize(find.byType(ReportFace)), const Size.square(52));
  });

  testWidgets('the wide buttons: ink 50 high with white words, lime and '
      'white 46 with an ink edge; a tap acts', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      Column(
        children: [
          ReportWideButton(
            label: '자세 분석 자세히 보기',
            onPressed: () => taps++,
            tone: ReportButtonTone.ink,
          ),
          ReportWideButton(
            label: '상세 리포트 보기',
            onPressed: () => taps++,
            tone: ReportButtonTone.lime,
          ),
          ReportWideButton(
            label: '버티기 리포트',
            onPressed: () => taps++,
            tone: ReportButtonTone.white,
          ),
        ],
      ),
    );
    // The drawn button; Material pads its tap target to 48 around it.
    Material drawn(int i) => tester.widget<Material>(
      find
          .descendant(
            of: find.byType(ReportWideButton).at(i),
            matching: find.byType(Material),
          )
          .first,
    );
    Size size(int i) => tester.getSize(
      find
          .descendant(
            of: find.byType(ReportWideButton).at(i),
            matching: find.byType(Material),
          )
          .first,
    );
    BorderSide side(int i) => (drawn(i).shape! as RoundedRectangleBorder).side;
    expect(size(0).height, ReportWideButton.inkHeight);
    expect(size(1).height, ReportWideButton.height);
    expect(size(2).height, ReportWideButton.height);
    expect(drawn(0).color, AppColors.ink);
    expect(side(0), BorderSide.none);
    expect(drawn(1).color, AppColors.accent);
    expect(drawn(2).color, AppColors.card);
    for (final i in [1, 2]) {
      expect((side(i).color, side(i).width), (AppColors.ink, 2.0));
    }
    expect(
      tester.widget<Text>(find.text('자세 분석 자세히 보기')).style!.color,
      AppColors.onInk,
    );
    expect(
      tester.widget<Text>(find.text('버티기 리포트')).style!.color,
      AppColors.ink,
    );
    await tester.tap(find.text('자세 분석 자세히 보기'));
    await tester.tap(find.text('상세 리포트 보기'));
    await tester.tap(find.text('버티기 리포트'));
    expect(taps, 3);
    expect(find.byIcon(ReportIcons.arrow), findsNWidgets(3));
  });

  testWidgets('a section is a white band 20 inside', (tester) async {
    await _pump(tester, const ReportSection(child: SizedBox(height: 10)));
    expect(
      tester.widget<ColoredBox>(find.byType(ColoredBox).last).color,
      AppColors.card,
    );
    expect(tester.getSize(find.byType(ReportSection)), const Size(360, 50));
  });

  testWidgets('a stat tile with a grade pill instead of a chip reads its '
      'grade, in the given value style', (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => ReportStatTile(
          icon: ReportIcons.clock,
          name: '유지율',
          value: '91',
          unit: '%',
          grade: const ReportGradePill(grade: ReportGrade.high, label: '우수'),
          valueStyle: Theme.of(context).textTheme.archiveScore,
        ),
      ),
      width: 110,
    );
    expect(find.bySemanticsLabel('유지율 91%, 우수'), findsOneWidget);
    expect(find.text('우수'), findsOneWidget);
    expect(find.byType(ReportDeltaChip), findsNothing);
    final value = tester.widget<Text>(find.byType(Text).at(1));
    expect(value.textSpan!.toPlainText(), contains('91'));
  });

  group("at 320 wide with text at 1.3x, in the app's fonts (SPEC 1)", () {
    setUpAll(() async {
      for (final (family, files) in [
        (AppFonts.number, ['Oxanium-Bold.ttf', 'Oxanium-ExtraBold.ttf']),
        (AppFonts.headline, ['BlackHanSans-Regular.ttf']),
        (
          AppFonts.body,
          [
            'IBMPlexSansKR-Regular.ttf',
            'IBMPlexSansKR-Medium.ttf',
            'IBMPlexSansKR-SemiBold.ttf',
            'IBMPlexSansKR-Bold.ttf',
          ],
        ),
      ]) {
        final loader = FontLoader(family);
        for (final file in files) {
          final bytes = File('assets/fonts/$file').readAsBytesSync();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
        }
        await loader.load();
      }
    });

    Future<void> narrow(WidgetTester tester, Widget child) => tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 320, child: child),
            ),
          ),
        ),
      ),
    );

    bool cut(WidgetTester tester, String words) => tester
        .renderObject<RenderParagraph>(find.text(words))
        .didExceedMaxLines;

    testWidgets('the head band keeps the whole date', (tester) async {
      await narrow(tester, const ReportHeaderBand(date: '26.11.30(월) 13:52'));
      expect(tester.takeException(), isNull);
      expect(cut(tester, '26.11.30(월) 13:52'), isFalse);
      expect(cut(tester, 'REPORT'), isFalse);
      // The back icon is centred 34 from the edge, as the design's.
      expect(tester.getCenter(find.byIcon(Icons.chevron_left_rounded)).dx, 34);
    });

    testWidgets("a section title's line stays one line beside the title", (
      tester,
    ) async {
      await narrow(
        tester,
        const Padding(
          padding: EdgeInsets.all(20),
          child: ReportSectionTitle(
            '변화',
            detail: '최근 5경기 · 인정 횟수',
            smallDetail: true,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(cut(tester, '최근 5경기 · 인정 횟수'), isFalse);
      final line = tester.getSize(find.text('최근 5경기 · 인정 횟수'));
      final title = tester.getSize(find.text('변화'));
      expect(line.height, lessThan(title.height));
    });
  });
}
