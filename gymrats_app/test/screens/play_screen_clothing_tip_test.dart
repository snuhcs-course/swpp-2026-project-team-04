import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/main.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/user_profile.dart';
import 'package:gymrats_app/screens/body_info_screen.dart';
import 'package:gymrats_app/screens/help_screen.dart';
import 'package:gymrats_app/screens/home_screen.dart';
import 'package:gymrats_app/screens/play_screen.dart';
import 'package:gymrats_app/services/auth/in_memory_auth_repository.dart';
import 'package:gymrats_app/services/auth/token_store.dart';
import 'package:gymrats_app/services/user/clothing_tip_store.dart';
import 'package:gymrats_app/services/user/in_memory_user_repository.dart';
import 'package:gymrats_app/services/user/rules_seen_store.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/auth_viewmodel.dart';
import 'package:gymrats_app/viewmodels/clothing_tip_viewmodel.dart';
import 'package:gymrats_app/viewmodels/home_viewmodel.dart';
import 'package:gymrats_app/widgets/auth_form.dart';
import 'package:gymrats_app/widgets/clothing_tip_dialog.dart';
import 'package:gymrats_app/widgets/exercise_sheet.dart';
import 'package:gymrats_app/widgets/help_rules.dart';
import 'package:provider/provider.dart';

import '../support/fakes.dart';

/// The clothing tip before a new account's first online battle: the play
/// screen on its own, then the whole app from sign-up.
void main() {
  setUpAll(() => WidgetController.hitTestWarningShouldBeFatal = true);

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder exercise(String name) => find.descendant(
    of: find.byType(ExerciseSheet),
    matching: find.text(name),
  );

  group('PlayScreen', () {
    /// The play page for [testAccount] (id 1), logged in, with [tip] (none
    /// when null) and a stub lobby that shows its exercise.
    Future<void> open(WidgetTester tester, ClothingTipViewModel? tip) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = FakeUserRepository()
        ..profile = const UserProfile(name: '우현');
      final home = HomeViewModel(repository: repository);
      addTearDown(home.dispose);
      await home.load();
      final auth = AuthViewModel(repository: signedInAuth());
      addTearDown(auth.dispose);
      await auth.restore();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthViewModel>.value(value: auth),
            Provider<ClothingTipViewModel?>.value(value: tip),
            ChangeNotifierProvider<HomeViewModel>.value(value: home),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: const Scaffold(body: PlayScreen()),
            routes: {
              GymRatsApp.onlineBattleRoute: (context) => Scaffold(
                body: Text(
                  'lobby ${ModalRoute.of(context)!.settings.arguments}',
                ),
              ),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a new account sees the tip on its first 온라인 대결, then the '
        'exercise sheet; the next tap goes straight to the sheet', (
      tester,
    ) async {
      final store = MemoryClothingTipStore();
      final tip = ClothingTipViewModel(store: store);
      await tip.markNewAccount(testAccount.id);
      await open(tester, tip);

      await tapAndSettle(tester, find.text('온라인 대결'));
      expect(find.byType(ClothingTipDialog), findsOneWidget);
      expect(find.byType(ExerciseSheet), findsNothing);
      // Saved as shown as soon as it opened.
      expect(store.values[testAccount.id], isFalse);

      await tapAndSettle(tester, find.text('확인'));
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
      await tapAndSettle(tester, exercise('스쿼트'));
      expect(find.text('lobby ${ExerciseType.squat}'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('온라인 대결'));
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
    });

    testWidgets('closing the tip with back still asks for the exercise', (
      tester,
    ) async {
      final tip = ClothingTipViewModel(store: MemoryClothingTipStore());
      await tip.markNewAccount(testAccount.id);
      await open(tester, tip);

      await tapAndSettle(tester, find.text('온라인 대결'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
    });

    testWidgets('an account that is not new gets no tip', (tester) async {
      await open(tester, ClothingTipViewModel(store: MemoryClothingTipStore()));
      await tapAndSettle(tester, find.text('온라인 대결'));
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
    });

    testWidgets('without the tip view model the sheet opens as before', (
      tester,
    ) async {
      await open(tester, null);
      await tapAndSettle(tester, find.text('온라인 대결'));
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
    });
  });

  group('GymRatsApp', () {
    /// The app on [auth], with [tips] and [rules] standing for the phone's
    /// storage across restarts.
    Future<void> start(
      WidgetTester tester,
      InMemoryAuthRepository auth, {
      required ClothingTipStore tips,
      RulesSeenStore? rules,
    }) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // Reduced motion: home's RepBot holds still, so pumpAndSettle returns.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        GymRatsApp(
          authRepository: auth,
          userRepository: InMemoryUserRepository(),
          rulesSeenStore: rules,
          clothingTipStore: tips,
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field(String label) {
      final named = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w is AuthInputField && w.label == label,
        ),
        matching: find.byType(TextField),
      );
      return named.evaluate().isEmpty
          ? find.widgetWithText(TextField, label)
          : named;
    }

    /// From login: signs up as [loginId] and skips the body info step.
    Future<void> signUp(WidgetTester tester, String loginId) async {
      await tapAndSettle(tester, find.text('아이디로 로그인'));
      await tapAndSettle(tester, find.text('처음이신가요? 회원가입'));
      await tester.enterText(field('닉네임'), '우현');
      await tester.enterText(field('아이디'), loginId);
      await tester.enterText(field('비밀번호'), 'password1');
      await tester.enterText(field('비밀번호 확인'), 'password1');
      await tapAndSettle(tester, find.text('가입하기'));
      expect(find.byType(BodyInfoScreen), findsOneWidget);
      await tapAndSettle(tester, find.text('건너뛰기'));
    }

    /// Reads the rules to the last page and finishes them.
    Future<void> finishRules(WidgetTester tester) async {
      expect(find.byType(HelpScreen), findsOneWidget);
      for (var page = 1; page < HelpRules.pages.length; page++) {
        await tapAndSettle(tester, find.text('다음'));
      }
      await tapAndSettle(tester, find.text('완료'));
      expect(find.byType(HomeScreen), findsOneWidget);
    }

    /// From home: 게임 시작, then 온라인 대결.
    Future<void> tapOnline(WidgetTester tester) async {
      if (find.byType(PlayScreen).evaluate().isEmpty) {
        await tapAndSettle(tester, find.text('게임 시작'));
      }
      await tapAndSettle(tester, find.text('온라인 대결'));
    }

    testWidgets('a sign-up on this phone gets the tip once, also across a '
        'restart', (tester) async {
      final tokens = MemoryTokenStore();
      final tips = MemoryClothingTipStore();
      final rules = MemoryRulesSeenStore();
      await start(
        tester,
        InMemoryAuthRepository(store: tokens),
        tips: tips,
        rules: rules,
      );
      await signUp(tester, 'woohyun');
      await finishRules(tester);

      await tapOnline(tester);
      expect(find.byType(ClothingTipDialog), findsOneWidget);
      await tapAndSettle(tester, find.text('확인'));
      expect(find.byType(ExerciseSheet), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tapOnline(tester);
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);

      // The phone keeps the session and both flags: no tip after a restart.
      await tester.pumpWidget(const SizedBox());
      await start(
        tester,
        InMemoryAuthRepository(store: tokens),
        tips: tips,
        rules: rules,
      );
      expect(find.byType(HomeScreen), findsOneWidget);
      await tapOnline(tester);
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
    });

    testWidgets('a restart before the first online battle still shows the '
        'tip', (tester) async {
      final tokens = MemoryTokenStore();
      final tips = MemoryClothingTipStore();
      final rules = MemoryRulesSeenStore();
      await start(
        tester,
        InMemoryAuthRepository(store: tokens),
        tips: tips,
        rules: rules,
      );
      await signUp(tester, 'woohyun');
      await finishRules(tester);

      await tester.pumpWidget(const SizedBox());
      await start(
        tester,
        InMemoryAuthRepository(store: tokens),
        tips: tips,
        rules: rules,
      );
      await tapOnline(tester);
      expect(find.byType(ClothingTipDialog), findsOneWidget);
    });

    testWidgets('a returning user who logs in gets no tip', (tester) async {
      final auth = InMemoryAuthRepository()
        ..addAccount(loginId: 'woohyun', nickname: '우현', password: 'password1');
      await start(tester, auth, tips: MemoryClothingTipStore());
      await tapAndSettle(tester, find.text('아이디로 로그인'));
      await tester.enterText(field('아이디'), 'woohyun');
      await tester.enterText(field('비밀번호'), 'password1');
      await tapAndSettle(tester, find.text('로그인'));
      expect(find.byType(HomeScreen), findsOneWidget);

      await tapOnline(tester);
      expect(find.byType(ClothingTipDialog), findsNothing);
      expect(find.byType(ExerciseSheet), findsOneWidget);
    });
  });
}
