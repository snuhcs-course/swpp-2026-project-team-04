import 'dart:ui' show SemanticsRole, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/tutorial_page.dart';
import 'package:gymrats_app/screens/help_screen.dart';
import 'package:gymrats_app/services/audio/background_music.dart';
import 'package:gymrats_app/services/telemetry/telemetry_service.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/accent_button.dart';
import 'package:gymrats_app/widgets/help_pictures.dart';
import 'package:gymrats_app/widgets/tutorial_archive.dart';
import 'package:gymrats_app/widgets/tutorial_modes.dart';
import 'package:gymrats_app/widgets/help_rules.dart';
import 'package:gymrats_app/viewmodels/tutorial_viewmodel.dart';
import 'package:gymrats_app/widgets/sound_cues.dart';

/// The least room between two chips when their words shrink (user
/// 2026-12-03); `_SectionChips.minGap` in the screen.
const _minGap = 6.0;

void main() {
  /// [home] on a phone of [size]; 412×915 unless given. The device asks
  /// for reduced motion, so the moving pictures (the game page's clip, the
  /// first pages' person) hold still and pumpAndSettle returns.
  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(412, 915),
    double textScale = 1,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: home));
    await tester.pumpAndSettle();
  }

  /// A page with a button that opens the tutorial, as '?' on home does.
  Widget homeBelow() => Builder(
    builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
        ),
        child: const Text('home'),
      ),
    ),
  );

  Future<void> openFromHome(WidgetTester tester) async {
    await show(tester, homeBelow());
    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
  }

  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
  }

  Future<void> toLastPage(WidgetTester tester) async {
    for (var page = 1; page < HelpRules.pages.length; page++) {
      await tapNext(tester);
    }
  }

  /// The page whose picture is on screen (the pager may keep a neighbour).
  TutorialPage shownPage(WidgetTester tester) {
    final screen = Offset.zero & tester.view.physicalSize;
    final shown = find
        .byType(HelpPicture)
        .evaluate()
        .where(
          (element) => screen.contains(
            tester.getCenter(find.byElementPredicate((e) => e == element)),
          ),
        );
    return (shown.single.widget as HelpPicture).page;
  }

  /// The section chips' tab bar (A24 spec 4.1).
  final chipBar = find.byWidgetPredicate(
    (widget) =>
        widget is Semantics && widget.properties.role == SemanticsRole.tabBar,
  );

  /// The chips' names, in order.
  final chipNames = [
    for (final section in TutorialSection.values)
      HelpRules.sectionLabel(section),
  ];

  /// The chip named [name], as a screen reader hears it.
  Finder chip(String name) => find.byWidgetPredicate(
    (widget) =>
        widget is Semantics &&
        widget.properties.role == SemanticsRole.tab &&
        widget.properties.label == name,
  );

  /// The drawn chip inside [chip], 40 high.
  Finder chipBox(String name) =>
      find.descendant(of: chip(name), matching: find.byType(Container));

  /// The chips a screen reader hears as chosen.
  Set<String> chosenChips(WidgetTester tester) => {
    for (final name in chipNames)
      if (tester
              .getSemantics(chip(name))
              .getSemanticsData()
              .flagsCollection
              .isSelected ==
          Tristate.isTrue)
        name,
  };

  Future<void> tapChip(WidgetTester tester, String name) async {
    await tester.tap(chip(name));
    await tester.pumpAndSettle();
  }

  /// [finder]'s matches on the page itself: not in the chips above it (게임
  /// 소개, 운동일지) nor drawn in its picture (the 운동일지 picture has its
  /// own '운동일지' words and tab dots) (A24).
  List<Element> onPage(Finder finder) {
    final elsewhere = {
      ...find
          .descendant(of: find.byType(HelpPicture), matching: finder)
          .evaluate(),
      ...find.descendant(of: chipBar, matching: finder).evaluate(),
    };
    return [
      for (final element in finder.evaluate())
        if (!elsewhere.contains(element)) element,
    ];
  }

  /// The page dots under the page.
  List<Element> pageDots() => onPage(find.byType(AnimatedContainer));

  final order = HelpRules.order;
  final pages = HelpRules.pages;

  testWidgets('다음 turns through the two game pages, every push-up page, '
      'every squat page, then the 운동일지 page', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, HelpScreen(onStart: () {}));
    expect(find.text('게임 규칙'), findsOneWidget);
    for (var index = 0; index < pages.length; index++) {
      if (index > 0) await tapNext(tester);
      final page = order[index];
      final name = HelpRules.sectionName(page);
      // Counted within its section: 게임 소개, an exercise, or 운동일지.
      final section = [
        for (final p in order)
          if (HelpRules.sectionName(p) == name) p,
      ];
      final first = order.indexOf(section.first);
      final count = section.length;
      expect(shownPage(tester), page);
      // Its section's chip is the chosen one (A24 spec 4.1).
      expect(chosenChips(tester), {name}, reason: '$page');
      expect(find.text(pages[index].title), findsOneWidget);
      if (pages[index].hasBody) {
        expect(find.text(pages[index].body), findsOneWidget);
      } else {
        // The KO and modes pages are told by their titles alone: no empty
        // line under them.
        expect(page.step, anyOf(TutorialStep.ko, TutorialStep.modes));
        expect(find.text(''), findsNothing);
      }
      expect(
        onPage(
          find.text(
            page.exercise == null
                ? name
                : '$name ${index - first + 1} / $count',
          ),
        ),
        hasLength(1),
      );
      expect(
        find.bySemanticsLabel('$name $count장 중 ${index - first + 1}장'),
        findsOneWidget,
      );
    }
    expect(find.text('다음'), findsNothing);
    expect(find.text('완료'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('이전 turns back, and is gone on the first page', (tester) async {
    await show(tester, HelpScreen(onStart: () {}));
    expect(find.text('이전'), findsNothing);
    await tapNext(tester);
    expect(shownPage(tester), TutorialPage.modes);
    await tester.tap(find.text('이전'));
    await tester.pumpAndSettle();
    expect(shownPage(tester), TutorialPage.welcome);
    expect(find.text('이전'), findsNothing);
  });

  testWidgets('the four chips jump to the first page of their section, and '
      'the chosen one follows the page (A24 spec 4.1)', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, HelpScreen(onStart: () {}));
    // Both pages about the game have 게임 소개 chosen.
    expect(chosenChips(tester), {'게임 소개'});
    await tapNext(tester);
    expect(chosenChips(tester), {'게임 소개'});

    await tapChip(tester, '스쿼트');
    expect(
      shownPage(tester),
      const TutorialPage(ExerciseType.squat, TutorialStep.intro),
    );
    expect(chosenChips(tester), {'스쿼트'});
    expect(find.text('스쿼트 1 / 10'), findsOneWidget);

    // Back from the squat's first page is the push-up's last.
    await tester.tap(find.text('이전'));
    await tester.pumpAndSettle();
    expect(
      shownPage(tester),
      const TutorialPage(ExerciseType.pushUp, TutorialStep.report),
    );
    expect(chosenChips(tester), {'푸시업'});

    // The chip already chosen stays where it is.
    await tapChip(tester, '푸시업');
    expect(shownPage(tester).step, TutorialStep.report);

    await tapChip(tester, '운동일지');
    expect(shownPage(tester), TutorialPage.archive);
    expect(chosenChips(tester), {'운동일지'});

    await tapChip(tester, '게임 소개');
    expect(shownPage(tester), TutorialPage.welcome);
    expect(chosenChips(tester), {'게임 소개'});

    await tapChip(tester, '푸시업');
    expect(
      shownPage(tester),
      const TutorialPage(ExerciseType.pushUp, TutorialStep.intro),
    );
    expect(find.text('푸시업 1 / 11'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a screen reader hears the four chips as tabs of one tab bar '
      'named 튜토리얼 묶음, with which is chosen; each takes taps 48 high or '
      'more', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, HelpScreen(onStart: () {}), size: const Size(360, 780));
    await tapNext(tester);
    await tapNext(tester);
    for (final (name, chosen, position) in const [
      ('게임 소개', false, '탭 4개 중 1번째'),
      ('푸시업', true, '탭 4개 중 2번째'),
      ('스쿼트', false, '탭 4개 중 3번째'),
      ('운동일지', false, '탭 4개 중 4번째'),
    ]) {
      expect(chip(name), findsOneWidget, reason: name);
      final node = tester.getSemantics(chip(name));
      final data = node.getSemanticsData();
      expect(data.role, SemanticsRole.tab, reason: name);
      expect(data.label, name, reason: name);
      expect(
        data.flagsCollection.isSelected,
        chosen ? Tristate.isTrue : Tristate.isFalse,
        reason: name,
      );
      // What Android reads, which has no tab role: a button, as the
      // segments before were, and where the tab is among the tabs.
      expect(data.flagsCollection.isButton, isTrue, reason: name);
      expect(data.value, position, reason: name);
      expect(data.hasAction(SemanticsAction.tap), isTrue, reason: name);
      expect(node.rect.height, greaterThanOrEqualTo(48), reason: name);
      expect(node.rect.width, greaterThanOrEqualTo(48), reason: name);
      final bar = node.parent!.getSemanticsData();
      expect(bar.role, SemanticsRole.tabBar);
      expect(bar.label, '튜토리얼 묶음');
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    // A tap just inside the top of the 48, above the drawn chip's 40, still
    // jumps.
    final squat = tester.getRect(chip('스쿼트'));
    expect(squat.height, greaterThanOrEqualTo(kMinInteractiveDimension));
    await tester.tapAt(Offset(squat.center.dx, squat.top + 0.5));
    await tester.pumpAndSettle();
    expect(shownPage(tester).exercise, ExerciseType.squat);
    handle.dispose();
  });

  testWidgets("the chips are drawn as the design's (A24TCp): 40 high, 12 "
      'aside, 20 corners, 15; the others white with a 1.5 gray edge and '
      'medium, the chosen lime with a 2 ink edge and bold; spread from 20 to '
      '20 on the 48 row', (tester) async {
    await show(tester, HelpScreen(onStart: () {}), size: const Size(360, 780));
    // 푸시업 4 / 11, as the design.
    for (var page = 0; page < 5; page++) {
      await tapNext(tester);
    }
    expect(find.text('푸시업 4 / 11'), findsOneWidget);
    for (final name in chipNames) {
      final chosen = name == '푸시업';
      expect(tester.getSize(chipBox(name)).height, 40, reason: name);
      final box = tester.widget<Container>(chipBox(name));
      expect(box.padding, const EdgeInsets.symmetric(horizontal: 12));
      final decoration = box.decoration! as ShapeDecoration;
      final shape = decoration.shape as RoundedRectangleBorder;
      expect(shape.borderRadius, const BorderRadius.all(Radius.circular(20)));
      expect(decoration.color, chosen ? AppColors.accent : AppColors.card);
      expect(
        (shape.side.color, shape.side.width),
        chosen ? (AppColors.ink, 2.0) : (AppColors.border, 1.5),
        reason: name,
      );
      final words = tester.widget<Text>(
        find.descendant(of: chip(name), matching: find.byType(Text)),
      );
      expect(words.data, name);
      expect(words.style?.fontSize, 15);
      expect(words.style?.color, AppColors.ink);
      // The design's chips have no letter spacing.
      expect(words.style?.letterSpacing, 0);
      expect(
        words.style?.fontWeight,
        chosen ? FontWeight.w700 : FontWeight.w500,
      );
    }
    final rects = [for (final name in chipNames) tester.getRect(chipBox(name))];
    expect(rects.first.left, 20);
    expect(rects.last.right, 340);
    final gaps = [
      for (var i = 1; i < rects.length; i++) rects[i].left - rects[i - 1].right,
    ];
    for (final gap in gaps) {
      expect(gap, closeTo(gaps.first, 0.01));
    }
    // The 48 row of the two tabs before, so the card under it stays put.
    final bar = tester.getRect(chipBar);
    expect(bar.height, 48);
    for (final rect in rects) {
      expect(rect.center.dy, closeTo(bar.center.dy, 0.01));
    }
  });

  testWidgets('where the four fit, their words keep the design\'s 15 and '
      'the room left goes between them', (tester) async {
    await show(tester, HelpScreen(onStart: () {}));
    for (final name in chipNames) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: chip(name), matching: find.byType(RichText)),
      );
      expect(paragraph.textScaler.scale(15), 15, reason: name);
    }
    final rects = [for (final name in chipNames) tester.getRect(chipBox(name))];
    for (var i = 1; i < rects.length; i++) {
      expect(
        rects[i].left - rects[i - 1].right,
        greaterThan(_minGap),
        reason: '$i',
      );
    }
  });

  for (final scale in const [1.3, 2.0]) {
    testWidgets('at 360×780 with text ×$scale the four chips share one line: '
        'their words shrunk by one factor to one size, at least '
        '${_minGap.toInt()} apart, each chip 40 high and taking taps 48 '
        'high', (tester) async {
      final handle = tester.ensureSemantics();
      await show(
        tester,
        HelpScreen(onStart: () {}),
        size: const Size(360, 780),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      // The size each chip's words are drawn at.
      final sizes = [
        for (final name in chipNames)
          tester
              .renderObject<RenderParagraph>(
                find.descendant(
                  of: chip(name),
                  matching: find.byType(RichText),
                ),
              )
              .textScaler
              .scale(15),
      ];
      for (final size in sizes) {
        expect(size, sizes.first);
      }
      expect(sizes.first, lessThan(15 * scale));
      final rects = [
        for (final name in chipNames) tester.getRect(chipBox(name)),
      ];
      expect(rects.first.left, greaterThanOrEqualTo(20));
      expect(rects.last.right, lessThanOrEqualTo(340));
      for (var i = 1; i < rects.length; i++) {
        expect(rects[i].center.dy, closeTo(rects.first.center.dy, 0.01));
        // Shrunk just enough: the words fill the row down to the least
        // room between the chips, not short of it.
        expect(
          rects[i].left - rects[i - 1].right,
          allOf(greaterThanOrEqualTo(_minGap), lessThan(_minGap + 0.5)),
        );
      }
      for (final name in chipNames) {
        expect(tester.getSize(chipBox(name)).height, 40, reason: name);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: chip(name), matching: find.byType(RichText)),
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: name);
        expect(
          tester.getSemantics(chip(name)).rect.height,
          greaterThanOrEqualTo(48),
          reason: name,
        );
      }
      handle.dispose();
    });
  }

  testWidgets('the card is white with a 2 ink edge and 22 corners', (
    tester,
  ) async {
    await show(tester, HelpScreen(onStart: () {}), size: const Size(360, 780));
    final card = find
        .ancestor(
          of: find.byType(HelpPicture).first,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.position == DecorationPosition.foreground,
          ),
        )
        .first;
    final edge = tester.widget<DecoratedBox>(card).decoration as BoxDecoration;
    expect(edge.border, Border.all(color: AppColors.ink, width: 2));
    expect(edge.borderRadius, const BorderRadius.all(Radius.circular(22)));
    final fill = tester.widget<ColoredBox>(
      find.descendant(of: card, matching: find.byType(ColoredBox)).first,
    );
    expect(fill.color, AppColors.card);
  });

  testWidgets('the pictures keep their own size under a large system text '
      'size; the page\'s words follow it', (tester) async {
    await show(
      tester,
      HelpScreen(onStart: () {}),
      size: const Size(360, 780),
      textScale: 1.3,
    );
    final inPicture = find
        .descendant(
          of: find.byType(HelpPicture).first,
          matching: find.byType(Text),
        )
        .first;
    expect(
      MediaQuery.textScalerOf(tester.element(inPicture)),
      TextScaler.noScaling,
    );
    expect(
      MediaQuery.textScalerOf(tester.element(find.text(pages[0].title)))
          .scale(10),
      moreOrLessEquals(13),
    );
  });

  testWidgets('at 360 wide the picture fills its card edge to edge: 316×248, '
      'the two game pages 316×326, 운동일지 316×248', (tester) async {
    await show(tester, HelpScreen(onStart: () {}), size: const Size(360, 780));
    Size picture() => tester.getSize(
      find.byWidgetPredicate(
        (widget) => widget is HelpPicture && widget.page == shownPage(tester),
      ),
    );
    expect(picture(), const Size(316, 326));
    expect(HelpPicture.sizeOf(TutorialPage.welcome), const Size(316, 326));
    await tapNext(tester);
    expect(picture(), const Size(316, 326));
    expect(HelpPicture.sizeOf(TutorialPage.modes), const Size(316, 326));
    await tapNext(tester);
    expect(picture(), const Size(316, 248));
    expect(HelpPicture.sizeOf(order[2]), const Size(316, 248));
    // The 운동일지 page keeps the exercises' board (A24 spec 4).
    expect(HelpPicture.sizeOf(TutorialPage.archive), const Size(316, 248));
  });

  testWidgets('the current page has the long lime dot with an ink edge; 이전 '
      'is 104×58 beside the one 다음', (tester) async {
    await show(tester, HelpScreen(onStart: () {}), size: const Size(360, 780));
    for (var page = 0; page < 3; page++) {
      await tapNext(tester);
    }
    final dots = find.byType(AnimatedContainer);
    expect(dots, findsNWidgets(11));
    for (var index = 0; index < 11; index++) {
      final shape =
          tester.widget<AnimatedContainer>(dots.at(index)).decoration!
              as ShapeDecoration;
      final side = (shape.shape as StadiumBorder).side;
      if (index == 1) {
        expect(shape.color, AppColors.accent);
        expect(side.color, AppColors.ink);
        expect(tester.getSize(dots.at(index)), const Size(26, 10));
      } else {
        expect(shape.color, AppColors.border, reason: '$index');
        expect(side, BorderSide.none, reason: '$index');
        expect(tester.getSize(dots.at(index)), const Size(10, 10));
      }
    }
    expect(
      tester.getSize(find.widgetWithText(OutlinedButton, '이전')),
      const Size(104, 58),
    );
    expect(find.byType(AccentButton), findsOneWidget);
  });

  testWidgets('page 2 about the game: its title alone, 게임 소개, two dots '
      'with the second on, and the modes picture', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, HelpScreen(onStart: () {}), size: const Size(360, 780));
    final dots = find.byType(AnimatedContainer);
    expect(dots, findsNWidgets(2));
    expect(find.bySemanticsLabel('게임 소개 2장 중 1장'), findsOneWidget);
    await tapNext(tester);
    expect(shownPage(tester), TutorialPage.modes);
    expect(find.text('온라인 대결과 아케이드'), findsOneWidget);
    expect(onPage(find.text('게임 소개')), hasLength(1));
    expect(dots, findsNWidgets(2));
    expect(tester.getSize(dots.at(0)), const Size(10, 10));
    expect(tester.getSize(dots.at(1)), const Size(26, 10));
    expect(find.bySemanticsLabel('게임 소개 2장 중 2장'), findsOneWidget);
    expect(find.byType(TutorialModes), findsOneWidget);
    expect(find.bySemanticsLabel(TutorialModes.label), findsOneWidget);
    handle.dispose();
  });

  group('the 운동일지 page, last (A24)', () {
    testWidgets('from home: 운동일지 above its title, one dot, the 운동일지 '
        'chip chosen, the archive picture, and 완료', (tester) async {
      final handle = tester.ensureSemantics();
      await openFromHome(tester);
      await toLastPage(tester);
      expect(shownPage(tester), TutorialPage.archive);
      expect(find.text('지난 판은 운동일지에서'), findsOneWidget);
      expect(find.text('홈에서 운동일지를 누르면 다시 볼 수 있어요.'), findsOneWidget);
      // The words' 운동일지, not the picture's.
      expect(onPage(find.text('운동일지')), hasLength(1));
      expect(find.text('운동일지 1 / 1'), findsNothing);
      expect(pageDots(), hasLength(1));
      expect(
        tester.getSize(find.byElementPredicate((e) => e == pageDots().single)),
        const Size(26, 10),
      );
      expect(find.bySemanticsLabel('운동일지 1장 중 1장'), findsOneWidget);
      expect(chosenChips(tester), {'운동일지'});
      expect(find.byType(TutorialArchive), findsOneWidget);
      expect(find.bySemanticsLabel(TutorialArchive.label), findsOneWidget);
      expect(find.text('완료'), findsOneWidget);
      expect(find.text('다음'), findsNothing);
      handle.dispose();
    });

    testWidgets("a chip there still jumps to its section's first page", (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await show(tester, HelpScreen(onStart: () {}));
      await toLastPage(tester);
      await tapChip(tester, '스쿼트');
      expect(
        shownPage(tester),
        const TutorialPage(ExerciseType.squat, TutorialStep.intro),
      );
      handle.dispose();
    });

    testWidgets('the squat report is no longer last: 다음, and after sign-up '
        '건너뛰기 without the hint', (tester) async {
      await show(tester, HelpScreen(onStart: () {}));
      for (var page = 1; page < HelpRules.pages.length - 1; page++) {
        await tapNext(tester);
      }
      expect(
        shownPage(tester),
        const TutorialPage(ExerciseType.squat, TutorialStep.report),
      );
      expect(find.text('스쿼트 10 / 10'), findsOneWidget);
      expect(find.text('다음'), findsOneWidget);
      expect(find.text('완료'), findsNothing);
      expect(find.text('건너뛰기'), findsOneWidget);
      expect(find.text('홈 화면의 ?로 다시 볼 수 있어요'), findsNothing);

      await tapNext(tester);
      expect(shownPage(tester), TutorialPage.archive);
      expect(find.text('홈 화면의 ?로 다시 볼 수 있어요'), findsOneWidget);
      expect(find.text('건너뛰기'), findsNothing);
    });

    testWidgets('after sign-up the hint is on the 운동일지 page alone', (
      tester,
    ) async {
      await show(tester, HelpScreen(onStart: () {}));
      for (var index = 0; index < pages.length; index++) {
        if (index > 0) await tapNext(tester);
        expect(
          find.text('홈 화면의 ?로 다시 볼 수 있어요'),
          order[index] == TutorialPage.archive ? findsOneWidget : findsNothing,
          reason: '${order[index]}',
        );
      }
    });

    testWidgets('at 360×780 after sign-up its words stay above the dots and '
        'the page does not scroll', (tester) async {
      await show(
        tester,
        HelpScreen(onStart: () {}),
        size: const Size(360, 780),
      );
      await toLastPage(tester);
      expect(tester.takeException(), isNull);
      final body = tester.getRect(find.text('홈에서 운동일지를 누르면 다시 볼 수 있어요.'));
      final dot = tester.getRect(
        find.byElementPredicate((e) => e == pageDots().single),
      );
      expect(body.bottom, lessThanOrEqualTo(dot.top));
      final scroll = tester.state<ScrollableState>(
        find
            .ancestor(
              of: find.text('지난 판은 운동일지에서'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      expect(
        tester.getSize(
          find.byWidgetPredicate(
            (w) => w is HelpPicture && w.page == TutorialPage.archive,
          ),
        ),
        const Size(316, 248),
      );
    });
  });

  testWidgets('swiping turns the pages too', (tester) async {
    await show(tester, HelpScreen(onStart: () {}));
    await tester.fling(find.text(pages[0].title), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(pages[1].title), findsOneWidget);

    await tester.fling(find.text(pages[1].title), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(pages[0].title), findsOneWidget);
  });

  testWidgets('plays the main-menu music', (tester) async {
    await show(tester, HelpScreen(onStart: () {}));
    expect(
      tester.widget<SoundCues>(find.byType(SoundCues)).music,
      MusicCue.menu,
    );
  });

  testWidgets('after sign-up: no back arrow; 건너뛰기 calls onStart', (
    tester,
  ) async {
    var started = 0;
    await show(tester, HelpScreen(onStart: () => started++));
    expect(find.byTooltip('뒤로'), findsNothing);
    await tester.tap(find.text('건너뛰기'));
    expect(started, 1);
  });

  testWidgets('after sign-up: the last page has 완료 and its hint instead '
      'of 건너뛰기; it calls onStart', (tester) async {
    var started = 0;
    await show(tester, HelpScreen(onStart: () => started++));
    await toLastPage(tester);
    expect(find.text('건너뛰기'), findsNothing);
    expect(find.text('홈 화면의 ?로 다시 볼 수 있어요'), findsOneWidget);
    expect(started, 0);

    await tester.tap(find.text('완료'));
    expect(started, 1);
  });

  testWidgets('from home: no 건너뛰기, and back returns home', (tester) async {
    await openFromHome(tester);
    expect(find.byType(HelpScreen), findsOneWidget);
    expect(find.text('건너뛰기'), findsNothing);

    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('from home: the last page\'s 완료 returns home', (tester) async {
    await openFromHome(tester);
    await toLastPage(tester);
    expect(find.text('홈 화면의 ?로 다시 볼 수 있어요'), findsNothing);

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('titles, lines and the hint stay on one line, shrunk to fit', (
    tester,
  ) async {
    void expectOneLine(String text) {
      final words = find.text(text);
      expect(tester.widget<Text>(words).maxLines, 1, reason: text);
      expect(tester.widget<Text>(words).softWrap, isFalse, reason: text);
      expect(
        find.ancestor(of: words, matching: find.byType(FittedBox)),
        findsOneWidget,
        reason: text,
      );
    }

    await show(tester, HelpScreen(onStart: () {}), size: const Size(320, 640));
    for (var index = 0; index < pages.length; index++) {
      if (index > 0) await tapNext(tester);
      expectOneLine(pages[index].title);
      if (pages[index].hasBody) expectOneLine(pages[index].body);
      expect(tester.takeException(), isNull);
    }
    expectOneLine('홈 화면의 ?로 다시 볼 수 있어요');
  });

  for (final (size, scale) in const [
    (Size(412, 915), 1.0),
    (Size(360, 740), 1.0),
    (Size(360, 780), 1.3),
    (Size(320, 640), 1.0),
  ]) {
    testWidgets('every page fits ${size.width.toInt()}×${size.height.toInt()} '
        'at text ×$scale: no overflow, the one button on screen', (
      tester,
    ) async {
      await show(
        tester,
        HelpScreen(onStart: () {}),
        size: size,
        textScale: scale,
      );
      for (var page = 0; page < pages.length; page++) {
        if (page > 0) await tapNext(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(AccentButton), findsOneWidget);
        expect(
          tester.getBottomLeft(find.byType(AccentButton)).dy,
          lessThanOrEqualTo(size.height),
        );
      }
    });
  }

  group('튜토리얼 텔레메트리 (P17)', () {
    Future<Telemetry> showWith(WidgetTester tester, Widget home) async {
      final telemetry = Telemetry();
      // Held still, as in [show], so pumpAndSettle returns.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Provider<Telemetry>.value(
          value: telemetry,
          child: MaterialApp(theme: AppTheme.light, home: home),
        ),
      );
      await tester.pumpAndSettle();
      return telemetry;
    }

    List<Map<String, Object?>> ends(Telemetry t) =>
        t.pending.where((e) => e['event'] == 'tutorial_finished').toList();

    testWidgets('the first page records the start; 건너뛰기 records skipped '
        'once', (tester) async {
      var started = 0;
      final telemetry = await showWith(
        tester,
        HelpScreen(onStart: () => started++),
      );
      expect(telemetry.pending.single['event'], 'tutorial_started');
      expect(
        telemetry.pending.single['pages_total'],
        TutorialViewModel().pages.length,
      );
      await tester.tap(find.text('건너뛰기'));
      await tester.pumpWidget(const SizedBox());
      expect(started, 1);
      expect(ends(telemetry).single['result'], 'skipped');
      expect(ends(telemetry).single['last_page'], 1);
    });

    testWidgets('완료 on the last page records completed', (tester) async {
      final telemetry = await showWith(tester, HelpScreen(onStart: () {}));
      final pages = TutorialViewModel().pages.length;
      for (var i = 1; i < pages; i++) {
        await tester.tap(find.text('다음'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('완료'));
      await tester.pumpWidget(const SizedBox());
      expect(ends(telemetry).single['result'], 'completed');
      expect(ends(telemetry).single['last_page'], pages);
    });

    testWidgets('closing on the squat report, no longer last, is skipped at '
        'page 23 of 24 (A24)', (tester) async {
      final telemetry = await showWith(tester, HelpScreen(onStart: () {}));
      expect(telemetry.pending.single['pages_total'], 24);
      for (var i = 1; i < 23; i++) {
        await tester.tap(find.text('다음'));
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox());
      expect(ends(telemetry).single['result'], 'skipped');
      expect(ends(telemetry).single['last_page'], 23);
    });

    testWidgets('jumping by the chips records nothing (A24 spec 4.1)', (
      tester,
    ) async {
      final telemetry = await showWith(tester, HelpScreen(onStart: () {}));
      for (final name in const ['운동일지', '스쿼트', '게임 소개', '푸시업']) {
        await tapChip(tester, name);
      }
      expect(telemetry.pending.single['event'], 'tutorial_started');
    });

    testWidgets('closing the onboarding tutorial mid-way is skipped at its '
        'page', (tester) async {
      final telemetry = await showWith(tester, HelpScreen(onStart: () {}));
      await tester.tap(find.text('다음'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      expect(ends(telemetry).single['result'], 'skipped');
      expect(ends(telemetry).single['last_page'], 2);
    });

    testWidgets('the help opened again from home is not the onboarding: '
        'nothing is recorded', (tester) async {
      final telemetry = await showWith(tester, const HelpScreen());
      await tester.tap(find.text('다음'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      expect(telemetry.pending, isEmpty);
    });
  });
}
