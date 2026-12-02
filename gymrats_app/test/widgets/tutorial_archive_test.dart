import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/match_record.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/archive_cards.dart';
import 'package:gymrats_app/widgets/archive_match_row.dart';
import 'package:gymrats_app/widgets/lobby_character.dart';
import 'package:gymrats_app/widgets/lobby_menu_item.dart';
import 'package:gymrats_app/widgets/tutorial_archive.dart';
import 'package:gymrats_app/widgets/tutorial_welcome.dart';

void main() {
  /// [child] alone in an app with no Provider above it: no store, no
  /// network, no view model.
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Center(child: child),
      ),
    );
  }

  /// A 360 × 780 phone screen on its own.
  Future<void> showScreen(WidgetTester tester, Widget screen) => show(
    tester,
    SizedBox(width: 360, height: 780, child: screen),
    size: const Size(360, 780),
  );

  group('the picture (A24S)', () {
    testWidgets('three phones of the game page\'s frame, 102 wide, at the '
        'design\'s places, drawn without errors and without a Provider', (
      tester,
    ) async {
      await show(tester, const TutorialArchive());
      expect(tester.takeException(), isNull);
      final board = tester.getRect(find.byType(TutorialArchive));
      expect(board.size, TutorialArchive.size);
      expect(TutorialArchive.size, const Size(316, 248));

      final phones = find.byType(TutorialScreenshot);
      expect(phones, findsNWidgets(3));
      final places = [
        for (var i = 0; i < 3; i++)
          tester.getTopLeft(phones.at(i)) - board.topLeft,
      ];
      expect(places, const [Offset(8, 6), Offset(112, 6), Offset(212, 6)]);
      for (var i = 0; i < 3; i++) {
        // 98 inside the 2 ink edge; the 360 × 780 screen's shape kept.
        expect(tester.getSize(phones.at(i)), const Size(102, 216));
        expect(tester.widget<TutorialScreenshot>(phones.at(i)).width, 102);
      }
      // Phones 2 and 3 meet as in the design, the third over the second.
      expect(places[2].dx - places[1].dx, lessThan(102));
    });

    testWidgets('the frame is the game page\'s: a 2 ink edge, 12 corners and '
        'the screen inside the edge', (tester) async {
      await show(tester, const TutorialArchive());
      final frame = find.byType(TutorialScreenshot).first;
      final box = tester.widget<Container>(
        find.descendant(of: frame, matching: find.byType(Container)).first,
      );
      final edge = box.foregroundDecoration! as BoxDecoration;
      expect(edge.border, Border.all(color: AppColors.ink, width: 2));
      expect(edge.borderRadius, const BorderRadius.all(Radius.circular(12)));
      final screen = tester.getRect(find.byType(TutorialArchiveHomeShot));
      final outer = tester.getRect(frame);
      expect(screen.left - outer.left, moreOrLessEquals(2));
      expect(screen.width, moreOrLessEquals(98));
      expect(screen.height, moreOrLessEquals(98 * 780 / 360));
    });

    testWidgets('the game page\'s tags: 홈 white under home, 운동일지 lime '
        'under the two journal phones, over the phones\' bottom edge', (
      tester,
    ) async {
      await show(tester, const TutorialArchive());
      final board = tester.getRect(find.byType(TutorialArchive));
      final tags = find.byType(TutorialShotName);
      expect(tags, findsNWidgets(2));
      final home = tester.widget<TutorialShotName>(tags.at(0));
      final log = tester.widget<TutorialShotName>(tags.at(1));
      expect((home.name, home.color), ('홈', AppColors.card));
      expect((log.name, log.color), ('운동일지', AppColors.accent));

      final homeTag = tester.getRect(tags.at(0));
      final logTag = tester.getRect(tags.at(1));
      expect(homeTag.center.dx - board.left, moreOrLessEquals(8 + 102 / 2));
      expect(logTag.center.dx - board.left, moreOrLessEquals(112 + 202 / 2));
      expect(homeTag.top - board.top, 210);
      expect(logTag.top - board.top, 210);
      // Over the phones' bottom edge (6 + 216).
      expect(homeTag.top - board.top, lessThan(6 + 216));
    });

    testWidgets('a lime arrow disc between home and the journal', (
      tester,
    ) async {
      await show(tester, const TutorialArchive());
      final board = tester.getRect(find.byType(TutorialArchive));
      final painter = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is TutorialArrowPainter,
      );
      expect(painter, findsOneWidget);
      final disc = find.ancestor(of: painter, matching: find.byType(Container));
      final rect = tester.getRect(disc.first);
      expect(rect.topLeft - board.topLeft, const Offset(95, 88));
      expect(rect.size, const Size.square(28));
      final shape = tester.widget<Container>(disc.first).decoration!;
      expect(
        shape,
        BoxDecoration(
          color: AppColors.accent,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.ink, width: 2),
        ),
      );
      expect(tester.getSize(painter), const Size.square(16));
      expect(
        const TutorialArrowPainter().shouldRepaint(
          const TutorialArrowPainter(),
        ),
        isFalse,
      );
    });

    test('named for a screen reader as the design names it', () {
      expect(TutorialArchive.label, '홈 화면의 운동일지 메뉴, 운동일지 전체 탭과 경기 탭 화면');
    });

    testWidgets('nothing in it moves or takes a tap', (tester) async {
      await show(tester, const TutorialArchive());
      for (final shot in [
        find.byType(TutorialArchiveHomeShot),
        ...find
            .byType(TutorialArchiveLogShot)
            .evaluate()
            .map((e) => find.byWidget(e.widget)),
      ]) {
        final inside = find.descendant(of: shot, matching: find.byType(Text));
        final context = tester.element(inside.first);
        expect(TickerMode.valuesOf(context).enabled, isFalse);
        expect(MediaQuery.disableAnimationsOf(context), isTrue);
        expect(
          find.ancestor(
            of: inside.first,
            matching: find.byWidgetPredicate(
              (w) => w is IgnorePointer && w.ignoring,
            ),
          ),
          findsWidgets,
        );
      }
    });

    test('the sample data is made once', () {
      expect(
        identical(TutorialArchiveSample.days, TutorialArchiveSample.days),
        isTrue,
      );
      expect(
        identical(TutorialArchiveSample.growth, TutorialArchiveSample.growth),
        isTrue,
      );
    });
  });

  group('home (A24Home)', () {
    testWidgets('the app\'s home: \'?\', hellohello, GYMMOUSE, GYM마우스 and '
        'the four menu rows, with an empty strip for the status bar', (
      tester,
    ) async {
      await showScreen(tester, const TutorialArchiveHomeShot());
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);
      expect(find.text('hellohello'), findsOneWidget);
      expect(find.text('GYMMOUSE'), findsOneWidget);
      expect(
        tester.widget<LobbyCharacter>(find.byType(LobbyCharacter)).characterId,
        'mouse',
      );
      final rows = tester.widgetList<LobbyMenuItem>(find.byType(LobbyMenuItem));
      expect(rows.map((r) => r.title), ['게임 시작', '캐릭터', '운동일지', '환경설정']);
      // 24 of room, then home's own 4 above its top bar.
      expect(
        tester.getTopLeft(find.byIcon(Icons.help_outline_rounded)).dy,
        greaterThan(24),
      );
    });

    testWidgets('the 운동일지 row, not made larger, is marked with a pale lime '
        'box with a 3 ink edge, 8 wider each side and under its line', (
      tester,
    ) async {
      await showScreen(tester, const TutorialArchiveHomeShot());
      final mark = find.byType(TutorialArchiveMark);
      expect(mark, findsOneWidget);
      final row = find.descendant(
        of: mark,
        matching: find.byType(LobbyMenuItem),
      );
      expect(tester.widget<LobbyMenuItem>(row).title, '운동일지');
      final rowRect = tester.getRect(row);
      final otherRow = tester.getRect(find.byType(LobbyMenuItem).first);
      expect(rowRect.size, otherRow.size);

      final box = find.descendant(
        of: mark,
        matching: find.byType(DecoratedBox),
      );
      final boxRect = tester.getRect(box.last);
      expect(boxRect.left, rowRect.left - 8);
      expect(boxRect.right, rowRect.right + 8);
      expect(boxRect.top, rowRect.top + 2);
      expect(boxRect.bottom, rowRect.bottom - 1);
      expect(boxRect.width, 336);
      final decoration =
          tester.widget<DecoratedBox>(box.last).decoration as BoxDecoration;
      expect(decoration.color, AppColors.accent.withValues(alpha: 0.32));
      expect(decoration.border, Border.all(color: AppColors.ink, width: 3));
      expect(
        decoration.borderRadius,
        const BorderRadius.all(Radius.circular(14)),
      );
    });
  });

  group('운동일지 (A24LogAll, A24LogMatch)', () {
    testWidgets('전체: the header with 전체 chosen, this week\'s two battles, '
        '16.5 reps each, no hold, 운동량 and 경기별 점수', (tester) async {
      await showScreen(
        tester,
        const TutorialArchiveLogShot(tab: TutorialArchiveTab.all),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('03 / ARCHIVE'), findsOneWidget);
      expect(find.text('운동일지'), findsOneWidget);
      final tabs = tester.widget<ArchiveSegments<int>>(
        find.byType(ArchiveSegments<int>),
      );
      expect(tabs.selected, 0);
      expect(find.byType(ArchivePeriodPicker), findsOneWidget);
      expect(find.byType(ArchiveScopeChips), findsOneWidget);
      expect(find.byType(ArchiveSummary), findsOneWidget);
      expect(find.text('16.5'), findsOneWidget);
      expect(find.byType(ArchiveVolumeSection), findsOneWidget);
      expect(find.text('8.2'), findsOneWidget);
      expect(find.text('경기별 점수'), findsOneWidget);
    });

    testWidgets('경기: 경기 chosen, the chips, three days from 어제 with the '
        'sample opponents, crowns where a best was raised', (tester) async {
      await showScreen(
        tester,
        const TutorialArchiveLogShot(tab: TutorialArchiveTab.matches),
      );
      expect(tester.takeException(), isNull);
      final tabs = tester.widget<ArchiveSegments<int>>(
        find.byType(ArchiveSegments<int>),
      );
      expect(tabs.selected, 1);
      expect(find.text('어제'), findsOneWidget);
      final days = tester.widgetList<ArchiveDayHeader>(
        find.byType(ArchiveDayHeader),
      );
      expect(days.map((d) => (d.date.month, d.date.day, d.count, d.unit)), [
        (11, 30, 2, '경기'),
        (11, 29, 1, '경기'),
        // A hold among the battles: the journal counts 기록.
        (11, 28, 3, '기록'),
      ]);
      for (final day in days) {
        expect(day.now, TutorialArchiveSample.now);
      }
      for (final name in TutorialArchiveSample.opponents) {
        expect(find.text('vs $name'), findsWidgets, reason: name);
      }
      final rows = tester
          .widgetList<ArchiveMatchRow>(find.byType(ArchiveMatchRow))
          .toList();
      expect(rows, hasLength(5));
      expect(rows.where((r) => r.bestGain != null), hasLength(3));
      expect(rows.first.match.outcome, MatchOutcome.win);
      expect(find.byType(ArchiveHoldRow), findsOneWidget);
    });
  });
}
