import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/config/server_config.dart';
import 'package:gymrats_app/main.dart';
import 'package:gymrats_app/models/character_rig.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/screens/online_lobby_screen.dart';
import 'package:gymrats_app/screens/login_screen.dart';
import 'package:gymrats_app/screens/matching_screen.dart';
import 'package:gymrats_app/screens/versus_screen.dart';
import 'package:gymrats_app/screens/online_battle_screen.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/rep_counter_viewmodel.dart';
import 'package:gymrats_app/viewmodels/settings_viewmodel.dart';
import 'package:gymrats_app/widgets/accent_button.dart';
import 'package:gymrats_app/widgets/battle_ended_view.dart';
import 'package:gymrats_app/widgets/battle_arena.dart';
import 'package:gymrats_app/widgets/grid_background.dart';
import 'package:gymrats_app/widgets/exit_dialog.dart';
import 'package:gymrats_app/widgets/safe_warning_dialog.dart';
import 'package:gymrats_app/services/auth/in_memory_auth_repository.dart';
import 'package:gymrats_app/services/friends/friend_repository.dart';
import 'package:gymrats_app/viewmodels/friends_viewmodel.dart';
import 'package:gymrats_app/services/online/online_battle_session.dart';
import 'package:gymrats_app/services/pose/setup_checker.dart';
import 'package:gymrats_app/services/telemetry/telemetry_service.dart';
import 'package:gymrats_app/widgets/battle_stage_model.dart';
import 'package:gymrats_app/widgets/character_figure.dart';
import 'package:gymrats_app/widgets/friend_wait_view.dart';
import 'package:provider/provider.dart';

// The battle server's own default ready limit, read from the sibling server.
// ignore: avoid_relative_lib_imports
import '../../../server/lib/battle_server.dart';
import '../support/fakes.dart';
import '../support/flow_snapshot.dart';
import '../widgets/battle_test_support.dart';

class _Session extends OnlineBattleSession {
  _Session(Uri endpoint, String token, String character)
    : super(endpoint: endpoint, accessToken: token, character: character);
  bool wasDisposed = false, left = false;
  @override
  Future<void> connect() async {
    playerId = 'me';
    connected = true;
    phase = OnlinePhase.queued;
    notifyListeners();
  }

  void found({int duration = 60000}) {
    opponent = const OnlinePlayer('other', '실제상대', 'seal');
    durationMs = duration;
    phase = OnlinePhase.preparing;
    notifyListeners();
  }

  @override
  void ready(bool value) {
    if (value) {
      readyPlayers.add(playerId!);
    } else {
      readyPlayers.remove(playerId);
    }
    notifyListeners();
  }

  @override
  Future<void> leave() async {
    left = true;
    phase = OnlinePhase.cancelled;
  }

  @override
  void dispose() {
    wasDisposed = true;
    super.dispose();
  }
}

/// A session whose connection fails, as with no internet.
class _FailingSession extends _Session {
  _FailingSession(super.endpoint, super.token, super.character);

  @override
  Future<void> connect() async {
    error = '서버에 연결하지 못했어요.';
    phase = OnlinePhase.failed;
    notifyListeners();
  }
}

/// A search the battle server no longer knows (MATCH_NOT_FOUND).
class _GoneSession extends _Session {
  _GoneSession(super.endpoint, super.token, super.character) {
    phase = OnlinePhase.failed;
  }

  @override
  bool get matchNotFound => true;
}

/// Lets a page transition finish. Once the battle is open its stage keeps
/// moving (the fighters breathe), so `pumpAndSettle` would never return.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Pumps the frames of a screen change (a page transition is 300 ms) and
/// checks that none of them shows the lobby's old plain page.
Future<void> expectNoPlainPage(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('LIVE BATTLE'), findsNothing, reason: 'frame $i');
    expect(find.textContaining('HTTPS/WSS'), findsNothing, reason: 'frame $i');
  }
}

/// Turns on the system's reduced motion for one test. The match-found
/// screen's characters then stand still instead of moving, so
/// `pumpAndSettle` can settle while that screen shows.
void holdStill(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// A6: the versus screen counts 3, 2, 1 under "3초 후 자세 세팅을
/// 시작해요" and opens the pose setup by itself; there is no button.
Future<void> countDownToSetup(WidgetTester tester) async {
  expect(find.text('3초 후 자세 세팅을 시작해요'), findsOneWidget);
  expect(find.text('자세 세팅 시작'), findsNothing);
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

Future<InMemoryAuthRepository> loggedIn() async {
  final auth = InMemoryAuthRepository()
    ..addAccount(loginId: 'human', nickname: '로그인사용자', password: 'password1');
  await auth.logIn(loginId: 'human', password: 'password1');
  return auth;
}

void main() {
  group('매칭·종료 이벤트 계측 (P17)', () {
    Future<(Telemetry, List<_Session>)> search(
      WidgetTester tester, {
      _Session Function(Uri, String, String)? make,
    }) async {
      final telemetry = Telemetry();
      final auth = await loggedIn();
      final sessions = <_Session>[];
      await tester.pumpWidget(
        Provider<Telemetry>.value(
          value: telemetry,
          child: MaterialApp(
            theme: AppTheme.dark,
            home: OnlineLobbyScreen(
              auth: auth,
              createSession: (u, t, a) {
                final session = (make ?? _Session.new)(u, t, a);
                sessions.add(session);
                return session;
              },
            ),
          ),
        ),
      );
      await tester.pump();
      return (telemetry, sessions);
    }

    List<Map<String, Object?>> ends(Telemetry t) =>
        t.pending.where((e) => e['event'] == 'matching_finished').toList();

    testWidgets('the queue taking the join starts it; an opponent ends it as '
        'found, once', (tester) async {
      holdStill(tester);
      final (telemetry, sessions) = await search(tester);
      final start = telemetry.pending.single;
      expect(start['event'], 'matching_started');
      expect(start['kind'], 'main');
      expect(start['exercise'], 'push_up');
      sessions.single.found();
      await tester.pump();
      final end = ends(telemetry).single;
      expect(end['result'], 'found');
      expect(end['attempt_id'], start['attempt_id']);
      expect(end['wait_ms'], isA<int>());
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(ends(telemetry), hasLength(1));
    });

    testWidgets('closing the lobby while searching ends it as cancelled', (
      tester,
    ) async {
      final (telemetry, _) = await search(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(ends(telemetry).single['result'], 'cancelled');
    });

    testWidgets('a search that fails after joining ends as error; one that '
        'never joined records nothing', (tester) async {
      final (telemetry, sessions) = await search(tester);
      sessions.single
        ..phase = OnlinePhase.failed
        ..notifyListeners();
      await tester.pump();
      expect(ends(telemetry).single['result'], 'error');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      final (never, _) = await search(tester, make: _FailingSession.new);
      expect(never.pending, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  });

  for (final phase in [OnlinePhase.preparing, OnlinePhase.playing]) {
    testWidgets('leaving $phase closes both battle and lobby to home', (
      tester,
    ) async {
      holdStill(tester);
      final auth = await loggedIn();
      late _Session session;
      final camera = FakeCameraService();
      final repository = FakeUserRepository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OnlineLobbyScreen(
                      auth: auth,
                      userRepository: repository,
                      createSession: (u, t, a) => session = _Session(u, t, a),
                      createCounter: () => RepCounterViewModel(
                        camera: camera,
                        estimator: FakePoseEstimator(),
                        roundLength: const Duration(days: 1),
                      ),
                    ),
                  ),
                ),
                child: const Text('홈 · 온라인 대결'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('홈 · 온라인 대결'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      session.found();
      await tester.pumpAndSettle();
      // The safety warning comes first; 알겠어요 closes it before its countdown.
      expect(find.text('5초 뒤 자동으로 닫혀요'), findsOneWidget);
      await tester.tap(find.text('알겠어요'));
      await tester.pumpAndSettle();
      await countDownToSetup(tester);
      await settle(tester);
      session.phase = phase;
      session.notifyListeners();
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(ExitDialog), findsOneWidget);
      // Cancelling the dialog must preserve the ongoing match.
      await tester.tap(find.text('계속하기'));
      await settle(tester);
      expect(find.byType(OnlineBattleScreen), findsOneWidget);
      // The stage and the result name the user as their account does.
      expect(
        tester
            .widget<OnlineBattleScreen>(find.byType(OnlineBattleScreen))
            .playerName,
        '로그인사용자',
      );
      // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
      // The battle gets the repository its feedback is uploaded to.
      expect(
        tester
            .widget<OnlineBattleScreen>(find.byType(OnlineBattleScreen))
            .userRepository,
        same(repository),
      );
      expect(session.left, isFalse);
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, '게임 나가기'));
      await settle(tester);
      expect(find.text('홈 · 온라인 대결'), findsOneWidget);
      expect(find.byType(OnlineBattleScreen), findsNothing);
      expect(find.byType(OnlineLobbyScreen), findsNothing);
      expect(find.text('LIVE BATTLE'), findsNothing);
      expect(session.left, isTrue);
      expect(session.wasDisposed, isTrue);
      expect(camera.stopCount, greaterThan(0));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a finished battle hands over to the result: the lobby closes '
      'under it and the result stays; back from it goes home', (tester) async {
    final auth = await loggedIn();
    late _Session session;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => OnlineLobbyScreen(
                    auth: auth,
                    createSession: (u, t, a) => session = _Session(u, t, a),
                    createCounter: () => RepCounterViewModel(
                      camera: FakeCameraService(),
                      estimator: FakePoseEstimator(),
                      roundLength: const Duration(days: 1),
                    ),
                  ),
                ),
              ),
              child: const Text('홈 · 온라인 대결'),
            ),
          ),
        ),
        onGenerateRoute: (settings) => settings.name == GymRatsApp.resultRoute
            ? MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => const Scaffold(body: Text('결과 화면')),
              )
            : null,
      ),
    );
    await tester.tap(find.text('홈 · 온라인 대결'));
    await settle(tester);
    session.found(duration: 30000);
    await settle(tester);
    await tester.tap(find.text('알겠어요'));
    await settle(tester);
    await countDownToSetup(tester);
    await settle(tester);
    session
      ..startAtMs = session.serverNow - 1000
      ..endAtMs = session.serverNow + 29000
      ..phase = OnlinePhase.playing
      ..notifyListeners();
    await settle(tester);
    session
      ..phase = OnlinePhase.finished
      ..result = {
        'reason': 'time_up',
        'players': [
          {'player_id': 'me', 'outcome': 'win'},
          {'player_id': 'other', 'outcome': 'loss'},
        ],
      }
      ..notifyListeners();
    await tester.pump();
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('결과 보기'));
    await settle(tester);
    expect(find.text('결과 화면'), findsOneWidget);
    expect(find.byType(OnlineBattleScreen), findsNothing);
    expect(find.byType(OnlineLobbyScreen), findsNothing);
    expect(session.wasDisposed, isTrue);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('홈 · 온라인 대결'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    "a search the server lost ends as the battle's cancel does (2026-11-29): "
    "연결 오류, one sentence without the server's words, no developer page; "
    '다시 매칭 tries again with my character',
    (tester) async {
      final auth = await loggedIn();
      var fail = true;
      final created = <_Session>[];
      await tester.pumpWidget(
        MaterialApp(
          home: OnlineLobbyScreen(
            auth: auth,
            myCharacter: 'penguin',
            createSession: (u, t, c) {
              final session = fail
                  ? _FailingSession(u, t, c)
                  : _Session(u, t, c);
              created.add(session);
              return session;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BattleEndedView), findsOneWidget);
      expect(find.text('연결 오류'), findsOneWidget);
      expect(find.text(OnlineLobbyScreen.connectionLost), findsOneWidget);
      // Not the session's own words, nor the old plain page.
      expect(find.text('서버에 연결하지 못했어요.'), findsNothing);
      expect(find.text('LIVE BATTLE'), findsNothing);
      expect(find.textContaining('HTTPS/WSS'), findsNothing);
      expect(find.textContaining('관절 좌표'), findsNothing);
      expect(find.text('홈으로 돌아가기'), findsOneWidget);
      fail = false;
      await tester.tap(find.widgetWithText(AccentButton, '다시 매칭'));
      await tester.pump();
      expect(created, hasLength(2));
      expect(created.last.character, 'penguin');
      expect(find.text('실시간 상대를 찾는 중'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets('홈으로 돌아가기 after a lost search goes home with no new '
      'search (2026-11-29)', (tester) async {
    final auth = await loggedIn();
    final created = <_Session>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => OnlineLobbyScreen(
                    auth: auth,
                    createSession: (u, t, c) {
                      final session = _FailingSession(u, t, c);
                      created.add(session);
                      return session;
                    },
                  ),
                ),
              ),
              child: const Text('홈 · 온라인 대결'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('홈 · 온라인 대결'));
    await tester.pumpAndSettle();
    expect(find.text('연결 오류'), findsOneWidget);
    await tester.tap(find.text('홈으로 돌아가기'));
    // Not even for a frame while the lobby closes (2026-11-30).
    await expectNoPlainPage(tester);
    await tester.pumpAndSettle();
    expect(find.text('홈 · 온라인 대결'), findsOneWidget);
    expect(find.byType(OnlineLobbyScreen), findsNothing);
    expect(created, hasLength(1));
    expect(created.single.wasDisposed, isTrue);
  });

  testWidgets('다시 매칭 while the server is still lost goes from the search '
      'back to the ended view, never the old plain page (2026-11-30)', (
    tester,
  ) async {
    final auth = await loggedIn();
    final created = <_Session>[];
    await tester.pumpWidget(
      MaterialApp(
        home: OnlineLobbyScreen(
          auth: auth,
          createSession: (u, t, c) {
            final session = _FailingSession(u, t, c);
            created.add(session);
            return session;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AccentButton, '다시 매칭'));
    await expectNoPlainPage(tester);
    expect(created, hasLength(2));
    expect(find.text('연결 오류'), findsOneWidget);
  });

  group('the ended search says why in the user\'s words (2026-11-29)', () {
    _Session failed(String? error, {bool authRejected = false}) =>
        _Session(Uri.parse('wss://x'), 't', CharacterRig.defaultId)
          ..phase = OnlinePhase.failed
          ..error = error
          ..authenticationRejected = authRejected;

    test('a lost connection, whatever the session wrote', () {
      for (final error in [
        '서버에 연결하지 못했어요. 로그인·인터넷 연결·서버 실행 상태를 확인해주세요.',
        '온라인 요청 오류: INTERNAL',
        '연결을 복구하지 못했어요. 임의의 승패는 기록하지 않습니다.',
        null,
      ]) {
        expect(
          OnlineLobbyScreen.searchEndedMessage(failed(error), null),
          OnlineLobbyScreen.connectionLost,
        );
      }
      expect(OnlineLobbyScreen.searchEndedTitle(failed(null), null), '연결 오류');
    });

    test('a refused login and the same account elsewhere say so', () {
      expect(
        OnlineLobbyScreen.searchEndedMessage(
          failed(null, authRejected: true),
          null,
        ),
        '로그인이 만료됐어요. 다시 로그인해주세요.',
      );
      expect(
        OnlineLobbyScreen.searchEndedMessage(
          failed(OnlineBattleSession.sameAccountError),
          null,
        ),
        OnlineBattleSession.sameAccountError,
      );
    });

    test('a server restart and a match the server lost say so, as the '
        "battle's cancel does", () {
      final restarted = _Session(Uri.parse('wss://x'), 't', 'penguin')
        ..phase = OnlinePhase.voided
        ..result = {'reason': 'server_restarted', 'ended_at_ms': null};
      expect(
        OnlineLobbyScreen.searchEndedMessage(restarted, null),
        '서버가 다시 시작되어 매칭이 종료됐어요. 다시 상대를 찾아주세요.',
      );
      expect(
        OnlineLobbyScreen.searchEndedMessage(
          _GoneSession(Uri.parse('wss://x'), 't', 'penguin'),
          null,
        ),
        '서버에서 이 경기를 찾을 수 없어요.',
      );
    });

    test("the lobby's own words come first; a search closed otherwise is "
        '매칭 종료', () {
      expect(
        OnlineLobbyScreen.searchEndedMessage(failed(null), '먼저 로그인해주세요.'),
        '먼저 로그인해주세요.',
      );
      final cancelled = _Session(Uri.parse('wss://x'), 't', 'penguin')
        ..phase = OnlinePhase.cancelled;
      expect(
        OnlineLobbyScreen.searchEndedMessage(cancelled, null),
        OnlineLobbyScreen.searchClosed,
      );
      expect(OnlineLobbyScreen.searchEndedTitle(cancelled, null), '매칭 종료');
      expect(OnlineLobbyScreen.searchEndedTitle(null, null), '매칭 종료');
      expect(
        OnlineLobbyScreen.searchEndedTitle(null, '먼저 로그인해주세요.'),
        '로그인이 필요해요',
      );
    });
  });

  testWidgets(
    'searches from the first frame: no plain page shows before the radar',
    (tester) async {
      final auth = await loggedIn();
      _Session? created;
      await tester.pumpWidget(
        MaterialApp(
          home: OnlineLobbyScreen(
            auth: auth,
            createSession: (u, t, c) => created = _Session(u, t, c),
          ),
        ),
      );
      expect(created, isNotNull);
      expect(find.text('실시간 상대를 찾는 중'), findsOneWidget);
      expect(find.text('LIVE BATTLE'), findsNothing);
      // It connects at once, and later news of the session still reaches
      // the lobby.
      expect(created!.connected, isTrue);
      created!.found();
      await tester.pump();
      expect(find.text('실제상대'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'live flow uses AI radar then real-player VS before camera setup',
    (tester) async {
      holdStill(tester);
      await prepareFlowSnapshotFonts(tester);
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = await loggedIn();
      late _Session session;
      final camera = FakeCameraService();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (u, t, a) => session = _Session(u, t, a),
            createCounter: () => RepCounterViewModel(
              camera: camera,
              estimator: FakePoseEstimator(),
              roundLength: const Duration(days: 1),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('온라인 상대 찾기'));
      await tester.tap(find.text('온라인 상대 찾기'));
      await tester.pump();
      expect(find.byType(BattleSearchView), findsOneWidget);
      expect(find.byType(BattleSearchRadar), findsOneWidget);
      // The bot search's red blips here too (W2b 1-A): with reduced motion
      // all three stay lit.
      final radar = tester
          .widget<CustomPaint>(
            find
                .descendant(
                  of: find.byType(BattleSearchRadar),
                  matching: find.byType(CustomPaint),
                )
                .first,
          )
          .painter!;
      final blips = paintedOps(
        radar,
        const Size(288, 288),
      ).where((op) => op.contains(', 3.600, fill #FFFF3B30)')).toList();
      expect(blips, [
        'drawCircle((55.500, 199.300), 3.600, fill #FFFF3B30)',
        'drawCircle((220.800, 67.200), 3.600, fill #FFFF3B30)',
        'drawCircle((241.600, 217.600), 3.600, fill #FFFF3B30)',
      ]);
      expect(find.byType(GridBackground), findsOneWidget);
      expect(find.text('실시간 상대를 찾는 중'), findsOneWidget);
      expect(find.text('기다리는 동안 자리를 준비해 두세요'), findsOneWidget);
      expect(
        find.text('휴대폰을 머리 앞 약 1m 바닥에 세워\n화면이 나를 보게 두세요.'),
        findsOneWidget,
      );
      expect(camera.startCount, 0);
      await captureFlowSnapshot('online-search');
      session.found(duration: 30000);
      await tester.pump();
      expect(find.byType(VersusScreen), findsOneWidget);
      // The characters as the battle will draw them: mine as sent (the
      // default here), the opponent's as the server passed it on.
      expect(
        tester.widget<VersusScreen>(find.byType(VersusScreen)).characters,
        const BattleCharacters(me: 'mouse', opponent: 'seal'),
      );
      expect(find.text('MATCH FOUND'), findsOneWidget);
      expect(find.text('VS'), findsOneWidget);
      expect(find.text('실제상대'), findsOneWidget);
      expect(find.text('로그인사용자'), findsOneWidget);
      expect(find.text('AI'), findsNothing);
      expect(find.text('푸시업 · 30초'), findsOneWidget);
      expect(find.text('경기 규칙'), findsOneWidget);
      expect(find.byType(OnlineBattleScreen), findsNothing);
      expect(camera.startCount, 0);
      await captureFlowSnapshot('online-versus');
      // The safety warning opens over it and closes by itself after 5 s,
      // well inside the server's 60 s to get ready.
      await tester.pump();
      expect(find.byType(SafeWarningDialog), findsOneWidget);
      expect(find.text('5초 뒤 자동으로 닫혀요'), findsOneWidget);
      final autoClose = tester
          .widget<VersusScreen>(find.byType(VersusScreen))
          .warningAutoClose!;
      final readyLimit = Duration(
        milliseconds: BattleServer(authenticate: (_) => null).readyTimeoutMs,
      );
      // The warning closes by itself well before the server would cancel
      // the match for not being ready.
      expect(autoClose, const Duration(seconds: 5));
      expect(autoClose, lessThan(readyLimit));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(SafeWarningDialog), findsNothing);
      await countDownToSetup(tester);
      await settle(tester);
      expect(find.byType(OnlineBattleScreen), findsOneWidget);
      // The setup is on the battle's stage: both still setting up.
      expect(find.byType(BattleArena), findsOneWidget);
      expect(find.text('실제상대'), findsOneWidget);
      expect(find.text('나 · 세팅 중'), findsOneWidget);
      expect(find.text('상대 · 세팅 중'), findsOneWidget);
      // No 준비 / 준비 취소 button (team decision 2026-11-15): ready goes
      // by itself once the pose holds.
      expect(find.text('준비'), findsNothing);
      expect(camera.startCount, 1);
      // A readiness snapshot alone cannot stand in for the camera hold.
      session.ready(true);
      await tester.pump();
      expect(session.readyPlayers, isNot(contains(session.playerId)));
      expect(find.text('카메라'), findsOneWidget);
      expect(find.text('앞으로'), findsOneWidget);
      final semantics = tester.ensureSemantics();
      expect(find.bySemanticsLabel('카메라 앞에 서 주세요.'), findsOneWidget);
      semantics.dispose();
      expect(find.text('준비 취소'), findsNothing);
      expect(session.phase, OnlinePhase.preparing);
      expect(session.startAtMs, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets("with 환경설정's '매 경기 안전 안내' off and the notice seen "
      'once, the match goes straight to the setup countdown', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = await loggedIn();
    final settings = SettingsViewModel()
      ..setSafetyNoticeEveryMatch(false)
      ..markSafetyNoticeSeen();
    addTearDown(settings.dispose);
    late _Session session;
    await tester.pumpWidget(
      // Above the app, as main.dart has it.
      ChangeNotifierProvider<SettingsViewModel>.value(
        value: settings,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (u, t, a) => session = _Session(u, t, a),
            createCounter: () => RepCounterViewModel(
              camera: FakeCameraService(),
              estimator: FakePoseEstimator(),
              roundLength: const Duration(days: 1),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('온라인 상대 찾기'));
    await tester.tap(find.text('온라인 상대 찾기'));
    await tester.pump();
    session.found(duration: 30000);
    await tester.pump();
    await tester.pump();
    expect(find.text('MATCH FOUND'), findsOneWidget);
    expect(find.byType(SafeWarningDialog), findsNothing);
    // No 5 s wait for the warning to close itself.
    await countDownToSetup(tester);
    await settle(tester);
    expect(find.byType(OnlineBattleScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the sound hooks given to the lobby reach the battle it '
      'opens', (tester) async {
    holdStill(tester);
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final auth = await loggedIn();
    void onCue(BattleStageCue cue) {}
    void onSetup(SetupStatus status, Duration? startIn) {}
    late _Session session;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OnlineLobbyScreen(
          autoJoin: false,
          auth: auth,
          createSession: (u, t, a) => session = _Session(u, t, a),
          createCounter: () => RepCounterViewModel(
            camera: FakeCameraService(),
            estimator: FakePoseEstimator(),
            roundLength: const Duration(days: 1),
          ),
          onCue: onCue,
          onSetup: onSetup,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('온라인 상대 찾기'));
    await tester.tap(find.text('온라인 상대 찾기'));
    await tester.pump();
    session.found(duration: 30000);
    await tester.pump();
    // The safety warning opens, then closes by itself after 5 s.
    await tester.pump();
    expect(find.byType(SafeWarningDialog), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await countDownToSetup(tester);
    await settle(tester);
    final battle = tester.widget<OnlineBattleScreen>(
      find.byType(OnlineBattleScreen),
    );
    expect(battle.onCue, onCue);
    expect(battle.onSetup, onSetup);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('searching for a squat says where the phone goes for a squat', (
    tester,
  ) async {
    final auth = await loggedIn();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OnlineLobbyScreen(
          autoJoin: false,
          auth: auth,
          exercise: ExerciseType.squat,
          createSession: _Session.new,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('온라인 상대 찾기'));
    await tester.pump();
    expect(find.text('스쿼트 · 30초 · 1v1'), findsOneWidget);
    expect(find.textContaining('내 앞 2~3m에'), findsOneWidget);
    expect(find.textContaining('머리 앞'), findsNothing);
  });

  testWidgets(
    'back confirmation can cancel a match found while the dialog is open',
    (tester) async {
      final auth = await loggedIn();
      late _Session session;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (u, t, a) => session = _Session(u, t, a),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('온라인 상대 찾기'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(ExitDialog), findsOneWidget);
      session.found();
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(ExitDialog),
          matching: find.text('매칭 취소'),
        ),
      );
      await tester.pumpAndSettle();
      expect(session.left, isTrue);
      expect(session.wasDisposed, isTrue);
      expect(find.byType(VersusScreen), findsNothing);
      expect(find.byType(SafeWarningDialog), findsNothing);
      expect(find.text('온라인 상대 찾기'), findsOneWidget);
    },
  );

  testWidgets('a match cancelled while the safety warning is open closes it '
      'with the versus screen', (tester) async {
    holdStill(tester);
    final auth = await loggedIn();
    late _Session session;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OnlineLobbyScreen(
          autoJoin: false,
          auth: auth,
          createSession: (u, t, a) => session = _Session(u, t, a),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('온라인 상대 찾기'));
    await tester.pump();
    session.found();
    await tester.pumpAndSettle();
    expect(find.byType(SafeWarningDialog), findsOneWidget);

    // The opponent left before anyone was ready.
    session.phase = OnlinePhase.cancelled;
    session.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.byType(VersusScreen), findsNothing);
    expect(find.byType(SafeWarningDialog), findsNothing);
    expect(find.text('매칭이 종료됐어요. 다시 상대를 찾아주세요.'), findsOneWidget);
    // Its countdown went with it.
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });

  group('온라인 자동 자세 세팅 (A6)', () {
    Future<(_Session, List<OnlineBattleScreen>)> matched(
      WidgetTester tester,
    ) async {
      holdStill(tester);
      final auth = await loggedIn();
      late _Session session;
      final battles = <OnlineBattleScreen>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (u, t, a) => session = _Session(u, t, a),
            createCounter: () => RepCounterViewModel(
              camera: FakeCameraService(),
              estimator: FakePoseEstimator(),
              roundLength: const Duration(days: 1),
            ),
          ),
          navigatorObservers: [_OpenedBattles((screen) => battles.add(screen))],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('온라인 상대 찾기'));
      await tester.pump();
      session.found();
      await tester.pumpAndSettle();
      await tester.tap(find.text('알겠어요'));
      await tester.pumpAndSettle();
      return (session, battles);
    }

    testWidgets('the setup opens by itself after 3, 2, 1, once, even as the '
        'session keeps changing', (tester) async {
      final (session, battles) = await matched(tester);
      expect(find.text('3'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      // The session telling its listeners again does not open anything.
      session.notifyListeners();
      await tester.pump(const Duration(seconds: 1));
      expect(battles, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(find.byType(OnlineBattleScreen), findsOneWidget);
      session.notifyListeners();
      await tester.pump(const Duration(seconds: 5));
      expect(battles, hasLength(1));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('the opponent leaving in the countdown ends the match as '
        'before, and no setup opens', (tester) async {
      final (session, battles) = await matched(tester);
      await tester.pump(const Duration(seconds: 1));
      session.phase = OnlinePhase.cancelled;
      session.notifyListeners();
      await tester.pumpAndSettle();
      expect(find.byType(VersusScreen), findsNothing);
      expect(find.text('매칭이 종료됐어요. 다시 상대를 찾아주세요.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(battles, isEmpty);
      expect(find.byType(OnlineBattleScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets(
    'a match found while the cancel dialog is open shows the safety warning '
    'only after 계속하기',
    (tester) async {
      holdStill(tester);
      final auth = await loggedIn();
      late _Session session;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (u, t, a) => session = _Session(u, t, a),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('온라인 상대 찾기'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      session.found();
      await tester.pumpAndSettle();
      // Not over the cancel dialog.
      expect(find.byType(ExitDialog), findsOneWidget);
      expect(find.byType(SafeWarningDialog), findsNothing);

      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expect(find.byType(VersusScreen), findsOneWidget);
      expect(find.byType(SafeWarningDialog), findsOneWidget);
      expect(find.text('5초 뒤 자동으로 닫혀요'), findsOneWidget);
      await tester.tap(find.text('알겠어요'));
      await tester.pumpAndSettle();
      expect(find.byType(SafeWarningDialog), findsNothing);
      expect(session.left, isFalse);
    },
  );

  testWidgets(
    'lobby uses signed-in JWT and fixed WSS; no second login, token or URL fields',
    (tester) async {
      final auth = await loggedIn();
      _Session? created;
      await tester.pumpWidget(
        MaterialApp(
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (url, token, character) =>
                created = _Session(url, token, character),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('로그인사용자 계정으로 참가합니다.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('새 테스트 계정'), findsNothing);
      await tester.tap(find.text('온라인 상대 찾기'));
      await tester.pump();
      expect(created!.endpoint.toString(), gymratsBattleUrl);
      expect(created!.accessToken, auth.session!.token);
      expect(created!.character, 'mouse', reason: 'the default');
      await tester.tap(find.text('매칭 취소'));
      await tester.pump();
      expect(created!.left, isTrue);
      expect(created!.wasDisposed, isTrue);
      expect(auth.session, isNotNull);
    },
  );

  testWidgets('signed-out user cannot create a battle session', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: OnlineLobbyScreen(
          auth: InMemoryAuthRepository(),
          createSession: (u, t, a) {
            calls++;
            return _Session(u, t, a);
          },
        ),
      ),
    );
    // The ended search's look (2026-11-29): why, and only the way home.
    expect(find.byType(BattleEndedView), findsOneWidget);
    expect(find.text('로그인이 필요해요'), findsOneWidget);
    expect(find.text('먼저 로그인해주세요.'), findsOneWidget);
    expect(find.text('다시 매칭'), findsNothing);
    expect(find.widgetWithText(AccentButton, '홈으로 돌아가기'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets(
    'session expiry closes queue and prevents joining with stale token',
    (tester) async {
      final auth = await loggedIn();
      late _Session created;
      await tester.pumpWidget(
        MaterialApp(
          home: OnlineLobbyScreen(
            autoJoin: false,
            auth: auth,
            createSession: (u, t, c) => created = _Session(u, t, c),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('온라인 상대 찾기'));
      await tester.pump();
      await auth.expireSession();
      await tester.pump();
      expect(created.wasDisposed, isTrue);
      expect(find.text('로그인이 만료됐어요. 다시 로그인해주세요.'), findsOneWidget);
      // No new search with the stale token (2026-11-29: the ended search).
      expect(find.text('다시 매칭'), findsNothing);
      expect(find.text('온라인 상대 찾기'), findsNothing);
    },
  );

  testWidgets(
    'home routes to lobby with the SAME repository; expiry returns to login',
    (tester) async {
      final auth = await loggedIn();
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
        testApp(
          auth: auth,
          createOnlineSession: (u, t, a) => _Session(u, t, a),
        ),
      );
      await tester.pumpAndSettle();
      // The lobby's 게임 시작, then the online card.
      await tester.tap(find.text('게임 시작'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('온라인 대결'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('푸시업').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.widget<OnlineLobbyScreen>(find.byType(OnlineLobbyScreen)).auth,
        same(auth),
      );
      expect(find.byType(TextField), findsNothing);
      await auth.expireSession();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(OnlineLobbyScreen), findsNothing);
    },
  );

  testWidgets('entering online auto-matches with my character; no picker', (
    tester,
  ) async {
    final auth = await loggedIn();
    _Session? created;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OnlineLobbyScreen(
          auth: auth,
          myCharacter: 'seal',
          createSession: (u, t, c) => created = _Session(u, t, c),
        ),
      ),
    );
    await tester.pump();
    expect(created, isNotNull);
    expect(created!.character, 'seal');
    expect(created!.accessToken, auth.session!.token);
    expect(find.text('실시간 상대를 찾는 중'), findsOneWidget);
    // The radar stands my character in its middle (A18).
    expect(
      tester
          .widget<BattleSearchRadar>(find.byType(BattleSearchRadar))
          .characterId,
      'seal',
    );
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.text('이번 경기의 아바타'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  group('다시 매칭 after a cancel (P12)', () {
    /// Home with a button that opens the lobby; every session it makes.
    Future<List<_Session>> openLobby(WidgetTester tester) async {
      final auth = await loggedIn();
      final sessions = <_Session>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OnlineLobbyScreen(
                      auth: auth,
                      createSession: (u, t, a) {
                        final session = _Session(u, t, a);
                        sessions.add(session);
                        return session;
                      },
                      createCounter: () => RepCounterViewModel(
                        camera: FakeCameraService(),
                        estimator: FakePoseEstimator(),
                        roundLength: const Duration(days: 1),
                      ),
                    ),
                  ),
                ),
                child: const Text('홈 · 온라인 대결'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('홈 · 온라인 대결'));
      await settle(tester);
      return sessions;
    }

    /// Opens the setup for the found match, then the server cancels it
    /// because the setup time ran out.
    Future<void> cancelInSetup(WidgetTester tester, _Session session) async {
      session.found();
      await settle(tester);
      await tester.tap(find.text('알겠어요'));
      await settle(tester);
      await countDownToSetup(tester);
      await settle(tester);
      expect(
        tester
            .widget<OnlineBattleScreen>(find.byType(OnlineBattleScreen))
            .offerRematch,
        isTrue,
      );
      session
        ..phase = OnlinePhase.cancelled
        ..result = {'reason': 'setup_timeout', 'ended_at_ms': 0}
        ..notifyListeners();
      await settle(tester);
      expect(find.text('경기 취소'), findsOneWidget);
    }

    testWidgets('다시 매칭 starts one new search in the lobby, however often '
        'it is tapped', (tester) async {
      final sessions = await openLobby(tester);
      await cancelInSetup(tester, sessions.single);
      // Two taps in one frame, before the screen starts to close.
      final rematch = tester
          .widget<AccentButton>(find.widgetWithText(AccentButton, '다시 매칭'))
          .onPressed;
      rematch();
      rematch();
      await settle(tester);
      expect(find.byType(OnlineBattleScreen), findsNothing);
      expect(find.byType(OnlineLobbyScreen), findsOneWidget);
      expect(find.text('실시간 상대를 찾는 중'), findsOneWidget);
      expect(sessions, hasLength(2));
      expect(sessions.first.wasDisposed, isTrue);
      expect(sessions.last.wasDisposed, isFalse);
      expect(sessions.last.phase, OnlinePhase.queued);
      // The new search goes on to a battle as the first did.
      sessions.last.found();
      await settle(tester);
      expect(find.text('5초 뒤 자동으로 닫혀요'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    for (final button in ['홈으로 돌아가기', '다시 매칭']) {
      testWidgets('$button after a cancel never shows the old plain page '
          'while the screens change (2026-11-30)', (tester) async {
        final sessions = await openLobby(tester);
        await cancelInSetup(tester, sessions.single);
        await tester.tap(find.text(button));
        await expectNoPlainPage(tester);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });
    }

    testWidgets('홈으로 돌아가기 after a cancel closes the battle and the lobby '
        'to home, with no new search', (tester) async {
      final sessions = await openLobby(tester);
      await cancelInSetup(tester, sessions.single);
      await tester.tap(find.text('홈으로 돌아가기'));
      await settle(tester);
      expect(find.text('홈 · 온라인 대결'), findsOneWidget);
      expect(find.byType(OnlineLobbyScreen), findsNothing);
      expect(sessions, hasLength(1));
      expect(sessions.single.wasDisposed, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('friend battle waiting room (P9)', () {
    const me = FriendPerson(id: 1, nickname: '로그인사용자', code: '로그인사용자#0001');
    const friend = FriendPerson(id: 2, nickname: '헬창', code: '헬창#0002');

    /// The lobby for [battle] over a home page, on [repo]; every session.
    Future<List<_Session>> openLobby(
      WidgetTester tester,
      InMemoryFriendRepository repo,
      FriendBattle battle, {
      Telemetry? telemetry,
      DateTime Function()? now,
      String myCharacter = CharacterRig.defaultId,
    }) async {
      final auth = await loggedIn();
      final sessions = <_Session>[];
      await tester.pumpWidget(
        Provider<Telemetry>.value(
          value: telemetry ?? Telemetry(),
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OnlineLobbyScreen(
                        auth: auth,
                        exercise: battle.exercise,
                        friendBattle: battle,
                        friends: repo,
                        now: now,
                        myCharacter: myCharacter,
                        createSession: (u, t, a) {
                          final session = _Session(u, t, a);
                          sessions.add(session);
                          return session;
                        },
                        createCounter: () => RepCounterViewModel(
                          camera: FakeCameraService(),
                          estimator: FakePoseEstimator(),
                          roundLength: const Duration(days: 1),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('home'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return sessions;
    }

    InMemoryFriendRepository repository() =>
        InMemoryFriendRepository(me: me, people: const [friend])
          ..friends.add(friend);

    testWidgets('inviting: the invite goes out and only the friend is '
        'searched for', (tester) async {
      final repo = repository();
      final sessions = await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.squat),
      );
      expect(sessions.single.friendId, '2');
      // A11: the friend battle's own waiting room, a two-line title.
      expect(find.text('헬창님의\n수락을 기다리는 중'), findsOneWidget);
      final invite = repo.invites.single;
      expect(invite.to, friend);
      expect(invite.exercise, ExerciseType.squat);
      expect(invite.status, InviteStatus.pending);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('a declined invite ends the search and offers a new one', (
      tester,
    ) async {
      final repo = repository();
      final sessions = await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
      );
      repo.answer(repo.invites.single.id, InviteStatus.declined);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(sessions.single.left, isTrue);
      expect(sessions.single.wasDisposed, isTrue);
      // A11: the waiting room's DECLINED title.
      expect(find.text('헬창님이\n대결 신청을 거절했어요'), findsOneWidget);
      expect(find.text('헬창님에게 다시 신청'), findsOneWidget);
      expect(find.text('온라인 상대 찾기'), findsNothing);

      await tester.tap(find.text('헬창님에게 다시 신청'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(sessions, hasLength(2));
      expect(sessions.last.friendId, '2');
      expect(repo.invites, hasLength(2));
      expect(repo.invites.last.status, InviteStatus.pending);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    List<Map<String, Object?>> matchingEnds(Telemetry t) =>
        t.pending.where((e) => e['event'] == 'matching_finished').toList();

    testWidgets('매칭·종료 이벤트 계측 (P17): a friend search is kind friend; '
        'a declined invite ends it as cancelled; inviting again is a new '
        'search', (tester) async {
      final telemetry = Telemetry();
      final repo = repository();
      await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.squat),
        telemetry: telemetry,
      );
      final start = telemetry.pending.single;
      expect(start['event'], 'matching_started');
      expect(start['kind'], 'friend');
      expect(start['exercise'], 'squat');
      repo.answer(repo.invites.single.id, InviteStatus.declined);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(matchingEnds(telemetry).single['result'], 'cancelled');
      // Inviting again is a new search with its own attempt.
      await tester.tap(find.text('헬창님에게 다시 신청'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final starts = telemetry.pending
          .where((e) => e['event'] == 'matching_started')
          .toList();
      expect(starts, hasLength(2));
      expect(starts[1]['attempt_id'], isNot(starts[0]['attempt_id']));
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(matchingEnds(telemetry), hasLength(2));
      expect(
        matchingEnds(telemetry).last['attempt_id'],
        starts[1]['attempt_id'],
      );
    });

    testWidgets('매칭·종료 이벤트 계측 (P17): an invite not accepted in time '
        'ends the search as timeout', (tester) async {
      final telemetry = Telemetry();
      final repo = repository();
      await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
        telemetry: telemetry,
      );
      repo.answer(repo.invites.single.id, InviteStatus.expired);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(matchingEnds(telemetry).single['result'], 'timeout');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('leaving the search takes the invite back', (tester) async {
      final repo = repository();
      final sessions = await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
      );
      // A11: the waiting room's 신청 취소 does what 매칭 취소 did.
      await tester.tap(find.text('신청 취소'));
      await settle(tester);
      expect(sessions.single.left, isTrue);
      expect(find.text('home'), findsOneWidget);
      expect(repo.invites.single.status, InviteStatus.cancelled);
    });

    testWidgets('invited: no new invite; the inviter leaving ends the wait', (
      tester,
    ) async {
      final repo = repository();
      final sent = repo.receiveInvite(friend, ExerciseType.pushUp);
      final accepted = await repo.acceptInvite(sent.id);
      final sessions = await openLobby(
        tester,
        repo,
        FriendBattle(
          friend: friend,
          exercise: ExerciseType.pushUp,
          accepted: accepted,
        ),
      );
      expect(sessions.single.friendId, '2');
      expect(find.text('헬창님을\n기다리는 중'), findsOneWidget);
      expect(repo.invites, hasLength(1));
      await repo.cancelInvite(sent.id);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(sessions.single.left, isTrue);
      expect(find.text('헬창님이 대결을 취소했어요.'), findsOneWidget);
      // My accepted invite cannot be sent again from here.
      expect(find.text('헬창님에게 다시 신청'), findsNothing);
      expect(find.text('온라인 상대 찾기'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('paired with the friend: the invite is no longer read', (
      tester,
    ) async {
      holdStill(tester);
      final repo = repository();
      final sessions = await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
      );
      repo.answer(repo.invites.single.id, InviteStatus.accepted);
      sessions.single.found();
      await tester.pump();
      expect(find.byType(VersusScreen), findsOneWidget);
      // A late change of the invite no longer ends anything.
      repo.answer(repo.invites.single.id, InviteStatus.cancelled);
      await tester.pump(const Duration(seconds: 4));
      expect(sessions.single.left, isFalse);
      expect(find.byType(VersusScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('a search that fails takes the invite back', (tester) async {
      final auth = await loggedIn();
      final repo = repository();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: OnlineLobbyScreen(
            auth: auth,
            friendBattle: const FriendBattle(
              friend: friend,
              exercise: ExerciseType.pushUp,
            ),
            friends: repo,
            createSession: (u, t, a) => _FailingSession(u, t, a),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('서버에 연결하지 못했어요.'), findsOneWidget);
      expect(repo.invites.single.status, InviteStatus.cancelled);
      // Nothing is read any more.
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('서버에 연결하지 못했어요.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('both invited each other and met: my open invite is taken '
        'back', (tester) async {
      holdStill(tester);
      final repo = repository();
      // The friend's own invite to me, which I never answered.
      final theirs = repo.receiveInvite(friend, ExerciseType.pushUp);
      final sessions = await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
      );
      final mine = repo.invites.last;
      expect(mine.status, InviteStatus.pending);
      sessions.single.found();
      await tester.pump();
      await tester.pump();
      expect(find.byType(VersusScreen), findsOneWidget);
      expect((await repo.fetchInvite(mine.id)).status, InviteStatus.cancelled);
      // Theirs is theirs to take back; the alert is hidden during the battle.
      expect((await repo.fetchInvite(theirs.id)).status, InviteStatus.pending);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('paired, then the waiting room closes (the battle is over): '
        'the accepted invite is taken back', (tester) async {
      holdStill(tester);
      final repo = repository();
      final sent = repo.receiveInvite(friend, ExerciseType.pushUp);
      final accepted = await repo.acceptInvite(sent.id);
      final sessions = await openLobby(
        tester,
        repo,
        FriendBattle(
          friend: friend,
          exercise: ExerciseType.pushUp,
          accepted: accepted,
        ),
      );
      sessions.single.found();
      await tester.pump();
      expect((await repo.fetchInvite(sent.id)).status, InviteStatus.accepted);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect((await repo.fetchInvite(sent.id)).status, InviteStatus.cancelled);
    });

    testWidgets('a friend battle offers no 다시 매칭 after a cancel', (
      tester,
    ) async {
      holdStill(tester);
      final repo = repository();
      final sessions = await openLobby(
        tester,
        repo,
        const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
      );
      sessions.single.found();
      await settle(tester);
      await tester.tap(find.text('알겠어요'));
      await settle(tester);
      await countDownToSetup(tester);
      await settle(tester);
      final battle = tester.widget<OnlineBattleScreen>(
        find.byType(OnlineBattleScreen),
      );
      expect(battle.offerRematch, isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });

    testWidgets('the app routes a FriendBattle to the lobby on its '
        'repository', (tester) async {
      final auth = await loggedIn();
      final repo = repository();
      final sessions = <_Session>[];
      await tester.pumpWidget(
        GymRatsApp(
          authRepository: auth,
          userRepository: FakeUserRepository(),
          friendRepository: repo,
          createOnlineSession: (u, t, a) {
            final session = _Session(u, t, a);
            sessions.add(session);
            return session;
          },
        ),
      );
      await settle(tester);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      unawaited(
        navigator.pushNamed(
          GymRatsApp.onlineBattleRoute,
          arguments: const FriendBattle(
            friend: friend,
            exercise: ExerciseType.squat,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final lobby = tester.widget<OnlineLobbyScreen>(
        find.byType(OnlineLobbyScreen),
      );
      expect(lobby.exercise, ExerciseType.squat);
      expect(lobby.friendBattle!.friend, friend);
      expect(lobby.friends, same(repo));
      expect(sessions.single.friendId, '2');
      expect(repo.invites.single.exercise, ExerciseType.squat);
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      unawaited(navigator.pushNamed(GymRatsApp.friendsRoute));
      await settle(tester);
      expect(find.text('헬창#0002'), findsOneWidget);
    });

    group('A11: the friend battle\'s own waiting room', () {
      late DateTime clock;

      setUp(() => clock = DateTime(2026, 11, 27, 12));

      InMemoryFriendRepository clocked() => InMemoryFriendRepository(
        me: me,
        people: const [friend],
        now: () => clock,
      )..friends.add(friend);

      Finder inBoard(Finder of) =>
          find.descendant(of: find.byType(FriendWaitView), matching: of);

      testWidgets('inviting: CHALLENGE, 신청 취소, the two-line title, me on '
          'lime, "?" for the friend and the minute on the ring (spec 5)', (
        tester,
      ) async {
        final repo = clocked();
        await openLobby(
          tester,
          repo,
          const FriendBattle(friend: friend, exercise: ExerciseType.squat),
          now: () => clock,
          myCharacter: 'kangaroo',
        );
        expect(find.byType(FriendWaitView), findsOneWidget);
        expect(find.byType(BattleSearchRadar), findsNothing);
        expect(find.text('CHALLENGE'), findsOneWidget);
        expect(find.text('신청 취소'), findsOneWidget);
        expect(find.text('헬창님의\n수락을 기다리는 중'), findsOneWidget);
        expect(find.text('스쿼트 · 30초', findRichText: true), findsOneWidget);
        expect(find.text('나'), findsOneWidget);
        expect(find.text('로그인사용자'), findsOneWidget);
        expect(find.text('친구'), findsOneWidget);
        expect(find.text('헬창'), findsOneWidget);
        expect(find.text('?'), findsNWidgets(2), reason: 'edge and fill');
        final mine = tester.widget<CharacterIdleFigure>(
          inBoard(find.byType(CharacterIdleFigure)).first,
        );
        expect((mine.characterId, mine.side), ('kangaroo', BattleSide.me));
        expect(
          inBoard(find.byType(CharacterIdleFigure))
              .evaluate()
              .map((e) => (e.widget as CharacterIdleFigure).characterId),
          everyElement('kangaroo'),
          reason: 'no friend character before an accept',
        );
        expect(find.text('60'), findsOneWidget);
        expect(
          tester.widget<FriendWaitRing>(find.byType(FriendWaitRing)).sweep,
          1,
        );
        expect(find.text(FriendWaitView.prepTitle), findsOneWidget);
        expect(
          find.text(FriendWaitView.tipOf(ExerciseType.squat)),
          findsOneWidget,
        );
        // My character goes with the invite (A11 spec 7).
        expect(repo.invites.single.character, 'kangaroo');
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('the number and the ring follow the invite\'s expires_at '
          'every second (spec 5, 9.9)', (tester) async {
        final repo = clocked();
        await openLobby(
          tester,
          repo,
          const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
          now: () => clock,
        );
        final expires = repo.invites.single.expiresAt;
        clock = expires.subtract(const Duration(seconds: 42));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('42'), findsOneWidget);
        expect(
          tester.widget<FriendWaitRing>(find.byType(FriendWaitRing)).sweep,
          closeTo(42 / 60, 1e-12),
        );
        clock = expires.subtract(const Duration(seconds: 9));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('9'), findsOneWidget);
        // The same count as the alert's and the friends page's.
        expect(repo.invites.single.secondsLeftAt(clock), 9);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('accepted: MATCHING, 나가기, VS, and the inviter\'s character '
          'facing me instead of "?" (spec 5)', (tester) async {
        final repo = clocked();
        final sent = repo.receiveInvite(
          friend,
          ExerciseType.pushUp,
          character: 'bear',
        );
        final accepted = await repo.acceptInvite(sent.id);
        await openLobby(
          tester,
          repo,
          FriendBattle(
            friend: friend,
            exercise: ExerciseType.pushUp,
            accepted: accepted,
          ),
          now: () => clock,
        );
        expect(find.text('MATCHING'), findsOneWidget);
        expect(find.text('나가기'), findsOneWidget);
        expect(find.text('헬창님을\n기다리는 중'), findsOneWidget);
        expect(find.text('VS'), findsOneWidget);
        expect(find.text('?'), findsNothing);
        expect(find.byType(FriendWaitRing), findsNothing);
        expect(
          {
            for (final e in inBoard(
              find.byType(CharacterIdleFigure),
            ).evaluate())
              (
                (e.widget as CharacterIdleFigure).characterId,
                (e.widget as CharacterIdleFigure).side,
              ),
          },
          {('mouse', BattleSide.me), ('bear', BattleSide.opponent)},
        );
        expect(find.text(FriendWaitView.prepTitle), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('declined: DECLINED, 나가기, ✕, the friend\'s cell gray with '
          '"?" dimmed, 다시 신청 and 친구 목록으로 (spec 5)', (tester) async {
        final repo = clocked();
        await openLobby(
          tester,
          repo,
          const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
          now: () => clock,
        );
        repo.answer(repo.invites.single.id, InviteStatus.declined);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.text('DECLINED'), findsOneWidget);
        expect(find.text('나가기'), findsOneWidget);
        expect(find.text('헬창님이\n대결 신청을 거절했어요'), findsOneWidget);
        expect(find.byType(FriendWaitRing), findsNothing);
        expect(find.text('?'), findsNWidgets(2));
        expect(
          tester
              .widget<Opacity>(
                find
                    .ancestor(
                      of: find.text('?').first,
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          0.45,
        );
        expect(
          tester
              .widgetList<ColoredBox>(inBoard(find.byType(ColoredBox)))
              .map((b) => b.color),
          contains(FriendColors.quiet),
        );
        expect(find.text(FriendWaitView.prepTitle), findsNothing);
        expect(find.text('헬창님에게 다시 신청'), findsOneWidget);
        expect(find.text('친구 목록으로'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('a minute without an answer: TIME OUT, 0 and an empty ring '
          '(spec 5)', (tester) async {
        final repo = clocked();
        await openLobby(
          tester,
          repo,
          const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
          now: () => clock,
        );
        clock = clock.add(const Duration(minutes: 1));
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.text('TIME OUT'), findsOneWidget);
        expect(find.text('헬창님이\n1분 안에 수락하지 않았어요'), findsOneWidget);
        expect(find.text('0'), findsOneWidget);
        expect(
          tester.widget<FriendWaitRing>(find.byType(FriendWaitRing)).sweep,
          0,
        );
        expect(find.text('헬창님에게 다시 신청'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('ended otherwise: CLOSED with the end\'s own words; the '
          'invited side has only 친구 목록으로 (spec 5)', (tester) async {
        final repo = clocked();
        final sent = repo.receiveInvite(friend, ExerciseType.pushUp);
        final accepted = await repo.acceptInvite(sent.id);
        await openLobby(
          tester,
          repo,
          FriendBattle(
            friend: friend,
            exercise: ExerciseType.pushUp,
            accepted: accepted,
          ),
          now: () => clock,
        );
        await repo.cancelInvite(sent.id);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.text('CLOSED'), findsOneWidget);
        expect(find.text('헬창님이 대결을 취소했어요.'), findsOneWidget);
        expect(find.text('헬창님에게 다시 신청'), findsNothing);
        expect(find.text('친구 목록으로'), findsOneWidget);
        expect(find.text('?'), findsNWidgets(2));
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      testWidgets('친구 목록으로 closes the waiting room', (tester) async {
        final repo = clocked();
        await openLobby(
          tester,
          repo,
          const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
          now: () => clock,
        );
        repo.answer(repo.invites.single.id, InviteStatus.declined);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        await tester.tap(find.text('친구 목록으로'));
        await settle(tester);
        expect(find.byType(OnlineLobbyScreen), findsNothing);
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('going back while waiting still asks first', (tester) async {
        final repo = clocked();
        final sessions = await openLobby(
          tester,
          repo,
          const FriendBattle(friend: friend, exercise: ExerciseType.pushUp),
          now: () => clock,
        );
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(ExitDialog), findsOneWidget);
        expect(sessions.single.left, isFalse);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      });

      for (final (size, scale) in const [
        (Size(360, 780), 1.3),
        (Size(320, 640), 1.0),
      ]) {
        testWidgets('it fits ${size.width.toInt()} x ${size.height.toInt()} '
            'with $scale times the text (spec 9.10)', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final repo = clocked();
          await openLobby(
            tester,
            repo,
            const FriendBattle(friend: friend, exercise: ExerciseType.squat),
            now: () => clock,
          );
          expect(tester.takeException(), isNull);
          repo.answer(repo.invites.single.id, InviteStatus.declined);
          await tester.pump(const Duration(seconds: 2));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('친구 목록으로'), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        });
      }
    });
  });

  testWidgets('the main match keeps the radar, not the friend waiting room '
      '(A11 spec 9.6)', (tester) async {
    final auth = await loggedIn();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: OnlineLobbyScreen(
          auth: auth,
          createSession: (u, t, a) => _Session(u, t, a),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(BattleSearchRadar), findsOneWidget);
    expect(find.text('실시간 상대를 찾는 중'), findsOneWidget);
    expect(find.byType(FriendWaitView), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

/// Calls [opened] for every online battle screen pushed.
class _OpenedBattles extends NavigatorObserver {
  _OpenedBattles(this.opened);

  final void Function(OnlineBattleScreen screen) opened;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is MaterialPageRoute) {
      final context = navigator?.context;
      if (context == null) return;
      final page = route.builder(context);
      if (page is OnlineBattleScreen) opened(page);
    }
  }
}
