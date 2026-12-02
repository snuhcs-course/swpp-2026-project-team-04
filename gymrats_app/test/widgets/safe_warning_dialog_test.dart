import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/safe_warning_dialog.dart';
import 'package:gymrats_app/widgets/safe_warning_picture.dart';

import 'battle_test_support.dart';

void main() {
  bool? seen;

  /// A page whose 'ask' button shows the warning and keeps its answer.
  Future<void> open(
    WidgetTester tester, {
    Duration? autoClose,
    String? characterId,
    Size size = const Size(412, 915),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    seen = null;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => seen = await showSafeWarning(
                context,
                autoClose: autoClose,
                characterId: characterId,
              ),
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsOneWidget);
  }

  final button = find.descendant(
    of: find.byType(SafeWarningDialog),
    matching: find.byType(FilledButton),
  );
  final picture = find.byType(SafeWarningPicture);
  const title = '무리는 금물!';
  const message = '숨이 차거나 아프면\n바로 멈춰요.';
  const note = '알겠어요를 누르면 자세 세팅을 시작해요';

  /// The card, not the Dialog widget, which spans the whole screen.
  Rect card(WidgetTester tester) => tester.getRect(
    find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(SingleChildScrollView),
    ),
  );

  testWidgets('the character picture, then 무리는 금물!, the message and a '
      'lime 알겠어요 with the next step under it', (tester) async {
    await open(tester);
    expect(picture, findsOneWidget);
    // Drawn, not an image file.
    expect(
      find.descendant(
        of: find.byType(SafeWarningDialog),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    expect(
      tester.widget<Dialog>(find.byType(Dialog)).backgroundColor,
      AppColors.card,
    );

    final theme = Theme.of(tester.element(find.byType(SafeWarningDialog)));
    expect(
      tester.widget<Text>(find.text(title)).style,
      theme.textTheme.headlineSmall,
    );
    expect(
      tester.widget<Text>(find.text(message)).style!.color,
      AppColors.textSecondary,
    );
    expect(find.text('알겠어요'), findsOneWidget);
    expect(find.text(note), findsOneWidget);
    // The old words are gone.
    for (final old in ['무리하지 마세요', '확인', '확인을 누르면 자세 세팅을 시작할 수 있어요']) {
      expect(find.text(old), findsNothing, reason: old);
    }
    // FilledButton paints with the theme's primary, the lime accent, here
    // with an ink edge (palette B), 54 high.
    expect(theme.colorScheme.primary, AppColors.accent);
    final ok = tester.widget<FilledButton>(button);
    expect(
      (ok.style!.shape!.resolve({})! as RoundedRectangleBorder).side,
      const BorderSide(color: AppColors.ink, width: 2),
    );
    expect(tester.getSize(button).height, 54);

    // Top to bottom: picture, title, message, button, note; the gaps 20, 8,
    // 24 and 12 as before.
    final rects = [
      picture,
      find.text(title),
      find.text(message),
      button,
      find.text(note),
    ].map(tester.getRect).toList();
    final order = [for (final rect in rects) rect.top];
    expect(order, orderedEquals([...order]..sort()));
    expect(rects[1].top - rects[0].bottom, AppSpacing.s20);
    expect(rects[2].top - rects[1].bottom, AppSpacing.s8);
    expect(rects[3].top - rects[2].bottom, AppSpacing.s24);
    expect(rects[4].top - rects[3].bottom, AppSpacing.s12);
  });

  testWidgets('the picture fills the card\'s inside, 150 high, with no '
      'padding around it', (tester) async {
    await open(tester, size: const Size(360, 780));
    final inside = card(tester).deflate(AppSpacing.s24);
    expect(tester.getRect(picture).left, inside.left);
    expect(tester.getSize(picture), const Size(248, 150));
    expect(card(tester).top + AppSpacing.s24, tester.getRect(picture).top);
  });

  testWidgets('it draws the character it is given', (tester) async {
    await open(tester, characterId: 'bear');
    expect(tester.widget<SafeWarningPicture>(picture).characterId, 'bear');
    expect(find.bySemanticsLabel('곰탱이가 운동하다 힘들어 땀을 흘리는 모습'), findsOneWidget);
  });

  testWidgets('without a character it draws GYM마우스', (tester) async {
    await open(tester);
    expect(
      find.bySemanticsLabel(SafeWarningPicture.labelFor('mouse')),
      findsOneWidget,
    );
  });

  testWidgets('알겠어요 closes it and answers true', (tester) async {
    await open(tester);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsNothing);
    expect(seen, isTrue);
  });

  testWidgets('back closes it and answers false', (tester) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsNothing);
    expect(seen, isFalse);
  });

  testWidgets('removed some other way it answers null', (tester) async {
    await open(tester, autoClose: const Duration(seconds: 5));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsNothing);
    expect(seen, isNull);
    // Its countdown went with it.
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('ask'), findsOneWidget);
  });

  testWidgets('a tap outside keeps it open', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsOneWidget);
    expect(seen, isNull);
    await tester.tap(button);
    await tester.pumpAndSettle();
  });

  testWidgets('with autoClose the line under 알겠어요 counts down each second, '
      'the button shows no count, and it closes itself with true', (
    tester,
  ) async {
    await open(tester, autoClose: const Duration(seconds: 5));
    expect(find.text('5초 뒤 자동으로 닫혀요'), findsOneWidget);
    expect(find.text(note), findsNothing);
    for (final left in [4, 3, 2, 1]) {
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('$left초 뒤 자동으로 닫혀요'), findsOneWidget);
      // The button's words stay as they are.
      expect(
        find.descendant(of: button, matching: find.byType(Text)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: button, matching: find.text('알겠어요')),
        findsOneWidget,
      );
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsNothing);
    expect(seen, isTrue);
  });

  testWidgets('알겠어요 during the countdown answers once and stops it', (
    tester,
  ) async {
    await open(tester, autoClose: const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(seen, isTrue);
    // Had the countdown kept going, it would pop the page under it.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('ask'), findsOneWidget);
  });

  testWidgets('back during the countdown answers false and stops it', (
    tester,
  ) async {
    await open(tester, autoClose: const Duration(seconds: 5));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(seen, isFalse);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('ask'), findsOneWidget);
  });

  for (final size in [const Size(360, 640), const Size(640, 360)]) {
    testWidgets('fits ${size.width.toInt()}x${size.height.toInt()} without '
        'overflow', (tester) async {
      await open(tester, size: size);
      expect(tester.takeException(), isNull);
      expect(card(tester).width, lessThanOrEqualTo(360));
      // On a short screen it scrolls; 알겠어요 is reachable at the bottom.
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(seen, isTrue);
    });
  }

  testWidgets('on a 320 phone the picture shrinks to the card\'s inside', (
    tester,
  ) async {
    await open(tester, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
    final inside = card(tester).deflate(AppSpacing.s24);
    expect(inside.width, 208);
    final size = tester.getSize(picture);
    expect(size.width, 208);
    expect(size.height, moreOrLessEquals(150 * 208 / 248));
  });

  // Last in the file: the fonts stay loaded for the rest of the run.
  group('with the real fonts', () {
    // Laid-out height over one line's height, at the text size in use.
    int lines(WidgetTester tester, String text) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
      final style = tester.widget<Text>(find.text(text)).style!;
      final line = paragraph.textScaler.scale(style.fontSize!) * style.height!;
      final count = paragraph.size.height / line;
      expect(count, moreOrLessEquals(count.roundToDouble(), epsilon: 0.1));
      return count.round();
    }

    // Shown width over laid-out width: below 1 when the text is shrunk.
    double shown(WidgetTester tester, String text) =>
        tester.getRect(find.text(text)).width /
        tester.getSize(find.text(text)).width;

    for (final size in const [Size(360, 640), Size(360, 780), Size(412, 915)]) {
      testWidgets('at ${size.width.toInt()}x${size.height.toInt()} the '
          'message keeps its two lines and the notes their one, at full '
          'size', (tester) async {
        await tester.runAsync(loadBattleFonts);
        await open(tester, size: size);
        expect(lines(tester, message), 2);
        expect(lines(tester, note), 1);
        for (final text in [title, message, note]) {
          expect(shown(tester, text), 1, reason: text);
          final rect = tester.getRect(find.text(text));
          expect(rect.left, greaterThanOrEqualTo(card(tester).left));
          expect(rect.right, lessThanOrEqualTo(card(tester).right));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('online at 360x780 the counting line keeps its one line', (
      tester,
    ) async {
      await tester.runAsync(loadBattleFonts);
      await open(
        tester,
        size: const Size(360, 780),
        autoClose: const Duration(seconds: 5),
      );
      expect(lines(tester, '5초 뒤 자동으로 닫혀요'), 1);
      expect(shown(tester, '5초 뒤 자동으로 닫혀요'), 1);
    });

    for (final autoClose in [null, const Duration(seconds: 5)]) {
      testWidgets('at 360x780 and text scale 1.3 '
          '(${autoClose == null ? 'AI' : 'online'}) nothing overflows and '
          '알겠어요 stays a large target', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.runAsync(loadBattleFonts);
        await open(tester, size: const Size(360, 780), autoClose: autoClose);
        expect(tester.takeException(), isNull);
        final inside = card(tester);
        for (final text in [
          title,
          message,
          autoClose == null ? note : '5초 뒤 자동으로 닫혀요',
        ]) {
          final rect = tester.getRect(find.text(text));
          expect(rect.left, greaterThanOrEqualTo(inside.left), reason: text);
          expect(rect.right, lessThanOrEqualTo(inside.right), reason: text);
        }
        final target = tester.getSize(button);
        expect(target.height, greaterThanOrEqualTo(kMinInteractiveDimension));
        expect(target.width, greaterThanOrEqualTo(kMinInteractiveDimension));
        // The whole card fits on the screen without scrolling.
        final scroll = tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(Scrollable),
          ),
        );
        expect(scroll.position.maxScrollExtent, 0);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(seen, isTrue);
      });
    }

    testWidgets('at text scale 2 the lines wrap at the size asked for', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(loadBattleFonts);
      await open(tester, size: const Size(360, 780));
      for (final text in [message, note]) {
        expect(
          find.ancestor(of: find.text(text), matching: find.byType(FittedBox)),
          findsNothing,
        );
        expect(shown(tester, text), 1);
      }
      expect(lines(tester, message), greaterThan(2));
      expect(lines(tester, note), greaterThan(1));
      expect(tester.takeException(), isNull);
    });
  });
}
