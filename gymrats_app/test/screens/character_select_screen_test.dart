import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/screens/character_select_screen.dart';
import 'package:gymrats_app/services/user/character_store.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/character_viewmodel.dart';
import 'package:gymrats_app/widgets/accent_button.dart';
import 'package:gymrats_app/widgets/character_figure.dart';
import 'package:gymrats_app/widgets/character_idle_rig.dart';
import 'package:provider/provider.dart';

void main() {
  late MemoryCharacterStore store;
  late CharacterViewModel account;

  // A tap that misses its target must fail here, not pass with nothing done.
  setUpAll(() => WidgetController.hitTestWarningShouldBeFatal = true);

  setUp(() async {
    store = MemoryCharacterStore()..values[7] = 'kangaroo';
    account = CharacterViewModel(store: store);
    await account.load(7);
    addTearDown(account.dispose);
  });

  /// The preview idles on its own clock, so the tests move time by hand
  /// instead of settling.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// The selection over a stub page ('below') over the first page
  /// ('root'), with the app's character above the navigator as in main.dart.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(360, 780),
    double textScale = 1,
    bool reducedMotion = false,
    CharacterViewModel? characters,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ChangeNotifierProvider<CharacterViewModel>.value(
        value: characters ?? account,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reducedMotion),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => Scaffold(
                      body: TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const CharacterSelectScreen(),
                          ),
                        ),
                        child: const Text('below'),
                      ),
                    ),
                  ),
                ),
                child: const Text('root'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('root'));
    await settle(tester);
    await tester.tap(find.text('below'));
    await settle(tester);
  }

  /// A cell, by the name its screen reader label starts with.
  Finder cell(String name) => find.byWidgetPredicate(
    (w) =>
        w is Semantics &&
        w.properties.button == true &&
        (w.properties.label?.startsWith('$name, ') ?? false),
  );

  String previewId(WidgetTester tester) => tester
      .widget<CharacterIdleFigure>(find.byType(CharacterIdleFigure))
      .characterId;

  /// The big name at the top right.
  Finder bigName(WidgetTester tester) => find.byWidgetPredicate(
    (w) =>
        w is Text &&
        w.style ==
            Theme.of(tester.element(find.byType(CharacterSelectScreen)))
                .textTheme
                .characterBigName,
  );

  testWidgets('shows the account\'s character large, its number and name, '
      'and the five characters as face cells', (tester) async {
    await open(tester);
    expect(find.text('02 / CHARACTER'), findsOneWidget);
    expect(previewId(tester), 'kangaroo');
    final preview = tester.widget<CharacterIdleFigure>(
      find.byType(CharacterIdleFigure),
    );
    expect(preview.scale, 2.45);
    expect(preview.side.name, 'me');
    expect(find.text('02 / 05'), findsOneWidget);
    // The name at the top right and in the picked cell's tag.
    expect(tester.widget<Text>(bigName(tester)).data, '그루');
    expect(find.text('그루'), findsNWidgets(2));
    // No line of words about the character, no other name written.
    expect(find.text('캥거루 · 키 큰 점프 선수'), findsNothing);
    for (final name in ['GYM마우스', '곰탱이', '펭뚱이', '물렁범']) {
      expect(find.text(name), findsNothing, reason: name);
      expect(cell(name), findsOneWidget, reason: name);
    }
    expect(find.text('RepBot'), findsNothing);
    // Five still pictures in the cells, one large idling one.
    final cells = tester
        .widgetList<CharacterFigure>(
          find.descendant(
            of: find.byType(InkWell),
            matching: find.byType(CharacterFigure),
          ),
        )
        .map((figure) => figure.characterId);
    expect(cells, ['mouse', 'kangaroo', 'bear', 'penguin', 'seal']);
    expect(find.text('이 캐릭터로 하기'), findsOneWidget);
    expect(find.byType(AccentButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tapped cell changes the preview, the number and the name, '
      'and nothing is saved yet', (tester) async {
    await open(tester);
    await tester.tap(cell('펭뚱이'));
    await settle(tester);
    expect(previewId(tester), 'penguin');
    expect(tester.widget<Text>(bigName(tester)).data, '펭뚱이');
    expect(find.text('펭뚱이'), findsNWidgets(2));
    expect(find.text('04 / 05'), findsOneWidget);
    expect(find.text('그루'), findsNothing);
    expect(account.characterId, 'kangaroo');
    expect(store.values[7], 'kangaroo');
  });

  testWidgets('이 캐릭터로 하기 saves the pick for the account and goes back', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(cell('물렁범'));
    await settle(tester);
    await tester.tap(find.text('이 캐릭터로 하기'));
    await settle(tester);
    expect(find.byType(CharacterSelectScreen), findsNothing);
    expect(find.text('below'), findsOneWidget);
    expect(account.characterId, 'seal');
    expect(store.values[7], 'seal');
  });

  group('while a slow save runs', () {
    late _SlowStore slow;
    late CharacterViewModel characters;

    /// Made inside the test, so the save finishes on the test's clock.
    Future<void> slowAccount() async {
      slow = _SlowStore();
      characters = CharacterViewModel(store: slow);
      addTearDown(characters.dispose);
      await characters.load(7);
    }

    testWidgets('a second tap on 이 캐릭터로 하기 goes back only once', (
      tester,
    ) async {
      await slowAccount();
      await open(tester, characters: characters);
      await tester.tap(cell('물렁범'));
      await tester.pump();
      await tester.tap(find.text('이 캐릭터로 하기'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('이 캐릭터로 하기'));
      await tester.pump(const Duration(milliseconds: 50));
      slow.written.complete();
      await settle(tester);
      expect(find.byType(CharacterSelectScreen), findsNothing);
      expect(find.text('below'), findsOneWidget);
      expect(slow.writes, 1);
      expect(characters.characterId, 'seal');
    });

    testWidgets('back during the save goes back only once', (tester) async {
      await slowAccount();
      await open(tester, characters: characters);
      await tester.tap(cell('곰탱이'));
      await tester.pump();
      await tester.tap(find.text('이 캐릭터로 하기'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byTooltip('뒤로'));
      // The save ends while the page is still sliding away.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CharacterSelectScreen), findsOneWidget);
      slow.written.complete();
      await settle(tester);
      expect(find.text('below'), findsOneWidget);
      expect(find.text('root'), findsNothing);
      expect(characters.characterId, 'bear');
    });
  });

  testWidgets('the layout and type follow the design (Ui12CharFinal; its '
      'cards Ui12CharSel v c)', (tester) async {
    await open(tester, reducedMotion: true);
    final text = Theme.of(tester.element(find.byType(CharacterSelectScreen)))
        .textTheme;
    TextStyle styleOf(Finder finder) => tester.widget<Text>(finder).style!;

    // Type: Oxanium for the tag and the number, Do Hyeon 50 for the name,
    // Do Hyeon for the cell's tag and the button.
    expect(styleOf(find.text('02 / CHARACTER')), text.characterPageTag);
    expect(text.characterPageTag.fontFamily, AppFonts.number);
    expect(text.characterPageTag.fontSize, 12);
    expect(text.characterPageTag.letterSpacing, 3);
    expect(styleOf(find.text('02 / 05')), text.characterNumber);
    expect(text.characterNumber.fontWeight, FontWeight.w800);
    expect(text.characterBigName.fontFamily, AppFonts.display);
    expect(text.characterBigName.fontSize, 50);
    expect(styleOf(find.text('이 캐릭터로 하기')), text.characterButton);
    expect(text.characterButton.fontSize, 22);
    final tag = find.byWidgetPredicate(
      (w) => w is Text && w.data == '그루' && w.style == text.characterTagName,
    );
    expect(tag, findsOneWidget);
    expect(text.characterTagName.fontFamily, AppFonts.display);
    expect(text.characterTagName.fontSize, 13);

    // The stage down to the line at 588 (spec 12.1), the bands on it; the
    // character's feet in the middle, 22 over the line, on its shadow: the
    // character and the shadow stay where they were.
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is CharacterSelectBandsPainter,
      ),
      findsOneWidget,
    );
    final figure = tester.getRect(find.byType(CharacterIdleFigure));
    expect(figure.left + 70 * 2.45, 180);
    expect(figure.top + 150 * 2.45, closeTo(588 - 22, 1e-9));
    final bands = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is CharacterSelectBandsPainter,
      ),
    );
    expect(bands.bottom, 588);
    final shadow = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is ShapeDecoration &&
          (w.decoration as ShapeDecoration).shape is OvalBorder,
    );
    expect(tester.getRect(shadow), Rect.fromLTWH(82, 556, 196, 20));

    // The name block: its right edge 22 from the screen's, the name's box
    // ending where its 4 of padding start.
    expect(tester.getRect(find.text('02 / 05')).right, 360 - 22);

    // The cards (spec 12.1): 60 x 76, 5 apart, in the middle under the line
    // at 598; the picked one 4 higher.
    final mouse = tester.getRect(
      find
          .descendant(of: cell('GYM마우스'), matching: find.byType(Material))
          .first,
    );
    expect(mouse.size, const Size(60, 76));
    expect(mouse.left, 20);
    expect(mouse.top, 598);
    final picked = tester.getRect(
      find.descendant(of: cell('그루'), matching: find.byType(Material)).first,
    );
    expect(picked.size, const Size(60, 76));
    expect(picked.left, mouse.right + 5);
    expect(picked.top, 598 - 4);
    final seal = tester.getRect(
      find.descendant(of: cell('물렁범'), matching: find.byType(Material)).first,
    );
    expect(seal.right, 360 - 20);

    // The line has no ink tick any more (spec 12.1): nothing ink-filled
    // under the stage.
    expect(
      find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == AppColors.ink,
      ),
      findsNothing,
    );
    // The grid is the design's: 24 apart at 7%.
    final grid = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is CharacterSelectGridPainter,
    );
    expect(grid, findsOneWidget);
    expect(CharacterSelectGridPainter.spacing, 24);
    expect(CharacterSelectGridPainter.alpha, 0.07);
    // The tag: 6 under the cells, under the middle of the picked one.
    final tagRect = tester.getRect(
      find.ancestor(of: tag, matching: find.byType(Container)).first,
    );
    expect(tagRect.top, 598 + 76 + 6);
    expect(tagRect.height, 20);
    expect(tagRect.center.dx, closeTo(picked.center.dx, 1e-9));

    // The button: 232 x 52 in the middle, 18 over the bottom, at 710 (the
    // design's 712 is not taken; 10 under the tag is enough, user).
    final button = tester.getRect(
      find
          .ancestor(of: find.text('이 캐릭터로 하기'), matching: find.byType(Material))
          .first,
    );
    expect(button, const Rect.fromLTWH(64, 710, 232, 52));
  });

  testWidgets('each card shows its character\'s face, cropped as the design '
      'does: its crop x 0.66 x 60/56 x 1.16, the face at (28, 31) inside the '
      'edge (spec 12.1)', (tester) async {
    await open(tester, reducedMotion: true);
    const names = {
      'mouse': 'GYM마우스',
      'kangaroo': '그루',
      'bear': '곰탱이',
      'penguin': '펭뚱이',
      'seal': '물렁범',
    };
    expect(names.keys, CharacterSelectFaces.faces.keys);
    for (final MapEntry(key: id, value: (face, crop))
        in CharacterSelectFaces.faces.entries) {
      final scaled = find
          .ancestor(
            of: find.byWidgetPredicate(
              (w) => w is CharacterFigure && w.characterId == id,
            ),
            matching: find.byType(Transform),
          )
          .first;
      final transform = tester.widget<Transform>(scaled);
      expect(transform.origin, face, reason: id);
      expect(
        transform.transform.entry(0, 0),
        closeTo(crop * 0.66 * 60 / 56 * 1.16, 1e-9),
        reason: id,
      );
      // The face's point, left where it is by the scale around it, sits at
      // (28, 31) inside the card's edge (3 on the picked 그루, else 2).
      final card = tester.getRect(
        find
            .descendant(of: cell(names[id]!), matching: find.byType(Material))
            .first,
      );
      final edge = id == 'kangaroo' ? 3.0 : 2.0;
      expect(
        tester.getTopLeft(scaled) + face,
        card.topLeft + Offset(edge + 28, edge + 31),
        reason: id,
      );
    }
  });

  testWidgets('opened while the saved character is still read, 이 캐릭터로 '
      '하기 says so and cannot be pressed; then the preview takes the saved '
      'one and the button saves', (tester) async {
    final slow = _SlowReadStore()..saved[7] = 'seal';
    final reading = CharacterViewModel(store: slow);
    addTearDown(reading.dispose);
    unawaited(reading.load(7));
    await open(tester, characters: reading);
    expect(find.text('저장된 캐릭터를 불러오는 중…'), findsOneWidget);
    expect(previewId(tester), 'mouse');
    // The line takes the tag's row, under the cards and over the button
    // (spec 12.1 leaves 10 between the tag and the button); no tag yet.
    final text = Theme.of(tester.element(find.byType(CharacterSelectScreen)))
        .textTheme;
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && w.style == text.characterTagName,
      ),
      findsNothing,
    );
    final line = tester.getRect(find.text('저장된 캐릭터를 불러오는 중…'));
    expect(line.top, greaterThanOrEqualTo(598 + 76 + 6));
    expect(line.bottom, lessThanOrEqualTo(598 + 76 + 6 + 20));
    // The block keeps its height: the button stays where it is.
    expect(
      tester.getRect(
        find
            .ancestor(
              of: find.text('이 캐릭터로 하기'),
              matching: find.byType(Material),
            )
            .first,
      ),
      const Rect.fromLTWH(64, 710, 232, 52),
    );
    await tester.tap(find.text('이 캐릭터로 하기'), warnIfMissed: false);
    await settle(tester);
    expect(find.byType(CharacterSelectScreen), findsOneWidget);
    expect(slow.writes, 0);

    slow.finishRead();
    await settle(tester);
    expect(find.text('저장된 캐릭터를 불러오는 중…'), findsNothing);
    expect(previewId(tester), 'seal');
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && w.data == '물렁범' && w.style == text.characterTagName,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('이 캐릭터로 하기'));
    await settle(tester);
    expect(find.byType(CharacterSelectScreen), findsNothing);
    expect(slow.saved[7], 'seal');
    expect(slow.writes, 1);
  });

  testWidgets('back goes back without saving', (tester) async {
    await open(tester);
    await tester.tap(cell('곰탱이'));
    await settle(tester);
    await tester.tap(find.byTooltip('뒤로'));
    await settle(tester);
    expect(find.byType(CharacterSelectScreen), findsNothing);
    expect(account.characterId, 'kangaroo');
    expect(store.values[7], 'kangaroo');
  });

  testWidgets('each cell says its name and animal, and which is picked', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('그루, 캥거루')),
      matchesSemantics(
        label: '그루, 캥거루',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('곰탱이, 곰')),
      matchesSemantics(
        label: '곰탱이, 곰',
        isButton: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    // The page's heading, as the old title was.
    expect(
      tester.getSemantics(find.bySemanticsLabel('캐릭터 선택')),
      matchesSemantics(label: '캐릭터 선택', isHeader: true),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('the picked cell is lime with a thicker ink edge and its name '
      'tag under it', (tester) async {
    await open(tester);
    Material materialOf(String name) => tester.widget<Material>(
      find.descendant(of: cell(name), matching: find.byType(Material)).first,
    );
    double edgeOf(String name) =>
        (materialOf(name).shape! as RoundedRectangleBorder).side.width;
    expect(materialOf('곰탱이').color, AppColors.card);
    expect(edgeOf('곰탱이'), 2);
    expect(find.text('곰탱이'), findsNothing);
    await tester.tap(cell('곰탱이'));
    await settle(tester);
    expect(materialOf('곰탱이').color, AppColors.accent);
    expect(edgeOf('곰탱이'), 3);
    expect(edgeOf('GYM마우스'), 2);
    // The tag under the cell and the name at the top right.
    expect(find.text('곰탱이'), findsNWidgets(2));
  });

  testWidgets('with reduced motion the character stands in its rest pose', (
    tester,
  ) async {
    await open(tester, reducedMotion: true);
    final figure = tester.widget<CharacterFigure>(
      find.descendant(
        of: find.byType(CharacterIdleFigure),
        matching: find.byType(CharacterFigure),
      ),
    );
    expect(
      figure.idle,
      same(
        CharacterIdleRig.standard.motionOf('kangaroo', IdleKind.select)!.rest,
      ),
    );
  });

  testWidgets('while the saved character is read on a 320 x 640 phone at '
      '1.3× text, its line fits the tag\'s row and nothing overflows', (
    tester,
  ) async {
    final slow = _SlowReadStore()..saved[7] = 'seal';
    final reading = CharacterViewModel(store: slow);
    addTearDown(reading.dispose);
    unawaited(reading.load(7));
    const size = Size(320, 640);
    await open(tester, size: size, textScale: 1.3, characters: reading);
    expect(tester.takeException(), isNull);
    final line = tester.getRect(find.text('저장된 캐릭터를 불러오는 중…'));
    final button = tester.getRect(
      find
          .ancestor(of: find.text('이 캐릭터로 하기'), matching: find.byType(Material))
          .first,
    );
    expect(button.bottom, size.height - 18);
    // The tag's row: 6 under the cards, 20 high, 10 over the button.
    expect(line.left, greaterThanOrEqualTo(0));
    expect(line.right, lessThanOrEqualTo(size.width));
    expect(line.bottom, lessThanOrEqualTo(button.top - 10));
    expect(line.top, greaterThanOrEqualTo(button.top - 10 - 20));
    slow.finishRead();
    await settle(tester);
  });

  for (final (size, textScale) in [
    (const Size(320, 640), 1.0),
    (const Size(320, 640), 1.3),
    (const Size(360, 780), 1.3),
    (const Size(360, 780), 2.0),
  ]) {
    testWidgets('fits a ${size.width.toInt()} x ${size.height.toInt()} '
        'phone at $textScale× text: nothing overflows, the cells and the '
        'button keep to the bottom, the character keeps under the name', (
      tester,
    ) async {
      await open(tester, size: size, textScale: textScale);
      expect(tester.takeException(), isNull);
      final button = tester.getRect(
        find
            .ancestor(
              of: find.text('이 캐릭터로 하기'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(button.bottom, size.height - 18);
      expect(button.size, const Size(232, 52));
      for (final name in ['GYM마우스', '물렁범']) {
        final rect = tester.getRect(cell(name));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
      }
      // Every name stays inside the screen on one line, at the top right
      // and in the tag under its cell.
      for (final name in ['GYM마우스', '그루', '곰탱이', '펭뚱이', '물렁범']) {
        await tester.tap(cell(name));
        await settle(tester);
        for (final rect in [
          tester.getRect(bigName(tester)),
          tester.getRect(
            find
                .ancestor(
                  of: find.byWidgetPredicate(
                    (w) =>
                        w is Text &&
                        w.data == name &&
                        w.style != tester.widget<Text>(bigName(tester)).style,
                  ),
                  matching: find.byType(Container),
                )
                .first,
          ),
        ]) {
          expect(rect.left, greaterThanOrEqualTo(0), reason: name);
          expect(rect.right, lessThanOrEqualTo(size.width), reason: name);
        }
        expect(tester.takeException(), isNull, reason: name);
      }
      // The character's box starts under the name block.
      final figure = tester.getRect(find.byType(CharacterIdleFigure));
      final name = tester.getRect(bigName(tester));
      expect(figure.top, greaterThan(name.bottom));
    });
  }
}

class _SlowReadStore implements CharacterStore {
  final saved = <int, String>{};
  final _reads = <(Completer<String>, String)>[];
  int writes = 0;

  void finishRead() {
    for (final (answer, value) in _reads) {
      answer.complete(value);
    }
    _reads.clear();
  }

  @override
  Future<String> read(int accountId) {
    final answer = Completer<String>();
    _reads.add((answer, saved[accountId] ?? 'mouse'));
    return answer.future;
  }

  @override
  Future<void> write(int accountId, String characterId) async {
    writes++;
    saved[accountId] = characterId;
  }
}

/// Saves only when told to, like a slow phone.
class _SlowStore implements CharacterStore {
  final written = Completer<void>();
  int writes = 0;

  @override
  Future<String> read(int accountId) async => 'kangaroo';

  @override
  Future<void> write(int accountId, String characterId) {
    writes++;
    return written.future;
  }
}
