import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/game_score.dart';
import 'package:gymrats_app/models/arcade_stage.dart';
import 'package:gymrats_app/models/hold_record.dart';
import 'package:gymrats_app/models/match_record.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/archive_chart.dart';
import 'package:gymrats_app/widgets/archive_match_row.dart';

import 'battle_test_support.dart';

MatchRecord _battle({
  int mine = 18,
  int theirs = 12,
  int? score = 185,
  GameEnd? end = GameEnd.timeUp,
  bool? online = false,
  bool left = false,
  ExerciseType exercise = ExerciseType.pushUp,
  DateTime? at,
}) => MatchRecord(
  exercise: exercise,
  opponentName: '러너',
  myReps: mine,
  opponentReps: theirs,
  myScore: score,
  opponentScore: score == null ? null : 100,
  playedAt: at ?? DateTime(2026, 11, 24, 16, 4),
  gameEnd: end,
  isOnline: online,
  opponentLeft: left,
);

Future<void> _show(
  WidgetTester tester,
  Widget child, {
  double width = 412,
  double sides = 0,
}) {
  tester.view.physicalSize = Size(width, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: ListView(
          padding: EdgeInsets.symmetric(horizontal: sides),
          children: [child],
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadBattleFonts);

  group('the words (P13, draft C)', () {
    test('the chip: 승, KO승, 패, KO패, 무', () {
      expect(ArchiveMatchRow.chipLabel(_battle()), '승');
      expect(ArchiveMatchRow.chipLabel(_battle(end: GameEnd.ko)), 'KO승');
      expect(ArchiveMatchRow.chipLabel(_battle(mine: 3)), '패');
      expect(
        ArchiveMatchRow.chipLabel(_battle(mine: 3, end: GameEnd.ko)),
        'KO패',
      );
      expect(ArchiveMatchRow.chipLabel(_battle(mine: 12)), '무');
    });

    test('the title names the opponent (A18 spec 5: vs 닉네임)', () {
      expect(ArchiveMatchRow.titleLine(_battle()), 'vs 러너');
      expect(
        ArchiveMatchRow.titleLine(_battle(exercise: ExerciseType.squat)),
        'vs 러너',
      );
    });

    test('an arcade battle is named by its stage, without the opponent', () {
      MatchRecord arcade(String name, ExerciseType exercise) => MatchRecord(
        exercise: exercise,
        opponentName: name,
        myReps: 7,
        opponentReps: 3,
      );
      expect(
        ArchiveMatchRow.titleLine(arcade('STAGE 8 · 물렁범', ExerciseType.pushUp)),
        'STAGE 8',
      );
      expect(
        ArchiveMatchRow.titleLine(
          arcade('STAGE 6 R2 · 물렁범', ExerciseType.squat),
        ),
        'STAGE 6 R2',
      );
      // The exercise is in the line under it.
      expect(
        ArchiveMatchRow.detailLine(
          arcade('STAGE 6 R2 · 물렁범', ExerciseType.squat),
        ),
        '스쿼트',
      );
    });

    test('the detail (A18 spec 5): the exercise, the kind when known, the '
        'time, the opponent leaving', () {
      expect(ArchiveMatchRow.detailLine(_battle()), '푸쉬업 · 아케이드 · 16:04');
      expect(
        ArchiveMatchRow.detailLine(_battle(online: true, left: true)),
        '푸쉬업 · 온라인 · 16:04 · 상대 나감',
      );
      expect(ArchiveMatchRow.detailLine(_battle(online: null)), '푸쉬업 · 16:04');
      expect(
        ArchiveMatchRow.detailLine(
          const MatchRecord(
            exercise: ExerciseType.pushUp,
            opponentName: 'RepBot',
            myReps: 1,
            opponentReps: 0,
          ),
        ),
        '푸쉬업',
      );
    });

    test('the score in points, or the reps for a battle without one', () {
      expect(ArchiveMatchRow.scoreWords(_battle()), '185점');
      expect(ArchiveMatchRow.scoreWords(_battle(score: null)), '18회');
    });

    test('the day: 오늘 and 어제 with the date and weekday, else the date', () {
      final now = DateTime(2026, 11, 24, 21);
      expect(
        ArchiveDayHeader.dayLine(DateTime(2026, 11, 24), now),
        '오늘 · 11.24 (화)',
      );
      expect(
        ArchiveDayHeader.dayLine(DateTime(2026, 11, 23), now),
        '어제 · 11.23 (월)',
      );
      expect(
        ArchiveDayHeader.dayLine(DateTime(2026, 11, 21), now),
        '11.21 (토)',
      );
      // Across a month's turn.
      expect(
        ArchiveDayHeader.dayLine(DateTime(2026, 11, 30), DateTime(2026, 12, 1)),
        '어제 · 11.30 (월)',
      );
    });
  });

  group('the row', () {
    testWidgets('shows the chip, title, detail, score with its unit and the '
        'reps; one tappable node for a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await _show(
        tester,
        ArchiveMatchRow(match: _battle(), onTap: () => taps++),
      );
      expect(find.text('승'), findsOneWidget);
      expect(find.text('vs 러너'), findsOneWidget);
      expect(find.text('푸쉬업 · 아케이드 · 16:04'), findsOneWidget);
      expect(find.text('185 점', findRichText: true), findsOneWidget);
      // The reps under the score without 인정 (A18 spec 5); heard with it.
      expect(find.text('18회'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(ArchiveMatchRow)),
        isSemantics(
          label: '승\nvs 러너\n푸쉬업 · 아케이드 · 16:04\n185점\n인정 18회',
          hasTapAction: true,
        ),
      );
      // The exercise's picture on the left.
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is ArchivePictogramView &&
              w.pictogram == ArchivePictogram.pushUp,
        ),
        findsOneWidget,
      );
      await tester.tap(find.byType(ArchiveMatchRow));
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(ArchiveMatchRow)).height,
        greaterThanOrEqualTo(ArchiveMatchRow.minHeight),
      );
      semantics.dispose();
    });

    testWidgets('a battle without a score shows its reps with 회 and no '
        'reps line', (tester) async {
      await _show(tester, ArchiveMatchRow(match: _battle(score: null)));
      expect(find.text('18 회', findRichText: true), findsOneWidget);
      expect(find.text('18회'), findsNothing);
      expect(find.textContaining('인정'), findsNothing);
    });

    testWidgets('개인 최고 as a crown beside the title only with a gain '
        '(A18 spec 5)', (tester) async {
      await _show(tester, ArchiveMatchRow(match: _battle(), bestGain: 55));
      expect(find.byKey(const ValueKey('archive-best-badge')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('archive-best-badge')),
          matching: find.byWidgetPredicate(
            (w) =>
                w is ArchivePictogramView &&
                w.pictogram == ArchivePictogram.crown,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('개인 최고, 최고 기록 55점 경신')),
        findsOneWidget,
      );
      await _show(tester, ArchiveMatchRow(match: _battle()));
      expect(find.byKey(const ValueKey('archive-best-badge')), findsNothing);
    });

    testWidgets('the result cell (A18 spec 5): 승 and KO승 lime, 패 and KO패 '
        'pink, 무 as before', (tester) async {
      Color cell(String word) =>
          (tester
                      .widget<Container>(
                        find
                            .ancestor(
                              of: find.text(word),
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration!
                  as BoxDecoration)
              .color!;
      for (final (battle, word, color) in [
        (_battle(), '승', AppColors.accent),
        (_battle(end: GameEnd.ko), 'KO승', AppColors.accent),
        (_battle(mine: 3), '패', AppColors.opponent),
        (_battle(mine: 3, end: GameEnd.ko), 'KO패', AppColors.opponent),
        (_battle(mine: 12), '무', AppColors.facetLight),
      ]) {
        await _show(tester, ArchiveMatchRow(match: battle));
        expect(cell(word), color, reason: word);
      }
    });

    for (final (width, scale) in [(360.0, 1.3), (360.0, 2.0), (320.0, 2.0)]) {
      testWidgets('a long opponent name, a 4-digit score and the crown fit a '
          '${width.toInt()} wide phone with the page\'s sides at ${scale}x '
          'text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _show(
          tester,
          ArchiveMatchRow(
            match: MatchRecord(
              exercise: ExerciseType.squat,
              opponentName: '아주아주긴닉네임을가진상대선수',
              myReps: 18,
              opponentReps: 12,
              myScore: 1850,
              opponentScore: 100,
              playedAt: DateTime(2026, 11, 24, 16, 4),
              gameEnd: GameEnd.ko,
              isOnline: true,
              opponentLeft: true,
            ),
            bestGain: 120,
          ),
          width: width,
          sides: 20,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the score keeps its own size on a 360 phone with the page\'s '
      'sides, and grows with the text size there', (tester) async {
    Future<double> scoreWidth(double width, double scale) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _show(
        tester,
        ArchiveMatchRow(match: _battle()),
        width: width,
        sides: 20,
      );
      return tester.getRect(find.text('185 점', findRichText: true)).width;
    }

    final wide = await scoreWidth(412, 1);
    expect(await scoreWidth(360, 1), closeTo(wide, 0.01));
    expect(await scoreWidth(360, 1.3), greaterThan(wide));
  });

  group('the day header', () {
    testWidgets('the day and its count, as a header', (tester) async {
      final semantics = tester.ensureSemantics();
      await _show(
        tester,
        ArchiveDayHeader(
          date: DateTime(2026, 11, 24),
          count: 2,
          now: DateTime(2026, 11, 24, 21),
        ),
      );
      // The name and the date apart (A18 spec 5), heard as one line.
      expect(find.text('오늘'), findsOneWidget);
      expect(find.text('11.24 (화)'), findsOneWidget);
      expect(find.text('2경기'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(ArchiveDayHeader)),
        isSemantics(label: '오늘 · 11.24 (화)\n2경기', isHeader: true),
      );
      semantics.dispose();
    });
  });
  group('a hold row (P13)', () {
    HoldRecord hold({int stars = 2, int warnings = 2}) => HoldRecord(
      endedAt: DateTime(2026, 11, 26, 21, 10),
      pose: HoldPose.plank,
      stage: 3,
      held: const Duration(milliseconds: 24600),
      elapsed: const Duration(milliseconds: 26700),
      stars: stars,
      starSeconds: const [15, 20, 30],
      warnings: [
        for (var i = 0; i < warnings; i++)
          HoldRecordWarning(
            at: Duration(seconds: 3 + i),
            faultId: 'plank.kneeDown',
            words: '무릎 떼요',
          ),
      ],
    );

    test('the words', () {
      // A short title, the pose first under it (A18 spec 5).
      expect(ArchiveHoldRow.titleLine(hold()), 'STAGE 3');
      expect(ArchiveHoldRow.detailLine(hold()), '하이 플랭크 · 21:10');
      expect(ArchiveHoldRow.warningWords(hold()), '버티기 · 경고 2');
      expect(ArchiveHoldRow.warningWords(hold(warnings: 0)), '버티기');
      expect(ArchiveHoldRow.heldWords(hold()), '24.6');
    });

    testWidgets('the result cell, the title, the time held and the stars; '
        'one tappable node', (tester) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await _show(tester, ArchiveHoldRow(hold: hold(), onTap: () => taps++));
      expect(find.text('클리어'), findsOneWidget);
      expect(find.text('STAGE 3'), findsOneWidget);
      expect(find.text('하이 플랭크 · 21:10'), findsOneWidget);
      expect(find.text('24.6 초', findRichText: true), findsOneWidget);
      // The arcade's row shows its stars (A18 spec 5): two earned of three.
      expect(
        [
          for (final view in tester.widgetList<ArchivePictogramView>(
            find.byType(ArchivePictogramView),
          ))
            view.pictogram,
        ].where((p) => p != ArchivePictogram.pushUp),
        [
          ArchivePictogram.star,
          ArchivePictogram.star,
          ArchivePictogram.starOff,
        ],
      );
      expect(
        tester.getSemantics(find.byType(ArchiveHoldRow)),
        isSemantics(
          label: '클리어\nSTAGE 3\n하이 플랭크 · 21:10\n버티기 · 경고 2\n24.6초 버팀\n별 2/3',
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byType(ArchiveHoldRow));
      expect(taps, 1);
      semantics.dispose();
    });

    testWidgets('a clear is lime, a fail pink', (tester) async {
      Color cell(String word) =>
          (tester
                      .widget<Container>(
                        find
                            .ancestor(
                              of: find.text(word),
                              matching: find.byType(Container),
                            )
                            .first,
                      )
                      .decoration!
                  as BoxDecoration)
              .color!;
      await _show(tester, ArchiveHoldRow(hold: hold()));
      expect(cell('클리어'), AppColors.accent);
      await _show(tester, ArchiveHoldRow(hold: hold(stars: 0)));
      expect(cell('실패'), AppColors.opponent);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is ArchivePictogramView &&
              w.pictogram == ArchivePictogram.starOff,
        ),
        findsNWidgets(3),
      );
    });

    testWidgets('on a 360 wide phone with the page\'s sides the title and '
        'the line are whole at 1x text', (tester) async {
      await _show(
        tester,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ArchiveHoldRow(hold: hold()),
        ),
        width: 360,
      );
      for (final words in ['STAGE 3', '하이 플랭크 · 21:10']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(words),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: words);
      }
    });
  });
}
