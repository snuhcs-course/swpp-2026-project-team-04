import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/main.dart';
import 'package:gymrats_app/models/battle_result.dart';
import 'package:gymrats_app/models/battle_rules.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/game_score.dart';
import 'package:gymrats_app/models/match_record.dart';
import 'package:gymrats_app/models/pose_frame.dart';
import 'package:gymrats_app/models/rep_event.dart';
import 'package:gymrats_app/models/setup_hint_short.dart';
import 'package:gymrats_app/screens/battle_screen.dart'
    show BattleSetupListener, PersonTrackingPauseNotice;
import 'package:gymrats_app/screens/online_battle_screen.dart';
import 'package:gymrats_app/services/device/phone_tilt.dart';
import 'package:gymrats_app/services/feedback/form_report_store.dart';
import 'package:gymrats_app/services/online/online_battle_session.dart';
import 'package:gymrats_app/services/pose/camera_service.dart';
import 'package:gymrats_app/services/pose/rep_judge.dart';
import 'package:gymrats_app/services/pose/setup_checker.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/viewmodels/rep_counter_viewmodel.dart';
import 'package:gymrats_app/widgets/battle_arena.dart';
import 'package:gymrats_app/widgets/battle_camera_area.dart';
import 'package:gymrats_app/widgets/battle_camera_view.dart';
import 'package:gymrats_app/widgets/battle_fx_motion.dart';
import 'package:gymrats_app/widgets/battle_stage.dart';
import 'package:gymrats_app/widgets/battle_stage_model.dart';
import 'package:gymrats_app/widgets/character_figure.dart';
import 'package:gymrats_app/widgets/chest_height_overlay.dart';
import 'package:gymrats_app/widgets/pose_camera_view.dart';
import 'package:gymrats_app/widgets/pose_silhouette_guide.dart';
import 'package:gymrats_app/widgets/pose_silhouette_squat.dart';
import 'package:gymrats_app/widgets/squat_height_overlay.dart';
import 'package:gymrats_app/models/feedback_goal.dart';
import 'package:gymrats_app/services/feedback/goal_progress.dart';
import 'package:gymrats_app/services/feedback/goal_store.dart';
import 'package:gymrats_app/viewmodels/auth_viewmodel.dart';
import 'package:gymrats_app/widgets/battle_stage_hud.dart';
import 'package:provider/provider.dart';

import '../support/auth_fakes.dart';
import '../support/fakes.dart';
import '../support/flow_snapshot.dart';
import '../support/game_fakes.dart';
import '../support/pose_fixtures.dart';
import '../support/placed_phone.dart';
import '../services/pose/person_behind_test_support.dart';

class _Session extends OnlineBattleSession {
  _Session({super.exercise, required this.now})
    : super(
        endpoint: Uri.parse('wss://example.com/ws/v1/battle'),
        accessToken: 'test-only',
        character: 'bear',
      ) {
    playerId = 'me';
    connected = true;
    phase = OnlinePhase.preparing;
    opponent = const OnlinePlayer('opponent', '상대사용자', 'seal');
  }
  final int Function() now;

  @override
  int get serverNow => now();
  final publishedPoses = <PoseFrame?>[];
  @override
  void publishPose(PoseFrame? frame) {
    publishedPoses.add(frame);
    super.publishPose(frame);
  }

  final readyRequests = <bool>[];
  var leaves = 0;

  /// False: the server has not answered ready yet (a slow confirmation).
  bool confirmReady = true;
  @override
  void ready(bool value) {
    if (!canReady) return;
    readyRequests.add(value);
    if (!confirmReady) return;
    if (value) {
      readyPlayers.add(playerId!);
    } else {
      readyPlayers.remove(playerId);
    }
    notifyListeners();
  }

  @override
  Future<void> leave() async {
    leaves++;
  }

  /// The server sets the start [inMs] from now.
  void scheduleStart({int inMs = 3000}) {
    phase = OnlinePhase.scheduled;
    readyPlayers = {'me', 'opponent'};
    startAtMs = serverNow + inMs;
    endAtMs = startAtMs! + durationMs;
    notifyListeners();
  }
}

/// Counts the routes put in another's place, by name.
class _Replacements extends NavigatorObserver {
  final names = <String?>[];
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    names.add(newRoute?.settings.name);
  }
}

/// The server's result of a battle the user won or lost by [reason].
Map<String, dynamic> _result(String reason, {String outcome = 'win'}) => {
  'result_id': 'r' * 32,
  'reason': reason,
  'players': [
    {'player_id': 'me', 'outcome': outcome},
    {
      'player_id': 'opponent',
      'outcome': switch (outcome) {
        'win' => 'loss',
        'loss' => 'win',
        _ => outcome,
      },
    },
  ],
};

/// A goal of [kind] and [target] for push-ups, set with the seal.
FeedbackGoal _goal(GoalKind kind, int target) => FeedbackGoal(
  exercise: ExerciseType.pushUp,
  kind: kind,
  target: target,
  baseline: target - 2,
  title: '목표 $target',
  setAt: DateTime(2026, 11, 17, 14),
  characterId: 'seal',
  fromMatch: 'report-1',
);

/// The app's auth with account 1 signed in.
Future<AuthViewModel> _signedIn() async {
  final repository = ScriptedAuthRepository();
  await repository.logIn(loginId: 'woohyun', password: 'pw');
  return AuthViewModel(repository: repository);
}

void main() {
  late _Session session;
  late FakeCameraService camera;
  late FakePoseEstimator estimator;
  late RepCounterViewModel counter;
  late PhoneTiltMonitor phone;
  late InMemoryFormReportStore reports;
  late FakeUserRepository repository;
  late List<BattleResult> results;
  late _Replacements replacements;
  PoseFrame? streamPose;

  PoseFrame setupPose({double rightWristX = .20}) {
    if (session.exercise == ExerciseType.squat) {
      return standingFrame(showHips: true);
    }
    final overlays = find.byType(BattleGuideOverlay).evaluate();
    final overlay = overlays.isEmpty
        ? null
        : overlays.single.widget as BattleGuideOverlay;
    final share = overlay?.share;
    return alignedPushUpSetupFrame(
      crop: share == null ? const Size(1, 1) : Size(share.width, share.height),
      rightWristX: rightWristX,
    );
  }

  Future<void> open(
    WidgetTester tester, {
    bool denied = false,
    RepJudge? judge,
    ExerciseType exercise = ExerciseType.pushUp,
    double textScale = 1,
    ValueChanged<BattleStageCue>? onCue,
    BattleSetupListener? onSetup,
    GoalStore? goals,
    AuthViewModel? auth,
    bool personGuard = const bool.fromEnvironment('S2_PERSON_GUARD'),
  }) async {
    await prepareFlowSnapshotFonts(tester);
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    session = _Session(
      exercise: exercise,
      now: () => tester.binding.clock.now().millisecondsSinceEpoch,
    );
    addTearDown(session.dispose);
    camera = FakeCameraService();
    if (denied) camera.permission = CameraPermission.denied;
    estimator = FakePoseEstimator();
    streamPose = null;
    phone = placedPhone();
    reports = InMemoryFormReportStore();
    repository = FakeUserRepository();
    results = [];
    replacements = _Replacements();
    final clockStart = tester.binding.clock.now();
    counter = RepCounterViewModel(
      camera: camera,
      estimator: estimator,
      judge: judge ?? FakeRepJudge(),
      phoneTilt: phone,
      enablePersonGuard: personGuard,
      clock: () => tester.binding.clock.now().difference(clockStart),
      roundLength: const Duration(days: 1),
    );
    // As in the app, the battle opens over the lobby.
    final navigator = GlobalKey<NavigatorState>();
    final app = MaterialApp(
      navigatorKey: navigator,
      navigatorObservers: [replacements],
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const Scaffold(body: Text('로비')),
      onGenerateRoute: (settings) => settings.name == GymRatsApp.resultRoute
          ? MaterialPageRoute<void>(
              settings: settings,
              builder: (_) {
                results.add(settings.arguments! as BattleResult);
                return const Scaffold(body: Text('결과 화면'));
              },
            )
          : null,
    );
    await tester.pumpWidget(
      goals == null
          ? app
          : MultiProvider(
              providers: [
                Provider<GoalStore>.value(value: goals),
                if (auth != null)
                  ChangeNotifierProvider<AuthViewModel>.value(value: auth),
              ],
              child: app,
            ),
    );
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => OnlineBattleScreen(
            session: session,
            formReports: reports,
            userRepository: repository,
            createCounter: () => counter,
            playerName: '우현',
            setupClock: () => tester.binding.clock.now().difference(clockStart),
            setupConfig: const SetupConfig(
              readyDelay: Duration.zero,
              dropDelay: Duration.zero,
            ),
            onCue: onCue,
            onSetup: onSetup,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Lets [ms] pass on the stage, a frame at a time. The stage never
  /// settles: its fighters breathe.
  Future<void> wait(WidgetTester tester, int ms) async {
    for (var left = ms; left > 0; left -= 50) {
      // An ordinary animation wait keeps receiving camera frames. Tests of a
      // deliberately stalled stream use tester.pump directly instead.
      if (streamPose case final current? when camera.isStreaming) {
        estimator.frames.add(freshPose(current));
        camera.emit();
        await tester.pump();
      }
      await tester.pump(Duration(milliseconds: left < 50 ? left : 50));
    }
  }

  /// The setup cue the screen gives the camera area (A9); null for none.
  SetupHintShort? cueOf(WidgetTester tester) =>
      tester.widget<BattleCameraArea>(find.byType(BattleCameraArea)).setupCue;

  /// The setup cue on screen (A9): its two short lines, and its whole
  /// [sentence] only for a screen reader.
  void showsCue(
    WidgetTester tester,
    String first,
    String second,
    String sentence,
  ) {
    expect(find.text(first), findsOneWidget, reason: sentence);
    expect(find.text(second), findsOneWidget, reason: sentence);
    expect(find.text(sentence), findsNothing, reason: sentence);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel(sentence), findsOneWidget, reason: sentence);
    handle.dispose();
  }

  BattleStageState stage(WidgetTester tester) =>
      tester.widget<BattleArena>(find.byType(BattleArena)).state;

  BattleFxFrame frame(WidgetTester tester) =>
      tester.widget<BattleStage>(find.byType(BattleStage)).frame;

  /// Lets a camera frame through, with the setup pose found or not.
  Future<void> pose(
    WidgetTester tester, {
    bool found = true,
    PoseFrame? landmarks,
  }) async {
    streamPose = landmarks ?? (found ? setupPose() : emptyFrame());
    estimator.frames.add(streamPose);
    camera.emit();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
  }

  /// A round running for [elapsedMs], with [leftMs] left, with the game.
  Future<void> play(
    WidgetTester tester, {
    int elapsedMs = 100,
    int leftMs = 15000,
    BattleRules? rules = battleRules,
  }) async {
    // Online rounds follow a fresh setup observation, even when the test
    // fast-forwards the server's countdown.
    await pose(tester);
    session.rules = rules;
    session.startAtMs = session.serverNow - elapsedMs;
    session.endAtMs = session.serverNow + leftMs;
    session.phase = OnlinePhase.playing;
    session.notifyListeners();
    await tester.pump();
    await pose(tester);
    // From the setup the line comes down and the fighters pop up (W2b 3-B,
    // 600 ms); the round's checks begin once they stand.
    await wait(tester, 600);
  }

  /// Plays a short online round and ends it with the server's [result],
  /// [endedAfterMs] into the round if given.
  Future<void> finishRound(
    WidgetTester tester,
    Map<String, dynamic> result, {
    int? endedAfterMs,
  }) async {
    await pose(tester);
    session.durationMs = 30000;
    session.startAtMs = session.serverNow - 100;
    session.endAtMs = session.serverNow + 29900;
    session.phase = OnlinePhase.playing;
    session.notifyListeners();
    await tester.pump();
    await pose(tester);
    session.phase = OnlinePhase.finished;
    session.result = {
      ...result,
      if (endedAfterMs != null)
        'ended_at_ms': session.startAtMs! + endedAfterMs,
    };
    session.notifyListeners();
    await tester.pump();
    // Let the report be written and sent.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }

  /// Plays the ending to 결과 보기 and presses it.
  Future<BattleResult> showResult(WidgetTester tester) async {
    await wait(tester, 2400);
    expect(find.text('결과 보기'), findsOneWidget);
    await tester.tap(find.text('결과 보기'));
    await wait(tester, 400);
    expect(find.text('결과 화면'), findsOneWidget);
    return results.single;
  }

  // At 2.0x text the band (y 177-353 on a 360 x 780 phone) used to cover the
  // check's first line; at 1.0x it did not.
  for (final textScale in [1.0, 2.0]) {
    testWidgets(
      'while the person check asks for a tap in the setup, the setup band and '
      'its frame step aside, at ${textScale}x text, and the check is clear of '
      'the camera switch; once it is confirmed the band is back (A9 with S2)',
      (tester) async {
        await open(tester, personGuard: true, textScale: textScale);
        final band = find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_SetupCueBoard',
        );
        final statusFrame = find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).border is Border &&
              ((w.decoration as BoxDecoration).border! as Border).left.width ==
                  BattleCameraArea.frameWidth,
        );
        await pose(tester);
        await wait(tester, 1000);
        expect(band, findsOneWidget);
        final original = standingFrame();
        streamPose = null;
        estimator.frames.add(
          PoseFrame(
            imageWidth: original.imageWidth,
            imageHeight: original.imageHeight,
            keypoints: {
              for (final entry in original.keypoints.entries)
                entry.key: Keypoint(
                  landmark: entry.key,
                  x: entry.value.x + 300,
                  y: entry.value.y,
                  likelihood: entry.value.likelihood,
                ),
            },
          ),
        );
        camera.emit();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));
        expect(find.text('확인 후 계속'), findsOneWidget);
        expect(cueOf(tester), isNull);
        await tester.pump(BattleCameraArea.cueHold);
        expect(band, findsNothing);
        expect(statusFrame, findsNothing);
        final notice = tester.getRect(
          find
              .descendant(
                of: find.byType(PersonTrackingPauseNotice),
                matching: find.byType(Material),
              )
              .first,
        );
        final area = tester.getRect(find.byType(BattleCameraArea));
        expect(area.contains(notice.topLeft), isTrue);
        expect(area.contains(notice.bottomRight), isTrue);
        final cameraSwitch = tester.getRect(
          find.byIcon(Icons.cameraswitch_outlined),
        );
        expect(notice.overlaps(cameraSwitch), isFalse);
        expect(
          find.widgetWithText(FilledButton, '확인 후 계속').hitTestable(),
          findsOneWidget,
        );
        // Back in view, then confirmed: the band and its frame are back.
        await pose(tester);
        await tester.tap(find.text('확인 후 계속'));
        await tester.pump();
        await pose(tester);
        expect(find.text('확인 후 계속'), findsNothing);
        expect(cueOf(tester), isNotNull);
        expect(band, findsOneWidget);
        expect(statusFrame, findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('experimental online guard pauses and requires confirmation', (
    tester,
  ) async {
    final judge = FakeRepJudge();
    await open(tester, judge: judge, personGuard: true);
    await pose(tester);
    await play(tester);
    final original = standingFrame();
    final shifted = PoseFrame(
      imageWidth: original.imageWidth,
      imageHeight: original.imageHeight,
      keypoints: {
        for (final entry in original.keypoints.entries)
          entry.key: Keypoint(
            landmark: entry.key,
            x: entry.value.x + 300,
            y: entry.value.y,
            likelihood: entry.value.likelihood,
          ),
      },
    );
    judge.closeRep();
    estimator.frames.add(shifted);
    camera.emit();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text('확인 후 계속'), findsOneWidget);
    expect(session.publishedPoses.last, isNull);
    expect(counter.state.validReps, 0);
    await pose(tester);
    expect(session.publishedPoses.last, isNull);
    expect(counter.state.validReps, 0);
    await tester.tap(find.text('확인 후 계속'));
    await tester.pump();
    await pose(tester);
    expect(counter.state.validReps, 1);
    await tester.pumpWidget(const SizedBox());
  });

  group('before the start', () {
    testWidgets('the stage draws my character and the one the opponent sent', (
      tester,
    ) async {
      await open(tester);
      expect(
        tester.widget<BattleArena>(find.byType(BattleArena)).characters,
        const BattleCharacters(me: 'bear', opponent: 'seal'),
      );
      // While setting up no fighter stands on the stage (W2b 3-B); they pop
      // up as the round begins.
      expect(find.byType(CharacterFigure), findsNothing);
      await play(tester);
      expect(
        tester
            .widgetList<CharacterFigure>(find.byType(CharacterFigure))
            .map((figure) => (figure.characterId, figure.side)),
        containsAll([('bear', BattleSide.me), ('seal', BattleSide.opponent)]),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('both players set up on the stage; the camera area has the '
        'setup bar and the setup cue, and no 준비 / 준비 취소 button (team '
        'decision 2026-11-15): the pose held, ready goes by itself', (
      tester,
    ) async {
      await open(tester);
      expect(stage(tester).phase, BattleStagePhase.setup);
      expect(stage(tester).myName, '우현');
      expect(stage(tester).opponentName, '상대사용자');
      // No status band (A12): the two chips say it.
      expect(find.text('자세 세팅 중'), findsNothing);
      expect(find.text('나 · 세팅 중'), findsOneWidget);
      expect(find.text('상대 · 세팅 중'), findsOneWidget);
      expect(find.text('준비'), findsNothing);
      expect(find.bySemanticsLabel('자세 세팅 진행'), findsOneWidget);
      await pose(tester);
      showsCue(tester, '그대로', '멈춰요', '자세 확인! 3초 후 자동으로 준비해요');
      expect(cueOf(tester)!.holding, isTrue);
      expect(find.text('준비'), findsNothing);
      await wait(tester, 3100);
      expect(session.readyRequests, [true]);
      await tester.pump();
      showsCue(tester, '상대를', '기다려요', '상대 준비를 기다리는 중…');
      expect(cueOf(tester)!.state, SetupCueState.match);
      await wait(tester, 100);
      expect(find.text('상대를 기다리는 중'), findsNothing);
      expect(find.text('나 · 준비 완료'), findsOneWidget);
      expect(find.text('상대 · 세팅 중'), findsOneWidget);
      expect(find.text('준비'), findsNothing);
      expect(find.text('준비 취소'), findsNothing);
      expect(session.startAtMs, isNull);
      expect(counter.history, isEmpty);
      expect(counter.roundLength, const Duration(days: 1));
      await captureFlowSnapshot('online-ready-waiting');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('online setup requires a propped and still phone', (
      tester,
    ) async {
      await open(tester);
      phone.isPropped = false;
      await pose(tester);
      // The cue from the open, 카메라 / 앞으로, keeps the band for its hold.
      await wait(tester, BattleCameraArea.cueHold.inMilliseconds);
      showsCue(tester, '폰을 더', '세워요', '폰을 더 세워 주세요.');
      await wait(tester, 3100);
      expect(session.readyRequests, isEmpty);
      phone.isPropped = true;
      phone.isStill = false;
      await pose(tester);
      showsCue(tester, '폰을', '고정해요', '폰이 흔들리지 않게 두세요.');
      await wait(tester, 3100);
      expect(session.readyRequests, isEmpty);
      phone.isStill = true;
      await pose(tester);
      await wait(tester, 3100);
      expect(session.readyRequests, [true]);
      phone.isStill = false;
      await pose(tester);
      expect(session.readyRequests, [true, false]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('losing the valid pose revokes ready instead of starting the '
        'round', (tester) async {
      await open(tester);
      await pose(tester);
      await wait(tester, 3100);
      expect(session.readyRequests, [true]);
      await pose(tester, found: false);
      expect(session.readyRequests, [true, false]);
      expect(session.phase, OnlinePhase.preparing);
      expect(session.startAtMs, isNull);
      expect(cueOf(tester), isNot(const SetupHintShort.waitingForOpponent()));
      // Once the band's hold is over it no longer says so either.
      await tester.pump(BattleCameraArea.cueHold);
      expect(find.text('기다려요'), findsNothing);
      expect(find.text('준비'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the camera switch is there while setting up', (tester) async {
      await open(tester);
      await pose(tester);
      expect(find.bySemanticsLabel('카메라 전환'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the push-up silhouette lies over the camera as in the bot '
        'battle, turns ready with the pose and stays through the countdown; '
        'the chest lines come with the round', (tester) async {
      await open(tester);
      await pose(tester, found: false);
      final guide = find.byType(PoseSilhouetteGuide);
      expect(guide, findsOneWidget);
      expect(tester.widget<PoseSilhouetteGuide>(guide).ready, isFalse);
      // Laid where a cropping camera would show it, the strips around it
      // dimmed (the S22's 360 x 387 below the line).
      final overlay = tester.widget<BattleGuideOverlay>(
        find.byType(BattleGuideOverlay),
      );
      expect(
        overlay.share,
        BattleCameraView.coverShare(3 / 4, const Size(360, 387)),
      );
      final picture = tester.getRect(find.byType(PoseCameraView));
      expect(tester.getSize(guide).width, closeTo(picture.width, .01));
      expect(
        tester.getSize(guide).height,
        closeTo(picture.height * overlay.share.height, .01),
      );
      expect(tester.getCenter(guide), offsetMoreOrLessEquals(picture.center));
      expect(find.byType(ChestHeightOverlay), findsNothing);

      await pose(tester);
      expect(tester.widget<PoseSilhouetteGuide>(guide).ready, isTrue);
      session.scheduleStart(inMs: 5000);
      await wait(tester, 100);
      expect(stage(tester).phase, BattleStagePhase.countdown);
      expect(guide, findsOneWidget);
      expect(find.byType(ChestHeightOverlay), findsNothing);

      await play(tester);
      expect(guide, findsNothing);
      expect(find.byType(ChestHeightOverlay), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a squat setup shows the silhouette; the squat lines come '
        'with the round, and no line of words (A9 spec 6)', (tester) async {
      await open(tester, exercise: ExerciseType.squat);
      await pose(tester);
      expect(find.byType(PoseSilhouetteGuide), findsNothing);
      expect(find.byType(StandingSilhouetteGuide), findsOneWidget);
      expect(find.byType(BattleGuideOverlay), findsOneWidget);
      expect(find.byType(SquatHeightOverlay), findsNothing);
      session.scheduleStart(inMs: 5000);
      await wait(tester, 100);
      expect(find.byType(SquatHeightOverlay), findsNothing);
      await play(tester);
      expect(find.byType(StandingSilhouetteGuide), findsNothing);
      expect(find.byType(SquatHeightOverlay), findsOneWidget);
      // Through the round's frames: neither a hint nor a setup cue, none of
      // the squat lines the bot battle used to show.
      for (var i = 0; i < 3; i++) {
        await pose(tester);
        final area = tester.widget<BattleCameraArea>(
          find.byType(BattleCameraArea),
        );
        expect(area.hint, isNull);
        expect(area.setupCue, isNull);
        for (final line in const [
          '정면에서 전신이 보이도록 서 주세요',
          '일어선 상태 · 무릎 가까이 앉아 주세요',
          '앉은 상태 · 이제 일어서세요',
        ]) {
          expect(find.text(line), findsNothing);
        }
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no silhouette while the app is away, the camera reopens or '
        'it has failed', (tester) async {
      await open(tester);
      await pose(tester);
      final guide = find.byType(PoseSilhouetteGuide);
      expect(guide, findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(counter.state.phase, isNot(CounterPhase.running));
      expect(find.byType(BattleCameraView), findsOneWidget);
      expect(guide, findsNothing);

      // Back, with a camera slow to open.
      camera.startGate = Completer();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(counter.state.phase, CounterPhase.starting);
      expect(guide, findsNothing);
      camera.startGate!.complete();
      await tester.pump();
      await tester.pump();
      expect(counter.state.phase, CounterPhase.running);
      expect(guide, findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await open(tester, denied: true);
      expect(find.byType(PoseSilhouetteGuide), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a lost connection is said in the setup cue, in amber with no '
        'frame, and the auto ready starts over once it is back', (
      tester,
    ) async {
      await open(tester);
      await pose(tester);
      await wait(tester, 1000);
      session.connected = false;
      session.notifyListeners();
      await tester.pump();
      showsCue(tester, '연결', '확인 중', '재연결 중 · 준비 상태 확인 중…');
      expect(cueOf(tester)!.state, SetupCueState.notice);
      await wait(tester, 1000);
      session.connected = true;
      session.notifyListeners();
      await tester.pump();
      // 3.1 s after the pose: the count from before the loss was dropped,
      // so nothing is sent yet; a full new count runs from the reconnect.
      await wait(tester, 1100);
      expect(session.readyRequests, isEmpty);
      await wait(tester, 2000);
      expect(session.readyRequests, [true]);
      session.connected = false;
      session.notifyListeners();
      await tester.pump();
      // The round's band is for the round only.
      expect(find.text('재연결 중 · 경기 시간은 계속 진행됩니다.'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the countdown: the time to the start in the hint, then 3, '
        '2, 1 and GO! on the stage', (tester) async {
      await open(tester);
      await pose(tester);
      session.scheduleStart(inMs: 5000);
      await wait(tester, 100);
      expect(stage(tester).phase, BattleStagePhase.countdown);
      expect(find.text('5초 후 함께 시작'), findsOneWidget);
      // The setup's things fade out with the line coming down, with no
      // ready button among them; the two ready chips say both are ready as
      // they go.
      expect(find.text('준비'), findsNothing);
      expect(find.text('나 · 준비 완료'), findsOneWidget);
      expect(find.text('상대 · 준비 완료'), findsOneWidget);
      await wait(tester, 600);
      expect(find.text('준비'), findsNothing);
      // Then the fighters stand, both tagged ready until the numbers.
      expect(find.text('준비 완료'), findsNWidgets(2));
      await captureFlowSnapshot('online-countdown');
      await wait(tester, 1600);
      expect(find.text('3'), findsOneWidget);
      // From 3 seconds on the stage counts; the hint has nothing to add.
      session.startAtMs = session.serverNow + 2500;
      session.notifyListeners();
      await tester.pump();
      expect(find.textContaining('초 후 함께 시작'), findsNothing);
      await wait(tester, 2900);
      expect(find.text('GO!'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a lost connection during the countdown is said in the hint, '
        'not in the round\'s band', (tester) async {
      await open(tester);
      await pose(tester);
      session.scheduleStart(inMs: 5000);
      session.connected = false;
      session.notifyListeners();
      await wait(tester, 100);
      expect(find.text('재연결 중 · 준비 상태 확인 중…'), findsOneWidget);
      expect(find.text('재연결 중 · 경기 시간은 계속 진행됩니다.'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('camera permission failure keeps setup and recovery controls '
        'visible', (tester) async {
      await open(tester, denied: true);
      expect(find.text('카메라 권한 또는 자세 인식을 확인해주세요.'), findsOneWidget);
      expect(find.text('카메라 다시 준비'), findsOneWidget);
      expect(find.text('준비'), findsNothing);
      expect(session.readyRequests, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    for (final scale in [1.3, 2.0]) {
      testWidgets('at $scale x text size nothing overflows, before the start '
          'and in the round', (tester) async {
        await open(tester, textScale: scale);
        await pose(tester);
        expect(tester.takeException(), isNull);
        await play(tester);
        session.connected = false;
        session.notifyListeners();
        await wait(tester, 100);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  group('back before the start names the opponent in the leave dialog', () {
    for (final (name, words) in const [
      ('상대사용자', '상대사용자와의 대결이 취소되고\n홈으로 돌아가요.'),
      ('진영', '진영과의 대결이 취소되고\n홈으로 돌아가요.'),
      ('Mike', 'Mike 님과의 대결이 취소되고\n홈으로 돌아가요.'),
      ('NightRunner7', 'NightRunner7 님과의\n대결이 취소되고\n홈으로 돌아가요.'),
    ]) {
      testWidgets(name, (tester) async {
        await open(tester);
        session.opponent = OnlinePlayer('opponent', name, 'seal');
        await tester.binding.handlePopRoute();
        await wait(tester, 400);
        expect(find.text('게임에서 나갈까요?'), findsOneWidget);
        expect(find.text(words), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  testWidgets('the leave button asks first; leaving after the start tells '
      'the server and closes the battle', (tester) async {
    await open(tester);
    await play(tester);
    await tester.tap(find.bySemanticsLabel('게임 나가기'));
    await wait(tester, 400);
    expect(find.text('시작 후 나가면 서버 규칙에 따라\n기권 처리됩니다.'), findsOneWidget);
    await tester.tap(find.text('계속하기'));
    await wait(tester, 400);
    expect(session.leaves, 0);
    await tester.tap(find.bySemanticsLabel('게임 나가기'));
    await wait(tester, 400);
    await tester.tap(find.widgetWithText(TextButton, '게임 나가기'));
    await wait(tester, 1000);
    expect(session.leaves, 1);
    expect(find.byType(OnlineBattleScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  group('in the round', () {
    testWidgets('the stage shows the server\'s scores, valid reps and bar, '
        'and the camera its chest lines', (tester) async {
      await open(tester);
      await play(tester);
      session.myReps = 3;
      session.opponentReps = 2;
      session.myScore = 45;
      session.opponentScore = 20;
      session.notifyListeners();
      await wait(tester, 100);
      final now = stage(tester);
      expect(now.phase, BattleStagePhase.playing);
      expect((now.myScore, now.opponentScore), (45, 20));
      expect((now.myReps, now.opponentReps), (3, 2));
      expect(now.barShare, closeTo(.625, 1e-9));
      expect(find.text('45'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.byType(BattleCameraView), findsOneWidget);
      expect(find.byType(ChestHeightOverlay), findsOneWidget);
      expect(tester.takeException(), isNull);
      await captureFlowSnapshot('online-battle-live-indicators');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an older server has no game: the reps are the score, and a '
        'counted rep lands for +1', (tester) async {
      final judge = DepthRepJudge();
      await open(tester, judge: judge);
      await play(tester, rules: null);
      session.myReps = 3;
      session.notifyListeners();
      await tester.pump();
      expect(stage(tester).myScore, 3);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('GOOD'), findsOneWidget);
      await wait(tester, 400);
      expect(find.text('+1'), findsOneWidget);
      expect(session.myLastScore, isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('my rep plays at once, without the server: the grade and its '
        'points from the preview; the score waits for the server', (
      tester,
    ) async {
      final judge = DepthRepJudge();
      await open(tester, judge: judge);
      await play(tester);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('EXCELLENT'), findsOneWidget);
      await wait(tester, 500);
      expect(find.text('+15'), findsOneWidget);
      expect(session.myScore, 0);
      expect(stage(tester).myScore, 0);
      judge.closeRep(reason: RejectReason.insufficientDepth);
      await pose(tester);
      await wait(tester, 200);
      expect(find.text('MISS'), findsOneWidget);
      expect(find.text('더 깊게'), findsOneWidget);
      expect(find.text('+15'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("a rep's grade goes by the counter's pass depth", (
      tester,
    ) async {
      final judge = DepthRepJudge(
        config: const RepJudgeConfig(bottomDepth: .75),
      );
      await open(tester, judge: judge);
      await play(tester);
      // 1.6 x 0.75: a push-up at this depth would only be good.
      judge.closeRep(maxDepth: 1.2);
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('EXCELLENT'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an average rep: amber AVERAGE, its points and the reason on '
        'the sign; a server without Average makes it a miss', (tester) async {
      final judge = DepthRepJudge();
      await open(tester, judge: judge);
      await play(tester);
      judge.closeRep(
        reason: RejectReason.insufficientDepth,
        minElbowAngle: 120,
      );
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('AVERAGE'), findsOneWidget);
      expect(find.text('더 깊게'), findsOneWidget);
      expect(frame(tester).sign!.average, isTrue);
      await wait(tester, 400);
      expect(find.text('+5'), findsOneWidget);
      session.rules = const BattleRules(averagePoints: 0);
      judge.closeRep(reason: RejectReason.insufficientDepth, minElbowAngle: 90);
      await pose(tester);
      await wait(tester, 200);
      expect(find.text('MISS'), findsOneWidget);
      expect(frame(tester).sign!.average, isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the opponent\'s scoring rep lands on me, in pink, once; '
        'a reconnect snapshot does not play it again', (tester) async {
      await open(tester);
      await play(tester);
      session.opponentScore = 10;
      session.opponentReps = 1;
      session.opponentLastScore = const GameRepScore(
        grade: GameGrade.good,
        combo: 1,
        fever: false,
        points: 10,
      );
      session.notifyListeners();
      await wait(tester, 100);
      expect(frame(tester).me.pose, BattlePose.hit);
      final word = frame(tester).banners.single;
      expect((word.text, word.tone), ('GOOD', BattleFxTone.opponent));
      await wait(tester, 2000);
      // The same score again, as after a snapshot: nothing plays.
      session.opponentScore = 10;
      session.notifyListeners();
      await wait(tester, 100);
      expect(frame(tester).banners, isEmpty);
      expect(frame(tester).me.pose, BattlePose.idle);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets("the opponent's rep that earned nothing: their swing misses "
        'with MISS, nothing lands on me, and no sign (the sign is mine); a '
        'reconnect snapshot plays it not again', (tester) async {
      await open(tester);
      await play(tester);
      session.opponentMisses = 1;
      session.notifyListeners();
      await wait(tester, 200);
      expect(frame(tester).opponent.pose, BattlePose.attack);
      expect(frame(tester).me.pose, BattlePose.idle);
      final miss = frame(tester).banners.single;
      expect((miss.text, miss.tone), ('MISS', BattleFxTone.plain));
      expect(frame(tester).sign, isNull);
      expect(stage(tester).opponentScore, 0);
      await wait(tester, 2000);
      // The same count again, as after a snapshot: nothing plays.
      session.notifyListeners();
      await wait(tester, 100);
      expect(frame(tester).banners, isEmpty);
      expect(frame(tester).opponent.pose, BattlePose.idle);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('fever turns the stage cyan with its chip; the danger edge is '
        'on from 60 behind', (tester) async {
      await open(tester);
      await play(tester, elapsedMs: 21000, leftMs: 8500);
      await wait(tester, 300);
      expect(stage(tester).fever, isTrue);
      expect(find.text('FEVER ×2'), findsWidgets);
      expect(stage(tester).danger, isFalse);
      session.opponentScore = 60;
      session.notifyListeners();
      await wait(tester, 300);
      expect(stage(tester).danger, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the danger edge is off while the camera has failed', (
      tester,
    ) async {
      await open(tester, denied: true);
      await play(tester);
      session.opponentScore = 60;
      session.notifyListeners();
      await wait(tester, 300);
      expect(find.text('카메라 권한 또는 자세 인식을 확인해주세요.'), findsOneWidget);
      expect(stage(tester).danger, isFalse);
      expect(frame(tester).dangerOpacity, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a session error in the round is said in the hint', (
      tester,
    ) async {
      await open(tester);
      await play(tester);
      session.error = '잘못된 서버 데이터를 무시했어요.';
      session.notifyListeners();
      await tester.pump();
      expect(find.text('잘못된 서버 데이터를 무시했어요.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a screen reader hears my score when the server\'s answer '
        'brings it, not before', (tester) async {
      final said = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            message,
          ) async {
            final event = message as Map<dynamic, dynamic>;
            if (event['type'] == 'announce') {
              said.add(
                (event['data'] as Map<dynamic, dynamic>)['message'] as String,
              );
            }
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
      final judge = DepthRepJudge();
      await open(tester, judge: judge);
      await play(tester);
      judge.closeRep(maxDepth: 1.4);
      await pose(tester);
      await wait(tester, 300);
      // The blow is seen; the server has not answered yet.
      expect(find.text('GOOD'), findsOneWidget);
      expect(said.where((s) => s.startsWith('내 점수')), isEmpty);
      session.myScore = 10;
      session.myReps = 1;
      session.notifyListeners();
      await tester.pump();
      expect(said.where((s) => s.startsWith('내 점수')), ['내 점수 10점, 유효 1회']);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('my lost connection shows the reconnect band; the opponent\'s '
        'fades them with a tag', (tester) async {
      await open(tester);
      await play(tester);
      session.connected = false;
      session.opponentConnected = false;
      session.notifyListeners();
      await wait(tester, 100);
      expect(find.text('재연결 중 · 경기 시간은 계속 진행됩니다.'), findsOneWidget);
      expect(find.text('연결 끊김'), findsOneWidget);
      expect(frame(tester).opponent.opacity, closeTo(.45, 1e-9));
      session.connected = true;
      session.opponentConnected = true;
      session.notifyListeners();
      await wait(tester, 100);
      expect(find.text('재연결 중 · 경기 시간은 계속 진행됩니다.'), findsNothing);
      expect(find.text('연결 끊김'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the end', () {
    testWidgets('time up waits for the server: TIME!, then its verdict and '
        '결과 보기, which opens the result with the server\'s numbers', (
      tester,
    ) async {
      final judge = DepthRepJudge();
      await open(tester, judge: judge);
      await play(tester);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      judge.closeRep(maxDepth: 1.4);
      await pose(tester);
      session.endAtMs = session.serverNow;
      session.phase = OnlinePhase.awaitingResult;
      session.notifyListeners();
      await wait(tester, 300);
      expect(find.text('TIME!'), findsOneWidget);
      expect(find.text('서버의 최종 결과를 기다리는 중…'), findsOneWidget);
      await wait(tester, 2000);
      expect(find.text('WIN!'), findsNothing);
      expect(find.text('결과 보기'), findsNothing);
      // The leave button stays while there is no result.
      expect(find.bySemanticsLabel('게임 나가기'), findsOneWidget);
      session.myScore = 30;
      session.opponentScore = 20;
      session.myReps = 2;
      session.myInvalidReps = 1;
      session.opponentReps = 2;
      session.phase = OnlinePhase.finished;
      session.result = {
        ..._result('time_up'),
        'ended_at_ms': session.serverNow,
      };
      session.notifyListeners();
      await wait(tester, 100);
      expect(find.text('WIN!'), findsOneWidget);
      final result = await showResult(tester);
      expect(result.matchup.playerName, '우현');
      expect(result.matchup.opponent.name, '상대사용자');
      expect(result.matchup.opponent.isBot, isFalse);
      expect((result.myScore, result.opponentScore), (30, 20));
      expect(
        (result.myReps, result.myInvalidReps, result.opponentReps),
        (2, 1, 2),
      );
      expect(result.outcome, MatchOutcome.win);
      expect(result.end, GameEnd.timeUp);
      expect(result.departure, BattleDeparture.none);
      // The form report goes with it, holding the user's two reps.
      expect(result.form, same((await reports.list()).single));
      expect(result.form!.reps, hasLength(2));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a KO from the server plays the ring-out; the result keeps '
        'the time played, rounded up, and the report is sent with my '
        'character and kept for my account (A10)', (tester) async {
      final auth = await _signedIn();
      addTearDown(auth.dispose);
      await open(tester, goals: MemoryGoalStore(), auth: auth);
      session.rules = battleRules;
      session.myScore = 120;
      session.opponentScore = 20;
      session.myReps = 6;
      session.opponentReps = 2;
      await finishRound(tester, _result('ko'), endedAfterMs: 23400);
      expect(stage(tester).end?.kind, BattleEndKind.knockout);
      expect(stage(tester).end?.winner, BattleSide.me);
      await wait(tester, 1400);
      expect(find.text('K.O.'), findsOneWidget);
      expect(find.bySemanticsLabel('게임 나가기'), findsNothing);
      final result = await showResult(tester);
      expect(result.end, GameEnd.ko);
      expect(result.roundLength, const Duration(seconds: 24));
      expect(result.form!.roundLength, const Duration(seconds: 24));
      expect(repository.savedFeedback.single.$1, 'r' * 32);
      // Mine as sent (the bear), so 기록보관소 shows it later (A11).
      expect(result.form!.characterId, 'bear');
      expect(repository.savedFeedback.single.$2.characterId, 'bear');
      expect((await reports.list()).single.characterId, 'bear');
      // Whose battle it was, for the comparisons on a shared phone (A10).
      expect(result.form!.accountId, auth.account!.id);
      expect((await reports.list()).single.accountId, auth.account!.id);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the opponent\'s KO blow plays as the ending blow; the '
        'server\'s report after it does not start it over', (tester) async {
      await open(tester);
      await play(tester);
      session.opponentScore = 100;
      session.opponentReps = 6;
      session.opponentLastScore = const GameRepScore(
        grade: GameGrade.good,
        combo: 1,
        fever: false,
        points: 10,
      );
      session.notifyListeners();
      await wait(tester, 200);
      expect(frame(tester).me.pose, BattlePose.hit);
      expect(frame(tester).zoom, greaterThan(1));
      await wait(tester, 500);
      final flying = frame(tester).me.footY;
      session.phase = OnlinePhase.finished;
      session.result = _result('ko', outcome: 'loss');
      session.notifyListeners();
      await wait(tester, 50);
      // Still flying from where it was, not back on the bar.
      expect(frame(tester).me.footY, lessThan(flying));
      await wait(tester, 800);
      expect(find.text('K.O.'), findsOneWidget);
      final result = await showResult(tester);
      expect(result.outcome, MatchOutcome.lose);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the opponent leaving: they vanish, the band says so, and so '
        'does the result', (tester) async {
      await open(tester);
      session.rules = battleRules;
      await finishRound(tester, _result('forfeit'));
      await wait(tester, 600);
      expect(find.text('상대가 나가서 이겼어요'), findsOneWidget);
      expect(frame(tester).opponent.opacity, 0);
      final result = await showResult(tester);
      expect(result.departure, BattleDeparture.opponentLeft);
      expect(result.outcome, MatchOutcome.win);
      // No form report: the user had no counted rep (2026-11-29).
      expect(result.form, isNull);
      expect(await reports.list(), isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (reason, outcome) in [
      ('forfeit', 'win'),
      ('disconnect_timeout', 'loss'),
    ]) {
      testWidgets('$reason ($outcome) after my counted rep keeps the form '
          'report, with the time played, and sends it, so the result has the '
          'talk and the detailed report (2026-11-29)', (tester) async {
        final judge = FakeRepJudge();
        await open(tester, judge: judge);
        await play(tester);
        judge.closeRep();
        await pose(tester);
        expect(counter.state.validReps, 1);
        session.phase = OnlinePhase.finished;
        session.result = {
          ..._result(reason, outcome: outcome),
          'ended_at_ms': session.startAtMs! + 12300,
        };
        session.notifyListeners();
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
        final report = (await reports.list()).single;
        expect(report.roundLength, const Duration(seconds: 13));
        expect(report.reps.where((rep) => rep.valid), hasLength(1));
        expect(repository.savedFeedback.single.$2, same(report));
        await wait(tester, 600);
        final result = await showResult(tester);
        expect(result.form, same(report));
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('a forfeit after only rejected reps keeps no form report '
        '(2026-11-29)', (tester) async {
      final judge = FakeRepJudge();
      await open(tester, judge: judge);
      await play(tester);
      judge.closeRep(reason: RejectReason.insufficientDepth);
      await pose(tester);
      expect(counter.state.validReps, 0);
      session.phase = OnlinePhase.finished;
      session.result = {
        ..._result('forfeit'),
        'ended_at_ms': session.startAtMs! + 12300,
      };
      session.notifyListeners();
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(await reports.list(), isEmpty);
      expect(repository.savedFeedback, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('my connection lost too long: I vanish and lose', (
      tester,
    ) async {
      await open(tester);
      session.rules = battleRules;
      await finishRound(tester, _result('disconnect_timeout', outcome: 'loss'));
      await wait(tester, 600);
      expect(find.text('연결이 끊겨서 졌어요'), findsOneWidget);
      final result = await showResult(tester);
      expect(result.departure, BattleDeparture.myConnectionLost);
      expect(result.outcome, MatchOutcome.lose);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('back does nothing while the ending plays, then opens the '
        'result like 결과 보기', (tester) async {
      await open(tester);
      session.rules = battleRules;
      await finishRound(tester, _result('time_up'));
      await tester.binding.handlePopRoute();
      await wait(tester, 300);
      expect(find.byType(OnlineBattleScreen), findsOneWidget);
      expect(find.text('게임에서 나갈까요?'), findsNothing);
      expect(results, isEmpty);
      await wait(tester, 2000);
      await tester.binding.handlePopRoute();
      await wait(tester, 400);
      expect(results, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the result opens once, however often it is asked for', (
      tester,
    ) async {
      await open(tester);
      session.rules = battleRules;
      await finishRound(tester, _result('time_up'));
      await wait(tester, 2400);
      // Asked twice at once, as a double tap or a tap and back would.
      final show = tester
          .widget<BattleArena>(find.byType(BattleArena))
          .onShowResult!;
      show();
      show();
      await wait(tester, 1000);
      expect(results, hasLength(1));
      expect(replacements.names, [GymRatsApp.resultRoute]);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (what, phase, extra, title, message) in [
      (
        'cancelled',
        OnlinePhase.cancelled,
        <String, dynamic>{'reason': 'player_left_before_start'},
        '경기 취소',
        '상대가 경기에서 나가 취소됐어요.',
      ),
      (
        'void by a server restart',
        OnlinePhase.voided,
        <String, dynamic>{'reason': 'server_restarted'},
        '경기를 확인할 수 없어요',
        '서버가 다시 시작되어 이 경기는 기록되지 않았어요.',
      ),
      (
        'void',
        OnlinePhase.voided,
        <String, dynamic>{'reason': 'both_disconnected'},
        '경기 무효',
        '두 사람의 연결이 모두 끊겨 이 경기는 무효가 됐어요.',
      ),
    ]) {
      testWidgets('a battle that ended without a result ($what) says so and '
          'goes home', (tester) async {
        await open(tester);
        await play(tester);
        session.phase = phase;
        session.result = extra;
        session.notifyListeners();
        await tester.pump();
        expect(find.byType(BattleArena), findsNothing);
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(results, isEmpty);
        await tester.tap(find.text('홈으로 돌아가기'));
        await tester.pump();
        await wait(tester, 1000);
        expect(find.text('로비'), findsOneWidget);
        expect(find.byType(OnlineBattleScreen), findsNothing);
      });
    }

    testWidgets('a connection error says the session\'s words', (tester) async {
      await open(tester);
      session.phase = OnlinePhase.failed;
      session.error = '연결을 복구하지 못했어요. 임의의 승패는 기록하지 않습니다.';
      session.notifyListeners();
      await tester.pump();
      expect(find.text('연결 오류'), findsOneWidget);
      expect(find.text(session.error!), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the form report', () {
    // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
    testWidgets('a failed feedback upload still gives the result its report', (
      tester,
    ) async {
      await open(tester);
      repository.feedbackSaveError = Exception('offline');
      await finishRound(tester, {
        ..._result('time_up'),
        'ended_at_ms': 1792400000000,
      });
      expect(await reports.list(), hasLength(1));
      final result = await showResult(tester);
      expect(result.form, isNotNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a result without a result id uploads nothing', (tester) async {
      await open(tester);
      await finishRound(tester, {
        'reason': 'time_up',
        'ended_at_ms': 1792400000000,
      });
      expect(await reports.list(), hasLength(1));
      expect(repository.savedFeedback, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a squat result saves and carries a squat form report', (
      tester,
    ) async {
      await open(tester, exercise: ExerciseType.squat);
      await finishRound(tester, {
        ..._result('time_up'),
        'ended_at_ms': 1792400000000,
      });
      final report = (await reports.list()).single;
      expect(report.exercise, ExerciseType.squat);
      expect(repository.savedFeedback.single.$2, same(report));
      final result = await showResult(tester);
      expect(result.form?.exercise, ExerciseType.squat);
      expect(result.matchup.exercise, ExerciseType.squat);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a completed online round saves its report once and sends it '
        'under the server\'s result id', (tester) async {
      await open(tester);
      await finishRound(tester, {
        ..._result('time_up'),
        'ended_at_ms': 1792400000000,
      });
      session.notifyListeners();
      await tester.pump();
      expect(await reports.list(), hasLength(1));
      final report = (await reports.list()).single;
      expect(repository.savedFeedback, hasLength(1));
      expect(repository.savedFeedback.single.$1, 'r' * 32);
      expect(repository.savedFeedback.single.$2, same(report));
      expect(repository.saved, isEmpty);
      expect(report.roundLength, const Duration(seconds: 30));
      expect(report.opponentName, '상대사용자');
      expect(report.samples, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  });

  // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
  group('auto ready', () {
    testWidgets('a ready pose sends ready by itself after 3 seconds', (
      tester,
    ) async {
      await open(tester);
      await pose(tester);
      expect(cueOf(tester)!.message, contains('초 후 자동으로 준비해요'));
      await wait(tester, 2900);
      expect(session.readyRequests, isEmpty);
      await wait(tester, 200);
      expect(session.readyRequests, [true]);
      await tester.pump();
      showsCue(tester, '상대를', '기다려요', '상대 준비를 기다리는 중…');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('losing the pose within 3 seconds cancels; it starts over', (
      tester,
    ) async {
      await open(tester);
      await pose(tester);
      await wait(tester, 2000);
      await pose(tester, found: false);
      // With the person check on, losing the pose may pause tracking, and
      // then no cue shows at all (A9 with S2).
      expect(cueOf(tester)?.message ?? '', isNot(contains('초 후 자동으로 준비해요')));
      await wait(tester, 2000);
      expect(session.readyRequests, isEmpty);
      // Ready again: a full new 3 seconds.
      await pose(tester);
      if (counter.enablePersonGuard) {
        expect(find.text('확인 후 계속'), findsOneWidget);
        await tester.tap(find.text('확인 후 계속'));
        await pose(tester);
      }
      await wait(tester, 2000);
      expect(session.readyRequests, isEmpty);
      await wait(tester, 1100);
      expect(session.readyRequests, [true]);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (name, exercise) in const [
      ('push-up', ExerciseType.pushUp),
      ('squat', ExerciseType.squat),
    ]) {
      testWidgets('$name: no 준비 / 준비 취소 button (team decision '
          '2026-11-15); the pose held, ready goes once by itself; losing '
          'the pose takes it back, and holding it again sends it again', (
        tester,
      ) async {
        await open(tester, exercise: exercise);

        /// Holds the setup pose for [ms], a fresh frame every half second
        /// (a squat's silhouette check wants fresh frames).
        Future<void> hold(int ms) async {
          for (var left = ms; left > 0; left -= 500) {
            estimator.frames.add(setupPose());
            camera.emit();
            await tester.pump();
            await tester.pump(Duration(milliseconds: left < 500 ? left : 500));
          }
        }

        void noButton() {
          expect(find.text('준비'), findsNothing);
          expect(find.text('준비 취소'), findsNothing);
        }

        noButton();
        await hold(2500);
        expect(cueOf(tester)!.message, contains('초 후 자동으로 준비해요'));
        expect(session.readyRequests, isEmpty);
        noButton();
        await hold(1000);
        expect(session.readyRequests, [true]);
        await tester.pump();
        showsCue(tester, '상대를', '기다려요', '상대 준비를 기다리는 중…');
        noButton();
        // Held on, ready is not sent again.
        await hold(4000);
        expect(session.readyRequests, [true]);
        await pose(tester, found: false);
        expect(session.readyRequests, [true, false]);
        expect(cueOf(tester), isNot(const SetupHintShort.waitingForOpponent()));
        noButton();
        await hold(2500);
        expect(session.readyRequests, [true, false]);
        await hold(1000);
        expect(session.readyRequests, [true, false, true]);
        noButton();
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('a push-up wrist outside the silhouette prevents readiness', (
      tester,
    ) async {
      await open(tester);
      final outside = setupPose(rightWristX: .32);
      expect(
        SetupChecker(exercise: ExerciseType.pushUp).update(outside).reason,
        SetupReason.ready,
      );
      await pose(tester, landmarks: outside);
      await wait(tester, 3500);
      expect(session.readyRequests, isEmpty);
      showsCue(tester, '실루엣에', '맞춰요', SetupHintShort.silhouetteMessage);
      await pose(tester);
      await wait(tester, 2000);
      await pose(tester, landmarks: outside);
      await pose(tester);
      await wait(tester, 2800);
      expect(session.readyRequests, isEmpty);
      await wait(tester, 300);
      expect(session.readyRequests, [true]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('online needs a fresh aligned frame even after 3 seconds', (
      tester,
    ) async {
      await open(tester);
      await pose(tester);
      await wait(tester, 2600);
      // The deadline goes by, but no fresh pose arrives to confirm it.
      await tester.pump(const Duration(milliseconds: 450));
      expect(session.readyRequests, isEmpty);
      await tester.pump(const Duration(milliseconds: 400));
      await pose(tester);
      await wait(tester, 2900);
      expect(session.readyRequests, isEmpty);
      await wait(tester, 200);
      expect(session.readyRequests, [true]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('one detector failure resets the online hold', (tester) async {
      await open(tester);
      await pose(tester);
      await wait(tester, 2600);
      estimator.frames.add(null);
      camera.emit();
      await tester.pump();
      expect(cueOf(tester)!.message, isNot(contains('초 후 자동으로 준비해요')));
      await wait(tester, 600);
      expect(session.readyRequests, isEmpty);
      await wait(tester, 2500);
      expect(session.readyRequests, [true]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('leaving the silhouette takes back unconfirmed readiness', (
      tester,
    ) async {
      await open(tester);
      session.confirmReady = false;
      await pose(tester);
      await wait(tester, 3100);
      expect(session.readyRequests, [true]);
      await pose(tester, landmarks: setupPose(rightWristX: .32));
      expect(session.readyRequests, [true, false]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a slow confirmation does not send ready again', (
      tester,
    ) async {
      await open(tester);
      session.confirmReady = false;
      await pose(tester);
      await wait(tester, 3100);
      expect(session.readyRequests, [true]);
      // More frames while the confirmation is on its way.
      for (var i = 0; i < 5; i++) {
        await pose(tester);
        await wait(tester, 1000);
      }
      expect(session.readyRequests, [true]);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets(
    'squat online readiness requires aligned fresh frames for 3 seconds',
    (tester) async {
      await open(tester, exercise: ExerciseType.squat);
      final good = standingFrame(showHips: true);
      final outside = standingFrame(
        showHips: true,
        move: {BodyLandmark.nose: (100, 150)},
      );
      Future<void> send(PoseFrame frame) async {
        estimator.frames.add(
          PoseFrame(
            imageWidth: frame.imageWidth,
            imageHeight: frame.imageHeight,
            keypoints: frame.keypoints,
          ),
        );
        camera.emit();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 10));
      }

      await send(outside);
      await tester.pump(const Duration(seconds: 1));
      expect(session.readyRequests, isEmpty);
      await send(good);
      expect(
        tester
            .widget<StandingSilhouetteGuide>(
              find.byType(StandingSilhouetteGuide),
            )
            .ready,
        isTrue,
      );
      expect(find.text('준비'), findsNothing);
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        await send(good);
      }
      await send(outside);
      expect(
        tester
            .widget<StandingSilhouetteGuide>(
              find.byType(StandingSilhouetteGuide),
            )
            .ready,
        isFalse,
      );
      await send(good);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        await send(good);
      }
      expect(session.readyRequests, isEmpty);
      await tester.pump(const Duration(milliseconds: 500));
      expect(session.readyRequests, isEmpty);
      await send(good);
      expect(session.readyRequests, [true]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('stalled squat video cancels online automatic readiness', (
    tester,
  ) async {
    await open(tester, exercise: ExerciseType.squat);
    estimator.frames.add(standingFrame(showHips: true));
    camera.emit();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(
      tester
          .widget<StandingSilhouetteGuide>(find.byType(StandingSilhouetteGuide))
          .ready,
      isFalse,
    );
    await tester.pump(const Duration(seconds: 3));
    expect(session.readyRequests, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'online squat readiness does not reuse a stale frame after reconnecting',
    (tester) async {
      await open(tester, exercise: ExerciseType.squat);
      estimator.frames.add(standingFrame(showHips: true));
      camera.emit();
      await tester.pump();
      expect(
        tester
            .widget<StandingSilhouetteGuide>(
              find.byType(StandingSilhouetteGuide),
            )
            .ready,
        isTrue,
      );
      session.connected = false;
      session.notifyListeners();
      await tester.pump(const Duration(milliseconds: 800));
      expect(
        tester
            .widget<StandingSilhouetteGuide>(
              find.byType(StandingSilhouetteGuide),
            )
            .ready,
        isFalse,
      );
      session.connected = true;
      session.notifyListeners();
      await tester.pump(const Duration(milliseconds: 3100));
      expect(session.readyRequests, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('online squat checks alignment while disconnected', (
    tester,
  ) async {
    await open(tester, exercise: ExerciseType.squat);
    session.connected = false;
    session.notifyListeners();
    final good = standingFrame(showHips: true);
    final shifted = PoseFrame(
      imageWidth: good.imageWidth,
      imageHeight: good.imageHeight,
      keypoints: {
        for (final e in good.keypoints.entries)
          e.key: Keypoint(
            landmark: e.key,
            x: e.value.x + 200,
            y: e.value.y,
            likelihood: e.value.likelihood,
          ),
      },
    );
    estimator.frames.add(shifted);
    camera.emit();
    await tester.pump();
    session.connected = true;
    session.notifyListeners();
    await tester.pump();
    expect(
      tester
          .widget<StandingSilhouetteGuide>(find.byType(StandingSilhouetteGuide))
          .ready,
      isFalse,
    );
    expect(session.readyRequests, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  group('sound hooks, as on the bot screen', () {
    testWidgets("onCue hears the stage's moments: 3, 2, 1 and GO!", (
      tester,
    ) async {
      final cues = <BattleStageCue>[];
      void hear(BattleStageCue cue) => cues.add(cue);
      await open(tester, onCue: hear);
      expect(tester.widget<BattleArena>(find.byType(BattleArena)).onCue, hear);
      await pose(tester);
      session.scheduleStart(inMs: 3000);
      await wait(tester, 3400);
      expect(
        cues.map((cue) => (cue.kind, cue.number)).toList(),
        containsAllInOrder([
          (BattleCueKind.countdown, 3),
          (BattleCueKind.countdown, 2),
          (BattleCueKind.countdown, 1),
          (BattleCueKind.go, null),
        ]),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('onSetup hears the setup while the pose is checked, with the '
        "time to the server's start once it is set, and nothing after it", (
      tester,
    ) async {
      final heard = <(SetupReason, bool, Duration?)>[];
      await open(
        tester,
        onSetup: (status, startIn) =>
            heard.add((status.reason, status.isReady, startIn)),
      );
      await pose(tester, found: false);
      expect(heard.last, (SetupReason.noPerson, false, null));
      await pose(tester);
      expect(heard.last, (SetupReason.ready, true, null));

      // Both ready: the server sets the start 5 s ahead.
      session.scheduleStart(inMs: 5000);
      await tester.pump();
      final (reason, ready, startIn) = heard.last;
      expect((reason, ready), (SetupReason.ready, true));
      expect(startIn!.inMilliseconds, inInclusiveRange(4900, 5000));
      // It follows the server's start, as the stage's countdown does.
      session.startAtMs = session.serverNow + 2500;
      session.notifyListeners();
      await pose(tester);
      expect(heard.last.$3!.inMilliseconds, inInclusiveRange(2400, 2500));

      // The start passes on the phone's clock while the server still says
      // scheduled: the round is on, and the setup is over.
      final before = heard.length;
      session.startAtMs = session.serverNow - 1;
      session.endAtMs = session.startAtMs! + session.durationMs;
      session.notifyListeners();
      await tester.pump();
      await pose(tester);
      expect(session.phase, OnlinePhase.scheduled);
      expect(heard.length, before);

      await play(tester);
      final count = heard.length;
      await pose(tester);
      await pose(tester, found: false);
      expect(heard.length, count);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('onSetup keeps counting to the start when the pose is lost '
        'once the server has set it, and is quiet once the battle ended', (
      tester,
    ) async {
      final heard = <(SetupReason, Duration?)>[];
      await open(
        tester,
        onSetup: (status, startIn) => heard.add((status.reason, startIn)),
      );
      await pose(tester);
      session.scheduleStart(inMs: 5000);
      await tester.pump();
      await pose(tester, found: false);
      final (reason, startIn) = heard.last;
      expect(reason, SetupReason.noPerson);
      expect(startIn, isNotNull);

      session.phase = OnlinePhase.cancelled;
      session.notifyListeners();
      await tester.pump();
      final count = heard.length;
      await pose(tester);
      session.notifyListeners();
      await tester.pump();
      expect(heard.length, count);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('onSetup is quiet while the camera is not running', (
      tester,
    ) async {
      final heard = <SetupStatus>[];
      await open(tester, onSetup: (status, _) => heard.add(status));
      await pose(tester);
      expect(heard, isNotEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final count = heard.length;
      session.notifyListeners();
      await tester.pump();
      expect(heard.length, count);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the goal (A11 spec 5)', () {
    Finder chip() => find.byType(BattleGoalChip);

    testWidgets('read once for the account and the session\'s exercise: '
        'hidden while setting up, then my reps fill it, and the one that '
        'reaches it brings 미션 성공! after its bands, once', (tester) async {
      final store = MemoryGoalStore()
        ..goals[(1, ExerciseType.pushUp)] = _goal(GoalKind.reps, 2);
      final auth = await _signedIn();
      addTearDown(auth.dispose);
      final judge = DepthRepJudge();
      await open(tester, judge: judge, goals: store, auth: auth);
      expect(
        stage(tester).goal,
        const GoalProgress(kind: GoalKind.reps, target: 2, value: 0),
      );
      expect(chip(), findsNothing);
      await play(tester);
      expect(find.text('미션 0/2'), findsOneWidget);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('미션 1/2'), findsOneWidget);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('미션 2/2'), findsOneWidget);
      expect(find.text('EXCELLENT'), findsOneWidget);
      expect(find.text('미션 성공!'), findsNothing);
      await wait(tester, 1400);
      expect(find.text('미션 성공!'), findsOneWidget);
      await wait(tester, 1800);
      expect(find.text('미션 성공!'), findsNothing);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 2000);
      expect(find.text('미션 성공!'), findsNothing);
      expect(find.text('미션 3/2'), findsOneWidget);
      expect(store.goals.values.single, _goal(GoalKind.reps, 2));
      await tester.pumpWidget(const SizedBox());
    });

    Color chipGround(WidgetTester tester) => tester
        .widget<ColoredBox>(
          find.descendant(of: chip(), matching: find.byType(ColoredBox)).first,
        )
        .color;

    testWidgets('a maxRejects goal is white in the round and red once a '
        'rejection is past it', (tester) async {
      final store = MemoryGoalStore()
        ..goals[(1, ExerciseType.pushUp)] = _goal(GoalKind.maxRejects, 0);
      final auth = await _signedIn();
      addTearDown(auth.dispose);
      final judge = DepthRepJudge();
      await open(tester, judge: judge, goals: store, auth: auth);
      await play(tester);
      expect(find.text('무효 0/0'), findsOneWidget);
      expect(chipGround(tester), AppColors.card);
      judge.closeRep(reason: RejectReason.insufficientDepth);
      await pose(tester);
      await wait(tester, 2000);
      expect(find.text('무효 1/0'), findsOneWidget);
      expect(chipGround(tester), AppColors.danger);
      expect(find.text('미션 성공!'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a maxRejects goal kept to the end: the check and all lime '
        'once the server ends the round', (tester) async {
      final store = MemoryGoalStore()
        ..goals[(1, ExerciseType.pushUp)] = _goal(GoalKind.maxRejects, 1);
      final auth = await _signedIn();
      addTearDown(auth.dispose);
      await open(tester, goals: store, auth: auth);
      await finishRound(tester, _result('time_up'));
      await wait(tester, 600);
      expect(stage(tester).phase, BattleStagePhase.ended);
      expect(stage(tester).goal!.reached, isTrue);
      expect(
        find.descendant(of: chip(), matching: find.byIcon(Icons.check_rounded)),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('without the store nothing changes: no chip', (tester) async {
      await open(tester);
      await play(tester);
      expect(stage(tester).goal, isNull);
      expect(chip(), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a combo goal counts by the game\'s rule: a rejection '
        'breaks it', (tester) async {
      final store = MemoryGoalStore()
        ..goals[(1, ExerciseType.pushUp)] = _goal(GoalKind.combo, 3);
      final auth = await _signedIn();
      addTearDown(auth.dispose);
      final judge = DepthRepJudge();
      await open(tester, judge: judge, goals: store, auth: auth);
      await play(tester);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 100);
      expect(find.text('콤보 2/3'), findsOneWidget);
      judge.closeRep(reason: RejectReason.insufficientDepth);
      await pose(tester);
      judge.closeRep(maxDepth: 1.9);
      await pose(tester);
      await wait(tester, 100);
      // The longest so far stays 2.
      expect(find.text('콤보 2/3'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
