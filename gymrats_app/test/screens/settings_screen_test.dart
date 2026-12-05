import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/main.dart';
import 'package:gymrats_app/models/user_profile.dart';
import 'package:gymrats_app/screens/body_settings_screen.dart';
import 'package:gymrats_app/screens/help_screen.dart';
import 'package:gymrats_app/screens/settings_screen.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/auth_viewmodel.dart';
import 'package:gymrats_app/services/user/user_repository.dart';
import 'package:gymrats_app/viewmodels/settings_viewmodel.dart';
import 'package:gymrats_app/widgets/exit_dialog.dart';
import 'package:provider/provider.dart';

import '../support/fakes.dart';

void main() {
  // A tap that misses its target must fail here, not pass with nothing done.
  setUpAll(() => WidgetController.hitTestWarningShouldBeFatal = true);

  late SettingsViewModel vm;
  late int loggedOut;

  /// Opens settings over a stub page, as home opens it, under the app's
  /// settings view model [vm].
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.text('below'));
    await tester.pumpAndSettle();
  }

  /// The app with the settings view model above its navigator, as main.dart
  /// has it, then settings opened.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(412, 915),
    bool canLogOut = true,
    String nickname = '우현',
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    loggedOut = 0;
    vm = SettingsViewModel();
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsViewModel>.value(
        value: vm,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(
                      nickname: nickname,
                      onLogOut: canLogOut ? () async => loggedOut++ : null,
                    ),
                  ),
                ),
                child: const Text('below'),
              ),
            ),
          ),
          routes: {
            GymRatsApp.helpRoute: (_) => const HelpScreen(),
            GymRatsApp.characterRoute: (_) =>
                const Scaffold(body: Text('character page')),
          },
        ),
      ),
    );
    await openSettings(tester);
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  bool switchOf(WidgetTester tester, String title) => tester
      .widget<Switch>(
        find.descendant(
          of: find.ancestor(
            of: find.text(title),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(Switch),
        ),
      )
      .value;

  testWidgets('shows the nickname, the safety switch, the rules, the sound '
      'switch and logout', (tester) async {
    await open(tester);
    expect(find.text('04 / SETTINGS'), findsOneWidget);
    expect(find.text('환경설정'), findsOneWidget);
    for (final text in [
      '프로필',
      '닉네임',
      '우현',
      '키·몸무게',
      '캐릭터',
      '게임',
      '매 경기 안전 안내',
      '끄면 처음 한 번만 보여요',
      '게임 규칙 다시 보기',
      '소리',
      '효과음',
      '로그아웃',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(Switch), findsNWidgets(2));
  });

  testWidgets('소리 has only 효과음: no 음성 안내 switch (A22)', (tester) async {
    await open(tester);
    expect(find.text('음성 안내'), findsNothing);
    expect(find.text('카운트다운 · 매칭 · 판정을 소리로'), findsNothing);
    expect(
      find.descendant(
        of: find.ancestor(of: find.text('효과음'), matching: find.byType(InkWell)),
        matching: find.byType(Switch),
      ),
      findsOneWidget,
    );
  });

  testWidgets('only what works in this step: no editing', (tester) async {
    await open(tester);
    // The nickname is shown only: changing it needs a server API.
    expect(find.byType(TextField), findsNothing);
    expect(find.text('저장'), findsNothing);
  });

  group('the safety switch', () {
    testWidgets('comes first in 게임, above the rules, with its line; on, as '
        'designed', (tester) async {
      await open(tester);
      final group = tester.getTopLeft(find.text('게임')).dy;
      final title = tester.getTopLeft(find.text('매 경기 안전 안내')).dy;
      final line = tester.getTopLeft(find.text('끄면 처음 한 번만 보여요')).dy;
      final rules = tester.getTopLeft(find.text('게임 규칙 다시 보기')).dy;
      expect(group < title && title < line && line < rules, isTrue);
      expect(switchOf(tester, '매 경기 안전 안내'), isTrue);
    });

    testWidgets('tapping it or its row turns it in the view model, and '
        'nothing else', (tester) async {
      await open(tester);
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('매 경기 안전 안내'),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(Switch),
        ),
      );
      await tester.pump();
      expect(vm.safetyNotice.everyMatch, isFalse);
      expect(switchOf(tester, '매 경기 안전 안내'), isFalse);
      expect(vm.state.soundEffectsOn, isTrue);

      await tester.tap(find.text('끄면 처음 한 번만 보여요'));
      await tester.pump();
      expect(vm.safetyNotice.everyMatch, isTrue);
      expect(switchOf(tester, '매 경기 안전 안내'), isTrue);
    });

    testWidgets('follows the view model; seeing the notice does not move it', (
      tester,
    ) async {
      await open(tester);
      vm.setSafetyNoticeEveryMatch(false);
      await tester.pump();
      expect(switchOf(tester, '매 경기 안전 안내'), isFalse);
      // Seeing the notice does not move the switch.
      vm.markSafetyNoticeSeen();
      await tester.pump();
      expect(switchOf(tester, '매 경기 안전 안내'), isFalse);
    });

    testWidgets('a screen reader hears it as one switch with its title', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('^매 경기 안전 안내'))),
        matchesSemantics(
          label: '매 경기 안전 안내\n끄면 처음 한 번만 보여요',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  testWidgets('키·몸무게 opens its page with the saved values, from the '
      "app's account and profile (2026-11-29)", (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = SettingsViewModel();
    addTearDown(settings.dispose);
    final auth = AuthViewModel(repository: signedInAuth());
    await auth.restore();
    addTearDown(auth.dispose);
    final profiles = FakeUserRepository()
      ..profile = const UserProfile(name: '우현', heightCm: 175, weightKg: 70);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsViewModel>.value(value: settings),
          ChangeNotifierProvider<AuthViewModel>.value(value: auth),
          Provider<UserRepository>.value(value: profiles),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const SettingsScreen(nickname: '우현'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('리포트의 칼로리·무게 계산에 써요'), findsOneWidget);
    await tapAndSettle(tester, find.text('키·몸무게'));
    expect(find.byType(BodySettingsScreen), findsOneWidget);
    expect(find.text('175'), findsOneWidget);
    expect(profiles.fetchCount, 1);
  });

  testWidgets('캐릭터 opens the character selection', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text('캐릭터'));
    expect(find.text('character page'), findsOneWidget);
  });

  testWidgets('the sound switch shows the view model, as designed at first', (
    tester,
  ) async {
    await open(tester);
    expect(switchOf(tester, '효과음'), isTrue);
  });

  testWidgets('tapping a switch or its row turns it, and only it', (
    tester,
  ) async {
    await open(tester);
    // The 효과음 switch: the safety switch comes first on the page.
    await tester.tap(
      find.descendant(
        of: find.ancestor(of: find.text('효과음'), matching: find.byType(InkWell)),
        matching: find.byType(Switch),
      ),
    );
    await tester.pump();
    expect(vm.state.soundEffectsOn, isFalse);
    expect(switchOf(tester, '효과음'), isFalse);
    expect(vm.safetyNotice.everyMatch, isTrue);

    await tester.tap(find.text('효과음'));
    await tester.pump();
    expect(vm.state.soundEffectsOn, isTrue);
    expect(switchOf(tester, '효과음'), isTrue);
  });

  testWidgets('a switch keeps its value when settings opens again', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('효과음'));
    await tester.pump();
    await tapAndSettle(tester, find.byTooltip('뒤로'));
    expect(find.byType(SettingsScreen), findsNothing);

    await openSettings(tester);
    expect(switchOf(tester, '효과음'), isFalse);
    expect(vm.state.soundEffectsOn, isFalse);
  });

  testWidgets('another screen sees the change while settings is open', (
    tester,
  ) async {
    await open(tester);
    final heard = <bool>[];
    vm.addListener(() => heard.add(vm.state.soundEffectsOn));
    await tester.tap(find.text('효과음'));
    await tester.pump();
    expect(heard, [false]);
  });

  testWidgets('게임 규칙 다시 보기 opens the rules', (tester) async {
    // The rules' first page plays a clip until the device asks for reduced
    // motion (A12); held still, pumpAndSettle returns.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester);
    await tapAndSettle(tester, find.text('게임 규칙 다시 보기'));
    expect(find.byType(HelpScreen), findsOneWidget);
  });

  testWidgets('logout asks first; 계속하기 keeps the user in', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text('로그아웃'));
    expect(find.byType(ExitDialog), findsOneWidget);
    expect(find.text('로그아웃할까요?'), findsOneWidget);
    // Google accounts have no password: the message fits every account (P7).
    expect(find.text('다시 들어오려면\n로그인이 필요해요.'), findsOneWidget);
    expect(find.textContaining('비밀번호'), findsNothing);
    await tapAndSettle(tester, find.text('계속하기'));
    expect(find.byType(ExitDialog), findsNothing);
    expect(loggedOut, 0);
  });

  testWidgets('confirming logs out', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text('로그아웃'));
    await tapAndSettle(
      tester,
      find.descendant(of: find.byType(ExitDialog), matching: find.text('로그아웃')),
    );
    expect(loggedOut, 1);
  });

  testWidgets('no logout without a logout action', (tester) async {
    await open(tester, canLogOut: false);
    expect(find.text('로그아웃'), findsNothing);
  });

  testWidgets('back returns to the page below', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.byTooltip('뒤로'));
    expect(find.byType(SettingsScreen), findsNothing);
    expect(find.text('below'), findsOneWidget);
  });

  testWidgets('a screen reader hears each sound row as one switch', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^효과음'))),
      matchesSemantics(
        label: '효과음',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  for (final (label, size, scale) in [
    ('a short phone', const Size(360, 640), 1.0),
    ('a large text size', const Size(360, 780), 2.0),
  ]) {
    testWidgets('fits $label without overflow, scrolling if it must', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, size: size);
      expect(tester.takeException(), isNull);
      await tester.dragUntilVisible(
        find.text('로그아웃'),
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      expect(find.text('로그아웃').hitTestable(), findsOneWidget);
    });
  }

  group('the nickname row', () {
    /// The longest nickname sign-up takes (12 letters), in wide Korean
    /// letters.
    const longest = '가나다라마바사아자차카타';

    RenderParagraph paragraphOf(WidgetTester tester, String text) =>
        tester.renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );

    /// The right edge of the rows, at the 캐릭터 row's chevron.
    double rowEnd(WidgetTester tester) =>
        tester.getRect(find.byIcon(Icons.chevron_right_rounded).first).right;

    testWidgets('a 12-letter nickname shows whole on a 360-wide phone at '
        'the normal text size', (tester) async {
      await open(tester, size: const Size(360, 780), nickname: longest);
      expect(tester.takeException(), isNull);
      expect(paragraphOf(tester, longest).didExceedMaxLines, isFalse);

      // Right of its title, flush with the row's end; the line goes under
      // both instead of beside the name.
      final name = tester.getRect(find.text(longest));
      expect(name.left, greaterThan(tester.getRect(find.text('닉네임')).right));
      expect(name.right, moreOrLessEquals(rowEnd(tester), epsilon: 1));
      expect(
        tester.getRect(find.text('온라인 대결에서 상대에게 보여요')).top,
        greaterThanOrEqualTo(name.bottom),
      );
    });

    for (final scale in const [1.3, 2.0]) {
      testWidgets('a 12-letter nickname at ${scale}x text is one line that '
          'ends in …, beside its title', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final semantics = tester.ensureSemantics();
        await open(tester, size: const Size(360, 780), nickname: longest);
        expect(tester.takeException(), isNull);

        final paragraph = paragraphOf(tester, longest);
        expect(paragraph.maxLines, 1);
        expect(paragraph.overflow, TextOverflow.ellipsis);
        expect(paragraph.didExceedMaxLines, isTrue);

        // It takes all the room its title leaves, and no more.
        final name = tester.getRect(find.text(longest));
        expect(
          name.left,
          moreOrLessEquals(
            tester.getRect(find.text('닉네임')).right + AppSpacing.s12,
            epsilon: 1,
          ),
        );
        expect(name.right, moreOrLessEquals(rowEnd(tester), epsilon: 1));
        expect(name.right, lessThanOrEqualTo(360));
        // A screen reader still reads the whole name.
        expect(
          tester.getSemantics(find.text(longest)).label,
          contains(longest),
        );
        semantics.dispose();
      });
    }

    testWidgets('a short nickname shows whole, at the right of its row', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, size: const Size(360, 780));
      expect(tester.takeException(), isNull);
      expect(paragraphOf(tester, '우현').didExceedMaxLines, isFalse);
      // Flush with the 캐릭터 row's chevron below it.
      expect(
        tester.getRect(find.text('우현')).right,
        moreOrLessEquals(rowEnd(tester), epsilon: 1),
      );
    });
  });

  group('friend code (P9)', () {
    Future<void> openSignedIn(
      WidgetTester tester, {
      String nickname = '우현',
    }) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final settings = SettingsViewModel();
      addTearDown(settings.dispose);
      final auth = AuthViewModel(repository: signedInAuth());
      await auth.restore();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SettingsViewModel>.value(value: settings),
            ChangeNotifierProvider<AuthViewModel>.value(value: auth),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: SettingsScreen(nickname: nickname),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows my friend code under the nickname', (tester) async {
      await openSignedIn(tester);
      expect(find.text('친구 코드'), findsOneWidget);
      expect(find.text('우현#0001'), findsOneWidget);
      expect(find.text('친구가 이 코드로 나를 추가해요'), findsOneWidget);
      final nickname = tester.getTopLeft(find.text('닉네임')).dy;
      expect(tester.getTopLeft(find.text('친구 코드')).dy, greaterThan(nickname));
    });

    testWidgets('tapping it copies the code', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openSignedIn(tester);
      await tester.tap(find.text('친구 코드'));
      await tester.pump();
      expect(copied, '우현#0001');
      expect(find.text('친구 코드를 복사했어요'), findsOneWidget);
    });

    testWidgets('no row without a signed-in account above', (tester) async {
      await open(tester);
      expect(find.text('친구 코드'), findsNothing);
    });
  });
}
