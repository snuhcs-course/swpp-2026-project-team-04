import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/report_charts.dart';
import 'package:gymrats_app/widgets/report_parts.dart';

Future<void> _pump(WidgetTester tester, Widget child, {double width = 320}) =>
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

ReportTrendPainter _trend(
  List<num> values, {
  int decimals = 0,
  String unit = '회',
  TextScaler scaler = TextScaler.noScaling,
}) => ReportTrendPainter(
  values: values,
  labels: [
    for (var i = 0; i < values.length; i++)
      i == values.length - 1 ? '이번' : '11.${20 + i}',
  ],
  unit: unit,
  decimals: decimals,
  tickStyle: const TextStyle(fontSize: 10),
  firstStyle: const TextStyle(fontSize: 12),
  lastStyle: const TextStyle(fontSize: 15),
  dateStyle: const TextStyle(fontSize: 11),
  nowStyle: const TextStyle(fontSize: 11),
  meanStyle: const TextStyle(fontSize: 10),
  textScaler: scaler,
);

void main() {
  group('a part of the form as a row (SPEC 3.2)', () {
    testWidgets('the bar fills to the value in its grade\'s color with an ink '
        'edge, the mean mark sits at the mean, the change at the right', (
      tester,
    ) async {
      await _pump(
        tester,
        const ReportAxisRow(
          name: '깊이',
          value: 0.96,
          grade: ReportGrade.high,
          gradeLabel: '우수',
          mean: 0.99,
          change: -3,
        ),
      );
      final track = tester.getRect(
        find.ancestor(
          of: find.byKey(const ValueKey('report-axis-fill')),
          matching: find.byType(Stack),
        ),
      );
      final fill = tester.getRect(
        find.byKey(const ValueKey('report-axis-fill')),
      );
      expect(fill.width, closeTo(track.width * 0.96, 0.01));
      expect(fill.height, ReportAxisRow.barHeight);
      final box =
          tester
                  .widget<DecoratedBox>(
                    find.byKey(const ValueKey('report-axis-fill')),
                  )
                  .decoration
              as BoxDecoration;
      expect(box.color, AppColors.accent);
      expect(box.border, Border.all(color: AppColors.ink, width: 1.5));
      final mark = tester.getRect(
        find.byKey(const ValueKey('report-axis-mean')),
      );
      expect(mark.center.dx - track.left, closeTo(track.width * 0.99, 0.01));
      expect(mark.height, 20);
      expect(find.text('▼ 3'), findsOneWidget);
      expect(find.text('우수'), findsOneWidget);
      expect(find.bySemanticsLabel('깊이 우수, 최근 평균보다 3 낮음'), findsOneWidget);
    });

    testWidgets('표준 is grey and 부족 amber; without earlier battles no mark '
        'and no change', (tester) async {
      await _pump(
        tester,
        const Column(
          children: [
            ReportAxisRow(
              name: '깊이',
              value: 0.34,
              grade: ReportGrade.low,
              gradeLabel: '부족',
            ),
            ReportAxisRow(
              name: '후반 유지력',
              value: 0.6,
              grade: ReportGrade.standard,
              gradeLabel: '표준',
            ),
          ],
        ),
      );
      final fills = tester
          .widgetList<DecoratedBox>(
            find.byKey(const ValueKey('report-axis-fill')),
          )
          .map((b) => (b.decoration as BoxDecoration).color);
      expect(fills, [AppColors.warning, AppColors.inactive]);
      expect(find.byKey(const ValueKey('report-axis-mean')), findsNothing);
      expect(find.textContaining('▲'), findsNothing);
      expect(find.bySemanticsLabel('깊이 부족'), findsOneWidget);
    });

    testWidgets('not measured: a hatched bar, a grey name, 측정 안 됨', (
      tester,
    ) async {
      await _pump(
        tester,
        const ReportAxisRow(
          name: '좌우 균형',
          value: null,
          grade: ReportGrade.unmeasured,
          gradeLabel: '측정 안 됨',
        ),
      );
      expect(find.byKey(const ValueKey('report-axis-hatch')), findsOneWidget);
      expect(find.byKey(const ValueKey('report-axis-fill')), findsNothing);
      expect(
        tester.widget<Text>(find.text('좌우 균형')).style!.color,
        AppColors.inactive,
      );
      expect(find.text('측정 안 됨'), findsOneWidget);
    });

    test('the change words: ▲, ▼ and 평균; and as heard', () {
      expect(ReportAxisRow.changeText(22), '▲ 22');
      expect(ReportAxisRow.changeText(-3), '▼ 3');
      expect(ReportAxisRow.changeText(0), '평균');
      expect(ReportAxisRow.wordsOf('정확도', '우수', 22), '정확도 우수, 최근 평균보다 22 높음');
      expect(ReportAxisRow.wordsOf('깊이', '부족', 0), '깊이 부족, 최근 평균과 같음');
      expect(ReportAxisRow.wordsOf('깊이', '부족', null), '깊이 부족');
    });

    testWidgets('the legend: a lime swatch for this battle, a grey mark for '
        'the mean', (tester) async {
      await _pump(tester, const ReportAxisLegend(meanLabel: '최근 5경기 평균'));
      expect(find.text('이번 경기'), findsOneWidget);
      expect(find.text('최근 5경기 평균'), findsOneWidget);
    });

    test('the hatch paints white, then grey stripes', () {
      expect(
        (Canvas c) => const ReportHatchPainter().paint(c, const Size(100, 12)),
        paints
          ..rect(color: AppColors.card)
          ..line(color: AppColors.cardHigh, strokeWidth: 6),
      );
    });
  });

  group('the trend chart (SPEC 3.6)', () {
    test('the top tick is the highest value rounded up to ten, at least '
        'ten (SPEC 3.6); four ticks from 0, written rounded', () {
      expect(ReportTrendPainter.topOf(24), 30);
      expect(ReportTrendPainter.topOf(30), 30);
      expect(ReportTrendPainter.topOf(31), 40);
      expect(ReportTrendPainter.topOf(0), 10);
      expect(ReportTrendPainter.topOf(5.4), 10);
      expect(_trend([12, 47]).texts.take(4), ['0', '17', '33', '50']);
      expect(_trend([3, 5]).tickValues.last, 10);
    });

    test("two points sit at the design's 80 and 270 of 320; more start at "
        '48 so seven dates have room; any width scales them', () {
      expect(ReportTrendPainter.xOf(0, 2, 320), 80);
      expect(ReportTrendPainter.xOf(1, 2, 320), 270);
      // Three or four from 70 (RpH's four: 70, 136.7, 203.3, 270).
      for (final (i, x) in [(0, 70.0), (1, 136.7), (2, 203.3), (3, 270.0)]) {
        expect(ReportTrendPainter.xOf(i, 4, 320), closeTo(x, 0.05));
      }
      expect(ReportTrendPainter.xOf(0, 3, 320), 70);
      expect(ReportTrendPainter.xOf(1, 3, 320), 170);
      // Five to seven from 48.
      expect(ReportTrendPainter.xOf(0, 5, 320), 48);
      expect(ReportTrendPainter.xOf(0, 7, 320), 48);
      expect(ReportTrendPainter.xOf(6, 7, 320), 270);
      expect(ReportTrendPainter.xOf(3, 7, 320), 159);
      expect(ReportTrendPainter.xOf(1, 2, 640), 540);
    });

    test('seven names at 280 wide with 1.3x text: none touch, the long ones '
        'shrink, all inside the chart', () {
      final places = _trend([
        3,
        15,
        9,
        22,
        18,
        30,
        24,
      ], scaler: const TextScaler.linear(1.3)).namePlaces(280);
      expect(places, hasLength(7));
      for (var i = 1; i < places.length; i++) {
        expect(
          places[i].$1.left - places[i - 1].$1.right,
          greaterThanOrEqualTo(0),
          reason: 'name $i',
        );
      }
      expect(places.any((p) => p.$2 < 1), isTrue);
      for (final (rect, _) in places) {
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(280));
      }
      // Two names keep their full size.
      expect(
        _trend([7, 24]).namePlaces(320).map((p) => p.$2),
        everyElement(1.0),
      );
    });

    test('y: 0 at 128, the top tick at 16', () {
      expect(ReportTrendPainter.yOf(0, 30), 128);
      expect(ReportTrendPainter.yOf(30, 30), 16);
      expect(ReportTrendPainter.yOf(24, 30), closeTo(38.4, 0.01));
    });

    test('the ink line, white dots, and this battle a bigger lime dot', () {
      expect(
        (Canvas c) => _trend([7, 24]).paint(c, const Size(320, 150)),
        paints
          ..circle(
            x: 80,
            y: ReportTrendPainter.yOf(7, 30),
            radius: 5,
            color: AppColors.card,
          )
          ..circle(x: 80, radius: 5, color: AppColors.ink)
          ..circle(x: 270, radius: 7, color: AppColors.accent)
          ..circle(x: 270, radius: 7, color: AppColors.ink),
      );
    });

    test('only the first and this battle are written, with the unit; the '
        'mean is named "평균 N" with its unit', () {
      final written = _trend([7, 12, 9, 24]).texts;
      expect(written.where((w) => w.endsWith('회') && !w.startsWith('평균')), [
        '7회',
        '24회',
      ]);
      expect(written, contains('평균 13회'));
      // The ticks and the names under the points.
      expect(written, containsAll(['0', '10', '20', '30']));
      expect(written, containsAll(['11.20', '11.21', '11.22', '이번']));
    });

    test('a list of doubles (a hold\'s seconds) draws as well as one of '
        'ints', () {
      final painter = _trend(<double>[18.2, 24.6], decimals: 1, unit: '초');
      expect(painter.tickValues.last, 30);
      expect(
        (Canvas c) => painter.paint(c, const Size(320, 150)),
        paints
          ..circle(x: 80, radius: 5, color: AppColors.card)
          ..circle(x: 80, radius: 5, color: AppColors.ink)
          ..circle(x: 270, radius: 7, color: AppColors.accent),
      );
    });

    test("a hold's seconds keep one decimal", () {
      final written = _trend([18.2, 24.6], decimals: 1, unit: '초').texts;
      expect(written, containsAll(['18.2초', '24.6초', '평균 21.4초']));
    });

    test('"평균 N" sits over the line at the right, else under it, else over '
        'it at the left, never on a dot or a value', () {
      const label = Size(50, 12);
      final over = ReportTrendPainter.meanLabelAt(
        label: label,
        meanY: 80,
        width: 320,
        taken: const [],
      );
      expect(over, const Offset(270, 64));
      final under = ReportTrendPainter.meanLabelAt(
        label: label,
        meanY: 80,
        width: 320,
        taken: [const Offset(280, 60) & const Size(10, 10)],
      );
      expect(under, const Offset(270, 84));
      final left = ReportTrendPainter.meanLabelAt(
        label: label,
        meanY: 80,
        width: 320,
        taken: [
          const Offset(280, 60) & const Size(10, 10),
          const Offset(280, 86) & const Size(10, 10),
        ],
      );
      expect(left, const Offset(ReportTrendPainter.tickColumn, 64));
    });

    testWidgets('seven battles at 320 with large text: nothing overflows', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: SizedBox(
                width: 280,
                child: Column(
                  children: [
                    const ReportTrendChart(
                      values: [3, 15, 9, 22, 18, 30, 24],
                      labels: [
                        '11.20',
                        '11.21',
                        '11.22',
                        '11.23',
                        '11.24',
                        '11.25',
                        '이번',
                      ],
                      unit: '회',
                    ),
                    ReportTrendTable(
                      dates: const [
                        '11.20',
                        '11.21',
                        '11.22',
                        '11.23',
                        '11.24',
                        '11.25',
                        '이번',
                      ],
                      rows: [
                        ('자세 점수', List.filled(7, '100점')),
                        ('경기 시간', List.filled(7, '30초')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('the trend table', () {
    testWidgets('the head row: 항목, the dates and 이번; this battle in '
        'Oxanium 800 ink, the others grey; columns 70 wide', (tester) async {
      await _pump(
        tester,
        const ReportTrendTable(
          dates: ['11.29', '이번'],
          rows: [
            ('자세 점수', ['75점', '87점']),
            ('경기 시간', ['13초', '30초']),
          ],
        ),
      );
      expect(find.text('항목'), findsOneWidget);
      expect(find.text('11.29'), findsOneWidget);
      expect(find.text('이번'), findsOneWidget);
      final now = tester.widget<Text>(find.text('87점')).style!;
      expect((now.fontWeight, now.color), (FontWeight.w800, AppColors.ink));
      final before = tester.widget<Text>(find.text('75점')).style!;
      expect(before.color, AppColors.textSecondary);
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('87점'),
                    matching: find.byType(SizedBox),
                  )
                  .first,
            )
            .width,
        ReportTrendTable.column,
      );
    });
  });

  // Phone check 12/3: with six battles the names broke mid-word ('자세 점 /
  // 수', '경기 시 / 간').
  group('the trend table\'s names on one line (phone check 12/3)', () {
    Future<void> showTable(
      WidgetTester tester, {
      required double width,
      required double scale,
      required int battles,
    }) async {
      tester.view.physicalSize = Size(width, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ListView(
              children: [
                ReportSection(
                  child: ReportTrendTable(
                    dates: [
                      for (var i = 0; i < battles - 1; i++) '11.${20 + i}',
                      '이번',
                    ],
                    rows: [
                      ('자세 점수', [for (var i = 0; i < battles; i++) '100점']),
                      ('경기 시간', [for (var i = 0; i < battles; i++) '30초']),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    for (final width in [360.0, 380.0]) {
      for (final scale in [1.0, 1.3]) {
        for (final battles in [2, 6, 7]) {
          testWidgets('$width wide, ${scale}x text, $battles battles: each '
              'name on one line, before the first cell; the columns line '
              'up', (tester) async {
            await showTable(
              tester,
              width: width,
              scale: scale,
              battles: battles,
            );
            expect(tester.takeException(), isNull);
            final head = tester.getRect(find.text('항목'));
            for (final name in ['항목', '자세 점수', '경기 시간']) {
              final text = tester.widget<Text>(find.text(name));
              expect((text.maxLines, text.softWrap), (1, false), reason: name);
              final shown = tester.getRect(find.text(name));
              // One line, whole: as high and as wide as the name laid out
              // on one line.
              final paragraph = tester.renderObject<RenderParagraph>(
                find.text(name),
              );
              final line = TextPainter(
                text: paragraph.text,
                textDirection: TextDirection.ltr,
                textScaler: paragraph.textScaler,
                maxLines: 1,
              )..layout();
              expect(
                paragraph.size.height,
                closeTo(line.height, 0.5),
                reason: name,
              );
              expect(
                paragraph.size.width,
                greaterThanOrEqualTo(line.width - 0.5),
                reason: name,
              );
              line.dispose();
              expect(shown.left, closeTo(head.left, 0.5), reason: name);
              final first = tester.getRect(
                find
                    .ancestor(
                      of: find.text(name == '항목' ? '11.20' : '100점').first,
                      matching: find.byType(SizedBox),
                    )
                    .first,
              );
              expect(
                shown.right,
                lessThanOrEqualTo(first.left + 0.01),
                reason: name,
              );
              // At 1x the names keep their size; larger text shrinks them a
              // little at most.
              final ratio = shown.width / tester.getSize(find.text(name)).width;
              expect(
                ratio,
                scale == 1 ? closeTo(1, 0.001) : greaterThan(0.8),
                reason: name,
              );
            }
            // Every column's cells share one centre.
            final heads = [
              for (var i = 0; i < battles - 1; i++)
                tester.getCenter(find.text('11.${20 + i}')).dx,
              tester.getCenter(find.text('이번')).dx,
            ];
            final score = [
              for (final e in find.text('100점').evaluate())
                tester.getCenter(find.byElementPredicate((x) => x == e)).dx,
            ];
            final time = [
              for (final e in find.text('30초').evaluate())
                tester.getCenter(find.byElementPredicate((x) => x == e)).dx,
            ];
            for (var i = 0; i < battles; i++) {
              expect(score[i], closeTo(heads[i], 0.5), reason: 'column $i');
              expect(time[i], closeTo(heads[i], 0.5), reason: 'column $i');
            }
          });
        }
      }
    }
  });

  group('10초 구간 rows (SPEC 4.2)', () {
    testWidgets('counted in green, turned down in amber after it, on a bar '
        '1.1 times the busiest part; the count with 회', (tester) async {
      await _pump(
        tester,
        const ReportSplitRows(
          names: ['0–10초', '10–20초', '20–30초'],
          valid: [7, 9, 8],
          invalid: [0, 1, 0],
        ),
      );
      double width(String key) =>
          tester.getSize(find.byKey(ValueKey(key))).width;
      final track = tester
          .getSize(find.byKey(const ValueKey('report-split-track-1')))
          .width;
      final full = 10 * ReportSplitRows.headroom;
      expect(width('report-split-valid-1'), closeTo(track * 9 / full, 0.5));
      expect(width('report-split-invalid-1'), closeTo(track * 1 / full, 0.5));
      expect(width('report-split-invalid-0'), 0);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('report-split-invalid-1')))
            .dx,
        closeTo(
          tester
              .getTopRight(find.byKey(const ValueKey('report-split-valid-1')))
              .dx,
          0.01,
        ),
      );
      expect(find.text('0–10초'), findsOneWidget);
      expect(find.text('9\uFFFC회', findRichText: true), findsOneWidget);
      expect(
        tester
            .getSize(find.byKey(const ValueKey('report-split-valid-0')))
            .height,
        ReportSplitRows.barHeight,
      );
      // The fill (green and amber together) rounds 6 at its end, as Rp10B.
      final fill = find.byKey(const ValueKey('report-split-fill-1'));
      expect(
        tester.widget<ClipRRect>(fill).borderRadius,
        const BorderRadius.all(Radius.circular(AppRadius.bar)),
      );
      expect(
        tester.getSize(fill).width,
        closeTo(
          width('report-split-valid-1') + width('report-split-invalid-1'),
          0.01,
        ),
      );
    });

    testWidgets('the legend: green 인정, amber 무효', (tester) async {
      await _pump(
        tester,
        const ReportSwatchLegend(
          items: [(AppColors.statusGood, '인정'), (AppColors.warning, '무효')],
        ),
      );
      expect(find.text('인정'), findsOneWidget);
      expect(find.text('무효'), findsOneWidget);
    });
  });

  group('the depth bars (SPEC 4.3)', () {
    test('the top tick rounds the deepest up to 0.5, at least 0.5', () {
      expect(ReportDepthPainter.topOf([1.31, 1.44, null]), 1.5);
      expect(ReportDepthPainter.topOf([0.2]), 0.5);
      expect(ReportDepthPainter.topOf([null]), 0.5);
      expect(ReportDepthPainter.topOf([1.5]), 1.5);
    });

    test('the reps named under the bars: 1, every sixth and the last; '
        'fewer when they would touch', () {
      // 24 reps at the design's 286 / 24 slot.
      expect(ReportDepthPainter.namedReps(24, 286 / 24), [1, 6, 12, 18, 24]);
      // 7 reps: 1, 6 and 7 would put 6 and 7 one slot apart.
      expect(ReportDepthPainter.namedReps(7, 10), [1, 7]);
      expect(ReportDepthPainter.namedReps(7, 40), [1, 6, 7]);
      expect(ReportDepthPainter.namedReps(1, 40), [1]);
      expect(ReportDepthPainter.namedReps(0, 40), isEmpty);
    });

    test('a bar per rep with a depth: counted green, turned down amber; the '
        "mean as an ink line", () {
      final painter = ReportDepthPainter(
        depths: const [1.2, null, 0.6, 1.4],
        counted: const [true, true, false, true],
        mean: 1.3,
        tickStyle: const TextStyle(fontSize: 10),
        meanStyle: const TextStyle(fontSize: 10),
      );
      // The design's area: x 30 to 316 for 320, so a slot of 71.5 here.
      const size = Size(320, ReportDepthChart.height);
      const slot = (316 - 30) / 4;
      final top = ReportDepthPainter.topOf(painter.depths);
      double y(double v) =>
          ReportDepthPainter.bottom -
          (ReportDepthPainter.bottom - ReportDepthPainter.top) * v / top;
      expect(
        (Canvas c) => painter.paint(c, size),
        paints
          ..rrect(
            color: AppColors.statusGood,
            rrect: RRect.fromRectAndCorners(
              Rect.fromLTRB(30 + 2, y(1.2), 30 + slot - 2, 140),
              topLeft: const Radius.circular(2.5),
              topRight: const Radius.circular(2.5),
            ),
          )
          ..rrect(color: AppColors.warning)
          ..rrect(color: AppColors.statusGood)
          ..line(
            color: AppColors.ink,
            strokeWidth: 1.5,
            p1: Offset(30, y(1.3)),
            p2: Offset(316, y(1.3)),
          ),
      );
    });

    testWidgets('it is heard by its label and keeps its height', (
      tester,
    ) async {
      await _pump(
        tester,
        const ReportDepthChart(
          depths: [1.2, 1.4],
          counted: [true, true],
          mean: 1.3,
          semanticsLabel: '회마다 가장 깊이 앉은 값, 평균 1.30배',
        ),
      );
      expect(
        tester.getSize(find.byType(ReportDepthChart)).height,
        ReportDepthChart.height,
      );
      expect(find.bySemanticsLabel('회마다 가장 깊이 앉은 값, 평균 1.30배'), findsOneWidget);
    });
  });
}
