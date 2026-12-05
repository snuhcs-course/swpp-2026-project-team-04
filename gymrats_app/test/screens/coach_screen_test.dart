import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/feedback_goal.dart';
import 'package:gymrats_app/models/rep_event.dart';
import 'package:gymrats_app/screens/coach_screen.dart';
import 'package:gymrats_app/services/feedback/coach_script.dart';
import 'package:gymrats_app/services/feedback/goal_store.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/coach_viewmodel.dart';
import 'package:gymrats_app/widgets/coach_graphics.dart';
import 'package:gymrats_app/widgets/coach_parts.dart';
import 'package:gymrats_app/widgets/coach_stage.dart';

import '../support/goal_fixtures.dart';

/// The design's battle: a squat, 18 counted, 3 shallow late.
final _report = coachReport(
  valid: designPace(),
  rejected: const [
    (19.4, RejectReason.shallowSquat),
    (24.2, RejectReason.shallowSquat),
    (28.8, RejectReason.shallowSquat),
  ],
);

var _fontsLoaded = false;

/// The app's fonts, so the widths are the phone's (tests otherwise draw
/// every letter as one square).
Future<void> _loadFonts(WidgetTester tester) async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  await tester.runAsync(() async {
    for (final entry in const {
      AppFonts.number: [
        'assets/fonts/Oxanium-Bold.ttf',
        'assets/fonts/Oxanium-ExtraBold.ttf',
      ],
      AppFonts.display: ['assets/fonts/DoHyeon-Regular.ttf'],
      AppFonts.body: [
        'assets/fonts/IBMPlexSansKR-Regular.ttf',
        'assets/fonts/IBMPlexSansKR-Medium.ttf',
        'assets/fonts/IBMPlexSansKR-SemiBold.ttf',
        'assets/fonts/IBMPlexSansKR-Bold.ttf',
      ],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final asset in entry.value) {
        loader.addFont(rootBundle.load(asset));
      }
      await loader.load();
    }
  });
}

void main() {
  late CoachViewModel viewModel;
  late MemoryGoalStore store;

  /// Opens the talk above a report page, as the result screen does.
  Future<void> open(
    WidgetTester tester, {
    bool atGoal = false,
    bool reduced = false,
    Size size = const Size(360, 780),
    double textScale = 1,
    String characterId = 'seal',
    VoidCallback? onReport,
  }) async {
    await _loadFonts(tester);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    if (reduced) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    store = MemoryGoalStore();
    viewModel = CoachViewModel(
      report: _report,
      characterId: characterId,
      summary: '스쿼트 · RepBot 중수 · 승리',
      goalStore: store,
      accountId: 7,
    );
    addTearDown(viewModel.dispose);
    await viewModel.load();
    viewModel
      ..setInstant(reduced)
      ..start(atGoal: atGoal);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        navigatorKey: navigator,
        home: const Scaffold(body: Text('report')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => CoachScreen(viewModel: viewModel, onReport: onReport),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Every letter of the page now out, as a tap does.
  Future<void> showAll(WidgetTester tester) async {
    if (!viewModel.state.fullyShown) {
      await tester.tap(find.byKey(const ValueKey('coach-dialog')));
      await tester.pump();
    }
  }

  Future<void> next(WidgetTester tester) async {
    await showAll(tester);
    await tester.tap(find.byKey(const ValueKey('coach-dialog')));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Rect characterRect(WidgetTester tester) =>
      tester.getRect(find.byKey(const ValueKey('coach-character')));

  double characterScale(WidgetTester tester) => tester
      .widget<AnimatedScale>(
        find.ancestor(
          of: find.byKey(const ValueKey('coach-character')),
          matching: find.byType(AnimatedScale),
        ),
      )
      .scale;

  double characterLift(WidgetTester tester) => tester
      .widget<Transform>(
        find
            .ancestor(
              of: find.byType(AnimatedScale),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform
      .getTranslation()
      .y;

  group('typing (spec 3, 움직임)', () {
    testWidgets('one letter every 32 ms; the character rises 4 every '
        'third letter while it talks', (tester) async {
      await open(tester);
      final start = viewModel.state.revealed;
      await tester.pump(CoachScreen.letterTime * 3);
      expect(viewModel.state.revealed, start + 3);
      final lifts = <double>{};
      for (var i = 0; i < 6; i++) {
        await tester.pump(CoachScreen.letterTime);
        lifts.add(characterLift(tester));
      }
      expect(lifts, {0.0, -CoachStage.bob});
    });

    testWidgets('a tap while it types shows the whole line; the next mark '
        'shows and blinks; the next tap goes on', (tester) async {
      await open(tester);
      expect(find.byKey(const ValueKey('coach-next-mark')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('coach-dialog')));
      await tester.pump();
      expect(viewModel.state.fullyShown, isTrue);
      expect(characterLift(tester), 0);
      final shown = <bool>{};
      for (var i = 0; i < 4; i++) {
        shown.add(
          find.byKey(const ValueKey('coach-next-mark')).evaluate().isNotEmpty,
        );
        await tester.pump(CoachScreen.letterTime * CoachScreen.blinkTicks);
      }
      expect(shown, {true, false});
      await tester.tap(find.byKey(const ValueKey('coach-dialog')));
      await tester.pump();
      expect(viewModel.state.index, 1);
    });

    testWidgets('the box is a button named 전부 보기 while it types and 다음 '
        'after; the whole line is read once, when it is out (spec 7)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      expect(find.bySemanticsLabel('전부 보기'), findsOneWidget);
      final line = viewModel.state.line!.text;
      expect(find.bySemanticsLabel('물렁범, $line'), findsNothing);
      await showAll(tester);
      // The box and, since A23, › beside the dots.
      expect(find.bySemanticsLabel('다음'), findsNWidgets(2));
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('coach-dialog')),
          matching: find.bySemanticsLabel('다음'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('물렁범, $line')),
        isSemantics(isLiveRegion: true),
      );
      expect(find.bySemanticsLabel('건너뛰기'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('the layout (spec 3, UxDlg A)', () {
    testWidgets('the pill, 건너뛰기, the name tag and the dots, one per page', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('스쿼트 · RepBot 중수 · 승리'), findsOneWidget);
      expect(find.text('건너뛰기'), findsOneWidget);
      expect(find.text('물렁범'), findsOneWidget);
      expect(find.text('대화창을 누르면 다음으로'), findsOneWidget);
      final dots = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('coach-dot-'),
      );
      expect(dots, findsNWidgets(viewModel.state.pageCount));
      expect(
        tester.getSize(find.byKey(const ValueKey('coach-dot-0'))).width,
        20,
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('coach-dot-1'))).width,
        8,
      );
      expect(
        tester.getSize(find.text('건너뛰기')).height,
        lessThanOrEqualTo(CoachStage.topBarHeight),
      );
    });

    testWidgets('a card above: the character at 1x in the middle, no disc; '
        'its feet behind the box', (tester) async {
      await open(tester);
      expect(find.byType(CoachGraphicCard), findsOneWidget);
      expect(characterScale(tester), CoachStage.cardScale);
      expect(characterRect(tester).center.dx, closeTo(180, 0.5));
      final box = tester.getRect(find.byKey(const ValueKey('coach-dialog')));
      expect(characterRect(tester).top + 150, closeTo(box.top + 22, 1));
    });

    testWidgets('no card (the end): 1.75x on the white disc', (tester) async {
      await open(tester, atGoal: true, reduced: true);
      await tester.tap(find.text('건너뛰기'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CoachGraphicCard), findsNothing);
      expect(characterScale(tester), CoachStage.bigScale);
    });

    testWidgets('at the question: the goals and 사양할래 at the right, the '
        'character 1.2x at x 84; a tap does not go on', (tester) async {
      await open(tester, atGoal: true);
      expect(find.text('사양할래'), findsNothing);
      expect(find.text('대화창을 누르면 바로 다 보여요'), findsOneWidget);
      await showAll(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('위에서 미션을 골라 줘'), findsOneWidget);
      final [record, weak] = viewModel.state.script!.suggestions;
      expect(find.text(record.title), findsOneWidget);
      expect(find.text(record.subtitle), findsOneWidget);
      expect(find.text(weak.title), findsOneWidget);
      expect(find.text('사양할래'), findsOneWidget);
      expect(characterScale(tester), CoachStage.choiceScale);
      expect(characterRect(tester).center.dx, closeTo(84, 0.5));
      for (final choice in [record.title, '사양할래']) {
        expect(
          tester.getSize(find.widgetWithText(InkWell, choice)).height,
          greaterThanOrEqualTo(44),
        );
      }
      expect(find.byKey(const ValueKey('coach-next-mark')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('coach-dialog')));
      await tester.pump();
      expect(viewModel.state.onQuestion, isTrue);
    });

    for (final (name, size, scale) in const [
      ('360x780', Size(360, 780), 1.0),
      ('393x852', Size(393, 852), 1.0),
      ('320x640 at 1.3x text', Size(320, 640), 1.3),
      ('360x780 at 2x text (capped at 1.5x)', Size(360, 780), 2.0),
    ]) {
      testWidgets('every page fits $name without an overflow; every choice '
          'is above the dialog box and can be tapped', (tester) async {
        await open(tester, size: size, textScale: scale, reduced: true);
        var pages = 0;
        while (!viewModel.state.onQuestion) {
          expect(tester.takeException(), isNull, reason: 'page $pages');
          await next(tester);
          pages++;
        }
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        final box = tester.getRect(find.byKey(const ValueKey('coach-dialog')));
        for (final title in [
          for (final goal in viewModel.state.script!.suggestions) goal.title,
          '사양할래',
        ]) {
          final choice = find.widgetWithText(InkWell, title);
          await tester.ensureVisible(choice);
          await tester.pump();
          expect(
            tester.getRect(choice).bottom,
            lessThanOrEqualTo(box.top),
            reason: title,
          );
        }
        await tester.tap(find.text('사양할래'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(viewModel.state.answered, isTrue);
        expect(tester.takeException(), isNull);
        await next(tester);
        expect(viewModel.state.ended, isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('choosing and ending', () {
    testWidgets('a goal: saved for this account with the character, and the '
        'goal card with its title', (tester) async {
      await open(tester, atGoal: true, reduced: true);
      final goal = viewModel.state.script!.suggestions.first;
      await tester.tap(find.text(goal.title));
      await tester.pump(const Duration(milliseconds: 400));
      final saved = store.goals[(7, ExerciseType.squat)]!;
      expect(saved.title, goal.title);
      expect(saved.characterId, 'seal');
      expect(find.byType(CoachGoalCard), findsOneWidget);
      expect(find.text('다음 판 미션'), findsOneWidget);
      expect(find.text('스쿼트를 고르면 운동 선택과 대결 시작 화면에 떠요'), findsOneWidget);
    });

    testWidgets('사양할래: no goal; then the end with 돌아가기 and 상세 리포트로 '
        '(P15), no 처음부터 다시', (tester) async {
      var reports = 0;
      await open(
        tester,
        atGoal: true,
        reduced: true,
        onReport: () => reports++,
      );
      await tester.tap(find.text('사양할래'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(store.goals, isEmpty);
      await next(tester);
      expect(find.text('돌아가기'), findsOneWidget);
      expect(find.text('상세 리포트로'), findsOneWidget);
      expect(find.text('처음부터 다시'), findsNothing);
      expect(find.text('리포트로'), findsNothing);
      // 상세 리포트로 is the filled one, on the right.
      expect(
        tester.getCenter(find.text('상세 리포트로')).dx,
        greaterThan(tester.getCenter(find.text('돌아가기')).dx),
      );
      expect(
        find.ancestor(
          of: find.text('상세 리포트로'),
          matching: find.byType(FilledButton),
        ),
        findsOneWidget,
      );
      // 건너뛰기 and the dots are gone at the end.
      expect(find.text('건너뛰기'), findsNothing);
      expect(find.byKey(const ValueKey('coach-dot-0')), findsNothing);
      await tester.tap(find.text('상세 리포트로'));
      expect(reports, 1);
    });

    testWidgets('돌아가기 and system back return to the result', (tester) async {
      await open(tester, reduced: true);
      viewModel
        ..skip()
        ..skip();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('돌아가기'));
      await tester.pumpAndSettle();
      expect(find.text('report'), findsOneWidget);
      expect(find.byType(CoachScreen), findsNothing);
    });

    testWidgets('without a way to the report, 상세 리포트로 leaves as 돌아가기 '
        'does', (tester) async {
      await open(tester, reduced: true);
      viewModel
        ..skip()
        ..skip();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('상세 리포트로'));
      await tester.pumpAndSettle();
      expect(find.byType(CoachScreen), findsNothing);
    });

    testWidgets('back from the middle of the talk: nothing is saved', (
      tester,
    ) async {
      await open(tester, reduced: true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CoachScreen), findsNothing);
      expect(store.goals, isEmpty);
    });

    testWidgets('건너뛰기 at the top: to the question, then to the end', (
      tester,
    ) async {
      await open(tester, reduced: true);
      await tester.tap(find.text('건너뛰기'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(viewModel.state.onQuestion, isTrue);
      await tester.tap(find.text('건너뛰기'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(viewModel.state.ended, isTrue);
    });
  });

  group("'이전' and '다음' (A23 spec 2)", () {
    final back = find.byKey(const ValueKey('coach-back'));
    final forward = find.byKey(const ValueKey('coach-next'));
    final endBack = find.byKey(const ValueKey('coach-end-back'));
    final box = find.byKey(const ValueKey('coach-dialog'));

    /// The circle drawn inside a tap square.
    Finder circleOf(Finder button) =>
        find.descendant(of: button, matching: find.byType(Container));

    BoxDecoration decorationOf(WidgetTester tester, Finder button) =>
        tester.widget<Container>(circleOf(button)).decoration! as BoxDecoration;

    Color iconColorOf(WidgetTester tester, Finder button) => tester
        .widget<Icon>(find.descendant(of: button, matching: find.byType(Icon)))
        .color!;

    void expectOn(WidgetTester tester, Finder button, bool on) {
      expect(
        tester.getSemantics(button),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: on,
          hasTapAction: on,
        ),
      );
      expect(
        (decorationOf(tester, button).border! as Border).top.color,
        on ? AppColors.ink : AppColors.border,
      );
      expect(
        iconColorOf(tester, button),
        on ? AppColors.ink : AppColors.inactive,
      );
    }

    Future<void> press(WidgetTester tester, Finder button) async {
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('the first line: ‹ off, › on; the middle: both on; their '
        'names 이전 and 다음', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, reduced: true);
      expectOn(tester, back, false);
      expectOn(tester, forward, true);
      expect(
        tester.getSemantics(back),
        isSemantics(label: '이전', isButton: true),
      );
      expect(
        tester.getSemantics(forward),
        isSemantics(label: '다음', isButton: true),
      );
      await tester.tap(back, warnIfMissed: false);
      await tester.pump();
      expect(viewModel.state.index, 0);
      await press(tester, forward);
      expect(viewModel.state.index, 1);
      expectOn(tester, back, true);
      expectOn(tester, forward, true);
      semantics.dispose();
    });

    testWidgets('the row: 40 circles in 48 squares, 18 from the dots, 14 '
        'under the box, the hint 4 under them; no square on the box', (
      tester,
    ) async {
      await open(tester, reduced: true);
      final boxRect = tester.getRect(box);
      for (final button in [back, forward]) {
        expect(tester.getSize(button), const Size(48, 48));
        final circle = tester.getRect(circleOf(button));
        expect(circle.size, const Size(40, 40));
        expect(circle.top, boxRect.bottom + CoachStage.belowBox);
        expect(tester.getRect(button).top, greaterThan(boxRect.bottom));
      }
      final dots = tester.getRect(
        find.ancestor(
          of: find.byKey(const ValueKey('coach-dot-0')),
          matching: find.byType(CoachPageDots),
        ),
      );
      expect(dots.left - tester.getRect(circleOf(back)).right, 18);
      expect(tester.getRect(circleOf(forward)).left - dots.right, 18);
      expect(dots.center.dy, tester.getRect(circleOf(back)).center.dy);
      expect(
        tester.getRect(find.text('대화창을 누르면 다음으로')).top,
        tester.getRect(circleOf(back)).bottom + 4,
      );
      // A tap in the square's top edge, outside the circle, still presses
      // the button.
      await tester.tapAt(
        tester.getRect(forward).topCenter + const Offset(0, 1),
      );
      await tester.pump();
      expect(viewModel.state.index, 1);
    });

    testWidgets('‹ shows the line before, whole', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      final first = viewModel.state.line!.text;
      await next(tester);
      expect(viewModel.state.index, 1);
      await tester.pump(CoachScreen.letterTime * 3);
      await press(tester, back);
      expect(viewModel.state.index, 0);
      expect(find.bySemanticsLabel('물렁범, $first'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('the question before a choice: › on while it types, off '
        'once it is out', (tester) async {
      await open(tester, atGoal: true);
      expectOn(tester, forward, true);
      expectOn(tester, back, true);
      await showAll(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('위에서 미션을 골라 줘'), findsOneWidget);
      expectOn(tester, forward, false);
      await press(tester, back);
      expect(viewModel.state.index, viewModel.state.questionIndex - 1);
    });

    testWidgets('back to the question after a choice: its choices shut, the '
        'next mark, 대화창을 누르면 다음으로; › goes to the answer', (tester) async {
      await open(tester, atGoal: true, reduced: true);
      final goal = viewModel.state.script!.suggestions.first;
      await tester.tap(find.text(goal.title));
      await tester.pump(const Duration(milliseconds: 400));
      await press(tester, back);
      expect(viewModel.state.onQuestion, isTrue);
      expect(find.text('사양할래'), findsNothing);
      expect(find.text(goal.title), findsNothing);
      expect(find.byKey(const ValueKey('coach-next-mark')), findsOneWidget);
      expect(find.text('대화창을 누르면 다음으로'), findsOneWidget);
      expectOn(tester, forward, true);
      await press(tester, forward);
      expect(viewModel.state.index, viewModel.state.questionIndex + 1);
      expect(store.goals, hasLength(1));
    });

    testWidgets('the end: ‹ at the left of the buttons, 52 square, 8 apart; '
        'it brings back the dots and 건너뛰기', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, atGoal: true, reduced: true);
      await tester.tap(find.text('사양할래'));
      await tester.pump(const Duration(milliseconds: 400));
      await next(tester);
      expect(viewModel.state.ended, isTrue);
      expect(back, findsNothing);
      expect(tester.getSize(endBack), const Size(52, 52));
      final leave = tester.getRect(
        find.ancestor(
          of: find.text('돌아가기'),
          matching: find.byType(OutlinedButton),
        ),
      );
      expect(leave.left - tester.getRect(endBack).right, 8);
      expect(tester.getRect(endBack).left, 14);
      // At 360 wide 상세 리포트로 and its arrow fit whole, as in A23R3e.
      final fit = find
          .ancestor(of: find.text('상세 리포트로'), matching: find.byType(FittedBox))
          .first;
      expect(
        tester.getSize(fit).width,
        tester
            .renderObject<RenderBox>(
              find.descendant(of: fit, matching: find.byType(Row)).first,
            )
            .size
            .width,
      );
      expect(
        tester.getSemantics(endBack),
        isSemantics(label: '이전', isButton: true, isEnabled: true),
      );
      await press(tester, endBack);
      expect(viewModel.state.ended, isFalse);
      expect(find.text('돌아가기'), findsNothing);
      expect(endBack, findsNothing);
      expect(find.byKey(const ValueKey('coach-dot-0')), findsOneWidget);
      expect(find.text('건너뛰기'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a stage without onBack: both ‹ off and grey, also at the '
        'end', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, reduced: true);
      await press(tester, forward);
      final middle = viewModel.state;
      viewModel
        ..skip()
        ..skip();
      final end = viewModel.state;
      expect(end.ended, isTrue);
      for (final state in [middle, end]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: CoachStage(
                state: state,
                voice: viewModel.voice,
                summary: viewModel.summary,
                onTap: () {},
                onSkip: () {},
                onChoose: (_) {},
                onReport: () {},
                onLeave: () {},
              ),
            ),
          ),
        );
        if (state.ended) {
          expect(
            tester.getSemantics(endBack),
            isSemantics(label: '이전', isButton: true, isEnabled: false),
          );
          final button = tester.widget<OutlinedButton>(endBack);
          expect(
            button.style!.side!.resolve({WidgetState.disabled})!.color,
            AppColors.border,
          );
          expect(
            button.style!.foregroundColor!.resolve({WidgetState.disabled}),
            AppColors.inactive,
          );
        } else {
          expectOn(tester, back, false);
        }
      }
      semantics.dispose();
    });

    testWidgets('every page meets the Android tap target guideline: ‹ ›, '
        "건너뛰기 and the end row (the user's decision 12/3)", (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, reduced: true);
      Future<void> check(String page) async {
        await expectLater(
          tester,
          meetsGuideline(androidTapTargetGuideline),
          reason: page,
        );
      }

      await check('the first line');
      await press(tester, forward);
      await check('the middle');
      viewModel.skip();
      await tester.pump(const Duration(milliseconds: 400));
      await check('the question');
      await tester.tap(find.text('사양할래'));
      await tester.pump(const Duration(milliseconds: 400));
      await check('the answer');
      await press(tester, back);
      await check('the answered question');
      viewModel
        ..skip()
        ..skip();
      await tester.pump(const Duration(milliseconds: 400));
      await check('the end');
      semantics.dispose();
    });

    testWidgets("건너뛰기: still a 44 pill, but 48 to tap (the user's decision "
        '12/3)', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, reduced: true);
      final skip = find.widgetWithText(OutlinedButton, '건너뛰기');
      final pill = find.descendant(of: skip, matching: find.byType(Material));
      expect(tester.getSize(pill.first).height, CoachStage.topBarHeight);
      expect(tester.getSize(skip).height, 48);
      expect(
        tester.getRect(pill.first).center.dy,
        CoachStage.topBarTop + CoachStage.topBarHeight / 2,
      );
      expect(
        tester.getRect(find.text('스쿼트 · RepBot 중수 · 승리')).center.dy,
        closeTo(CoachStage.topBarTop + CoachStage.topBarHeight / 2, 0.5),
      );
      semantics.dispose();
    });

    for (final (name, scale) in const [('1x text', 1.0), ('1.5x text', 1.5)]) {
      testWidgets('360x780 at $name: every page going back fits, the hint '
          'on the screen', (tester) async {
        await open(tester, reduced: true, textScale: scale);
        viewModel.skip();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('사양할래'));
        await tester.pump(const Duration(milliseconds: 400));
        await next(tester);
        expect(viewModel.state.ended, isTrue);
        while (viewModel.state.canGoBack) {
          await press(tester, viewModel.state.ended ? endBack : back);
          expect(tester.takeException(), isNull);
          final hint = tester.getRect(
            find.text(CoachStage.hintOf(viewModel.state)),
          );
          expect(hint.bottom, lessThanOrEqualTo(780), reason: name);
        }
        expect(viewModel.state.index, 0);
      });
    }
  });

  group('reduced motion', () {
    testWidgets('whole lines at once, no rise, a steady next mark', (
      tester,
    ) async {
      await open(tester, reduced: true);
      expect(viewModel.state.fullyShown, isTrue);
      expect(characterLift(tester), 0);
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(const ValueKey('coach-next-mark')), findsOneWidget);
        await tester.pump(CoachScreen.letterTime * CoachScreen.blinkTicks);
      }
    });

    testWidgets('turned on while it types: the rest of the line shows', (
      tester,
    ) async {
      await open(tester);
      expect(viewModel.state.fullyShown, isFalse);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      await tester.pump();
      expect(viewModel.state.fullyShown, isTrue);
    });
  });

  group('four lines at most (spec 3; with the app\'s fonts)', () {
    /// The box's text room on a 360 phone: 360 - 2 x 14 - 2 x 3 - 2 x 24.
    const room = 278.0;

    int linesOf(WidgetTester tester, CoachLine line) {
      final style = AppTheme.light.textTheme.coachLine;
      final painter = TextPainter(
        text: TextSpan(
          text: CoachMarkedText.keepWords(line.text),
          style: style.copyWith(fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: room);
      addTearDown(painter.dispose);
      return painter.computeLineMetrics().length;
    }

    testWidgets('every line of a squat and a push-up battle, for every '
        'character', (tester) async {
      await _loadFonts(tester);
      final pushUp = coachReport(
        exercise: ExerciseType.pushUp,
        valid: designPace(),
        rejected: const [
          (3, RejectReason.phoneMoved),
          (18, RejectReason.incompleteExtension),
          (22, RejectReason.incompleteExtension),
          (26, RejectReason.incompleteExtension),
        ],
      );
      for (final report in [_report, pushUp]) {
        for (final id in const [
          'mouse',
          'kangaroo',
          'bear',
          'penguin',
          'seal',
        ]) {
          final script = CoachScript.build(
            coachInputOf(
              report,
              characterId: id,
              earlier: [
                for (var i = 0; i < 5; i++)
                  earlierBattle(
                    16,
                    buckets: const [3, 3, 3, 3, 2, 2],
                    combo: 4,
                  ),
              ],
            ),
          );
          for (final line in [
            ...script.talk,
            script.question,
            for (final goal in script.suggestions) script.answer(goal),
            script.answer(null),
            script.end,
          ]) {
            expect(
              linesOf(tester, line),
              lessThanOrEqualTo(4),
              reason: line.text,
            );
          }
        }
      }
    });

    testWidgets('the check of the last goal (A11 spec 6), reached and '
        'missed, of each kind, for every character', (tester) async {
      await _loadFonts(tester);
      FeedbackGoal goal(GoalKind kind, int target, String title) =>
          FeedbackGoal(
            exercise: ExerciseType.squat,
            kind: kind,
            target: target,
            baseline: 0,
            title: title,
            setAt: coachEndedAt.subtract(const Duration(days: 1)),
            // The longest name, 'GYM마우스', on the card.
            characterId: 'mouse',
            fromMatch: 'earlier',
          );
      final goals = [
        goal(GoalKind.reps, 120, '스쿼트 120회 인정받기'),
        goal(GoalKind.reps, 2, '스쿼트 2회 인정받기'),
        goal(GoalKind.lateReps, 100, '후반 15초에 100회 이상'),
        goal(GoalKind.lateReps, 1, '후반 15초에 1회 이상'),
        goal(GoalKind.combo, 100, '콤보 100번 이상'),
        goal(GoalKind.combo, 2, '콤보 2번 이상'),
        goal(GoalKind.maxRejects, 0, '무효 0회 이하'),
        goal(GoalKind.maxRejects, 10, '무효 10회 이하'),
      ];
      for (final id in const ['mouse', 'kangaroo', 'bear', 'penguin', 'seal']) {
        for (final last in goals) {
          final base = coachInputOf(_report, characterId: id);
          final script = CoachScript.build(
            CoachInput(
              report: base.report,
              findings: base.findings,
              pace: base.pace,
              characterId: id,
              lastGoal: last,
            ),
          );
          for (final line in [
            ...script.talk.take(2),
            script.question,
            for (final goal in script.suggestions) script.answer(goal),
          ]) {
            expect(
              linesOf(tester, line),
              lessThanOrEqualTo(4),
              reason: line.text,
            );
          }
        }
      }
    });
  });
}
