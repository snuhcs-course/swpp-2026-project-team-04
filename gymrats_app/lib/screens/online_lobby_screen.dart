import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/server_config.dart';
import '../models/battle_rules.dart';
import '../models/character_rig.dart';
import '../models/exercise_type.dart';
import '../models/matchup.dart';
import '../services/telemetry/telemetry_service.dart';
import '../services/auth/auth_repository.dart';
import '../services/friends/friend_repository.dart';
import '../services/user/user_repository.dart';
import '../services/online/online_battle_session.dart';
import '../theme/app_theme.dart';
import '../widgets/battle_ended_view.dart';
import '../widgets/battle_stage_model.dart';
import '../widgets/character_figure.dart';
import '../widgets/exit_dialog.dart';
import '../widgets/friend_invite_parts.dart';
import '../widgets/friend_wait_view.dart';
import '../widgets/grid_background.dart';
import '../viewmodels/friends_viewmodel.dart';
import '../viewmodels/rep_counter_viewmodel.dart';
import 'battle_screen.dart' show BattleSetupListener;
import 'matching_screen.dart';
import 'online_battle_screen.dart';
import 'online_synthetic_battle_screen.dart';
import 'versus_screen.dart';

typedef OnlineSessionFactory = OnlineBattleSession Function(
  Uri endpoint,
  String accessToken,
  String character,
);

/// Uses the existing signed-in account, with no second login or token editor.
class OnlineLobbyScreen extends StatefulWidget {
  const OnlineLobbyScreen({
    super.key,
    required this.auth,
    this.exercise = ExerciseType.pushUp,
    this.createSession,
    this.onAuthenticationFailed,
    this.createCounter,
    this.myCharacter = CharacterRig.defaultId,
    this.autoJoin = true,
    this.userRepository,
    this.onCue,
    this.onSetup,
    this.friendBattle,
    this.friends,
    this.invitePollEvery = const Duration(seconds: 2),
    this.now,
  });
  final AuthRepository auth;

  /// A battle with this friend only (P9); null searches the main match.
  /// The waiting room then sends or holds the invite through [friends],
  /// and shows the friend battle's own wait ([FriendWaitView], A11).
  final FriendBattle? friendBattle;
  final FriendRepository? friends;

  /// How often a friend battle's waiting room reads the invite.
  final Duration invitePollEvery;

  /// The clock the invite's time left is counted on; the device's when
  /// null (tests set one).
  final DateTime Function()? now;
  final ExerciseType exercise;
  final OnlineSessionFactory? createSession;
  final Future<void> Function()? onAuthenticationFailed;
  final RepCounterViewModel Function()? createCounter;

  /// The user's character id, sent to the server for the opponent's stage
  /// (W3).
  final String myCharacter;
  final bool autoJoin;

  /// What an ended search says (2026-11-29): the same words for the same
  /// end as the battle's cancel, never the server's code or its address.
  static const searchClosed = '매칭이 종료됐어요. 다시 상대를 찾아주세요.';
  static const connectionLost = '서버와 연결이 끊겼어요. 인터넷 연결을 확인하고 다시 시도해주세요.';

  /// The ended search's title: 로그인이 필요해요 for the lobby's own [error]
  /// (no login, or an expired one), 연결 오류 when the connection failed it,
  /// else 매칭 종료.
  static String searchEndedTitle(OnlineBattleSession? session, String? error) =>
      error != null
      ? '로그인이 필요해요'
      : session?.phase == OnlinePhase.failed
      ? '연결 오류'
      : '매칭 종료';

  /// Why the search ended, in the user's words: the lobby's own [error]
  /// (a login to make or renew, a friend who did not come), a refused or
  /// doubled login, or a lost connection; else that it closed.
  static String searchEndedMessage(
    OnlineBattleSession? session,
    String? error,
  ) {
    if (error != null) return error;
    if (session == null || session.phase != OnlinePhase.failed) {
      return searchClosed;
    }
    if (session.authenticationRejected) return '로그인이 만료됐어요. 다시 로그인해주세요.';
    if (session.error == OnlineBattleSession.sameAccountError) {
      return OnlineBattleSession.sameAccountError;
    }
    return connectionLost;
  }

  // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
  /// Where the battle's form feedback is uploaded; null keeps it on the
  /// phone only.
  final UserRepository? userRepository;

  /// Passed on to the battle it opens ([OnlineBattleScreen.onCue] and
  /// [OnlineBattleScreen.onSetup]), so sound hooks in where the app builds
  /// this lobby, without changing it.
  final ValueChanged<BattleStageCue>? onCue;
  final BattleSetupListener? onSetup;

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen>
    with SingleTickerProviderStateMixin {
  /// The server cancels a match whose players are not ready within 60 s of
  /// `match.found` (protocol §5, `ready_deadline_ms`). The safety warning
  /// takes at most this much of that time.
  static const _warningAutoClose = Duration(seconds: 5);

  /// A6: how long the VS screen counts down before the pose setup opens.
  static const _autoSetupIn = Duration(seconds: 3);

  OnlineBattleSession? _session;

  /// The friend battle's invite while waiting for the friend (P9).
  FriendInviteWaitViewModel? _wait;

  /// How the last friend wait ended (A11): kept after [_wait] goes, for
  /// the ended waiting room's band and title.
  FriendWaitEnd? _friendEnd;
  StreamSubscription<void>? _expiry;
  bool _opened = false;
  bool _authFailureHandled = false;
  String? _error;
  late final AnimationController _radar;
  Timer? _elapsedTimer;
  final _searchClock = Stopwatch();
  bool _askingToLeave = false;

  /// P17: the current search as P6's matching_started/matching_finished,
  /// from the queue's answer to the join until found, cancelled, timed out
  /// (a friend who did not come) or failed.
  MatchingTelemetry? _matching;

  @override
  void initState() {
    super.initState();
    _radar = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _searchClock.isRunning) setState(() {});
    });
    _expiry = widget.auth.sessionExpired.listen((_) {
      if (!mounted) return;
      _matching?.failed();
      _release();
      setState(() => _error = '로그인이 만료됐어요. 다시 로그인해주세요.');
    });
    // Searching from the first frame. What connecting says before its first
    // wait is read by that first build; what comes after reaches _changed.
    final session = widget.autoJoin ? _start() : null;
    if (session != null) {
      unawaited(session.connect());
      session.addListener(_changed);
      _follow(session);
    }
  }

  /// Makes the session that searches with [OnlineLobbyScreen.myCharacter],
  /// without connecting it or listening to it; null when there is no login
  /// to search with.
  OnlineBattleSession? _start() {
    final login = widget.auth.session;
    if (login == null || login.token.isEmpty) {
      _error = '먼저 로그인해주세요.';
      return null;
    }
    final endpoint = Uri.parse(gymratsBattleUrl);
    final friendId = widget.friendBattle?.friend.id.toString();
    final session =
        widget.createSession?.call(endpoint, login.token, widget.myCharacter) ??
        OnlineBattleSession(
          endpoint: endpoint,
          accessToken: login.token,
          character: widget.myCharacter,
          exercise: widget.exercise,
        );
    session.friendId = friendId;
    _session = session;
    _error = null;
    _startWait();
    _searchClock
      ..reset()
      ..start();
    _radar.repeat();
    return session;
  }

  /// A friend battle sends (or holds) its invite as the search starts.
  /// Inviting again after a wait ended sends a new one.
  void _startWait() {
    final battle = widget.friendBattle, friends = widget.friends;
    if (battle == null || friends == null) return;
    _friendEnd = null;
    final wait = FriendInviteWaitViewModel(
      repository: friends,
      battle: battle,
      // The same character the battle sends as `avatar_id` (A11 spec 7).
      character: widget.myCharacter,
      pollEvery: widget.invitePollEvery,
      now: widget.now,
    )..addListener(_waitChanged);
    _wait = wait;
    unawaited(wait.start());
  }

  /// The friend cannot come: stop searching and say why.
  void _waitChanged() {
    final wait = _wait, session = _session;
    final why = wait?.ended;
    if (!mounted || why == null || session?.opponent != null) return;
    _matching?.inviteEnded(wait?.invite?.status);
    // Before the wait goes with the search: how it ended.
    final end = wait?.endedBy ?? FriendWaitEnd.other;
    _release();
    setState(() {
      _error = why;
      _friendEnd = end;
    });
  }

  /// Stops [_wait]; [leaving] takes its invite back too.
  void _dropWait({required bool leaving}) {
    final wait = _wait;
    _wait = null;
    if (wait == null) return;
    wait.removeListener(_waitChanged);
    if (leaving) {
      unawaited(wait.leave());
    } else {
      // Paired, and now the waiting room closes: the battle is over.
      unawaited(wait.finished());
    }
    // Not while it may be telling its listeners.
    scheduleMicrotask(wait.dispose);
  }

  Future<void> _join() async {
    if (_session != null) return;
    final session = _start()?..addListener(_changed);
    setState(() {});
    await session?.connect();
  }

  void _changed() {
    if (!mounted || _session == null) return;
    _follow(_session!);
    setState(() {});
  }

  /// Acts on what [session] says now: a refused login signs out, and a
  /// found opponent or an ended search stops the radar and its clock.
  void _follow(OnlineBattleSession session) {
    _followMatching(session);
    if (session.authenticationRejected && !_authFailureHandled) {
      _authFailureHandled = true;
      if (widget.onAuthenticationFailed case final signOut?) {
        unawaited(signOut());
      }
    }
    if (session.opponent != null || session.terminal) {
      _radar.stop();
      _searchClock.stop();
    }
    // Paired with the friend: the invite has done its work (one still open,
    // when both invited each other at once, is taken back). A search that
    // ended without them can no longer pair: take the invite back, so the
    // friend is not left waiting for it.
    if (session.opponent != null) {
      unawaited(_wait?.paired());
    } else if (session.terminal) {
      _dropWait(leaving: true);
    }
  }

  /// The search's telemetry, made at the session's first news.
  void _followMatching(OnlineBattleSession session) {
    if (_matching == null) {
      Telemetry? telemetry;
      try {
        telemetry = context.read<Telemetry>();
      } on ProviderNotFoundException {
        telemetry = null;
      }
      _matching = MatchingTelemetry(
        telemetry,
        exercise: widget.exercise,
        friend: widget.friendBattle != null,
      );
    }
    _matching!.follow(session);
  }

  Future<void> _openBattle(OnlineBattleSession session) async {
    if (_opened || session.terminal || !identical(session, _session)) return;
    _opened = true;
    final again = await Navigator.push<Object?>(
      context,
      MaterialPageRoute<Object?>(
        builder: (_) => syntheticOnlineEnabled
            ? OnlineSyntheticBattleScreen(session: session)
            : OnlineBattleScreen(
                session: session,
                createCounter: widget.createCounter,
                userRepository: widget.userRepository,
                playerName: widget.auth.session?.account.nickname ?? '나',
                onCue: widget.onCue,
                onSetup: widget.onSetup,
                // A friend battle needs a new invite instead (P9).
                offerRematch: widget.friendBattle == null,
              ),
      ),
    );
    if (!mounted) return;
    // 다시 매칭 after a cancel (P12): this lobby searches again, with a
    // new session, instead of closing.
    if (again == true) {
      _release();
      final next = _start()?..addListener(_changed);
      setState(() {});
      await next?.connect();
      return;
    }
    // The lobby is still underneath the setup/battle route. Close it too,
    // rather than exposing the old manual-entry screen after leaving a match.
    // The battle may have handed over to the result screen, which then sits
    // on top: only the lobby's own route goes.
    _release();
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      Navigator.pop(context);
    } else {
      Navigator.removeRoute(context, route);
    }
  }

  Future<void> _cancelSearch() async {
    _release();
    if (!mounted) return;
    setState(() {});
    if (Navigator.of(context).canPop()) Navigator.pop(context);
  }

  Future<void> _askToLeave() async {
    if (_askingToLeave) return;
    _askingToLeave = true;
    final leave = await confirmExit(context, const ExitDialog.matching());
    _askingToLeave = false;
    if (mounted && leave) await _cancelSearch();
  }

  void _release() {
    // Still searching: the user stopped it (cancel, back, 다시 신청).
    _matching?.stopped();
    _matching = null;
    // Before the session goes: a friend still waiting learns it.
    _dropWait(leaving: _session?.opponent == null);
    _radar.stop();
    _searchClock.stop();
    final session = _session;
    _session = null;
    session?.removeListener(_changed);
    if (session != null) {
      unawaited(session.leave());
      session.dispose();
    }
    _opened = false;
    _authFailureHandled = false;
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    unawaited(_expiry?.cancel());
    _release();
    _radar.dispose();
    super.dispose();
  }

  /// A friend battle's waiting room (A11 spec 5) instead of the radar:
  /// while I wait for the friend's accept (or, invited, to be paired), and
  /// once the wait is over. The seconds come from my invite's `expires_at`
  /// ([FriendInviteWaitViewModel.secondsLeft]), redrawn by the search's
  /// one-second tick. The back pill does what 매칭 취소 did; going back while
  /// waiting asks first, as before.
  Widget _friendWait(
    FriendBattle battle,
    OnlineBattleSession? session, {
    required bool busy,
  }) {
    final login = widget.auth.session;
    final accepted = battle.accepted;
    final state = busy
        ? (battle.inviting ? FriendWaitState.waiting : FriendWaitState.joining)
        : switch (_friendEnd) {
            FriendWaitEnd.declined => FriendWaitState.declined,
            FriendWaitEnd.expired => FriendWaitState.expired,
            FriendWaitEnd.other || null => FriendWaitState.closed,
          };
    final page = Scaffold(
      body: GridBackground(
        child: SafeArea(
          child: FriendWaitView(
            state: state,
            friendName: battle.friend.nickname,
            myName: login?.account.nickname ?? '나',
            myCharacter: widget.myCharacter,
            friendCharacter: accepted == null
                ? null
                : friendInviteCharacter(accepted),
            exercise: widget.exercise,
            duration: session == null
                ? battleDuration
                : Duration(milliseconds: session.durationMs),
            secondsLeft: _wait?.secondsLeft ?? BattleInvite.ttl.inSeconds,
            closedTitle: _error ?? session?.error ?? '매칭이 종료됐어요. 다시 상대를 찾아주세요.',
            onBack: () => unawaited(_cancelSearch()),
            onToList: () => unawaited(_cancelSearch()),
            // An invite I accepted cannot be sent again from here.
            onRetry: battle.inviting && login != null
                ? () {
                    if (_session != null) _release();
                    unawaited(_join());
                  }
                : null,
          ),
        ),
      ),
    );
    if (!busy) return page;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_askToLeave());
      },
      child: page,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session, login = widget.auth.session;
    final busy = session != null && !session.terminal;
    if (busy && session.opponent != null) {
      return VersusScreen(
        matchup: Matchup(
          exercise: widget.exercise,
          playerName: login?.account.nickname ?? '나',
          opponent: Opponent(name: session.opponent!.name, isBot: false),
        ),
        // As the battle draws them: mine as sent, theirs as the server
        // passed it on.
        characters: BattleCharacters(
          me: session.character,
          opponent: session.opponent!.character,
        ),
        duration: Duration(milliseconds: session.durationMs),
        onStartSetup: () => _openBattle(session),
        onLeave: _cancelSearch,
        warningAutoClose: _warningAutoClose,
        // A6: the setup opens by itself after a short countdown.
        autoSetupIn: _autoSetupIn,
      );
    }
    final friendBattle = widget.friendBattle;
    if (friendBattle != null &&
        (busy || _friendEnd != null || _error != null || session != null)) {
      return _friendWait(friendBattle, session, busy: busy);
    }
    if (busy) {
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_askToLeave());
        },
        child: Scaffold(
          body: GridBackground(
            child: SafeArea(
              // The main match only: a friend battle waits in its own room
              // (_friendWait, A11).
              child: BattleSearchView(
                exercise: widget.exercise,
                title: '실시간 상대를 찾는 중',
                duration: Duration(milliseconds: session.durationMs),
                searchArea: BattleSearchRadar(
                  animation: _radar,
                  elapsed: _searchClock.elapsed,
                  playerName: login?.account.nickname,
                ),
                onCancel: () => unawaited(_cancelSearch()),
              ),
            ),
          ),
        ),
      );
    }
    // A search that ended (the server lost, the login refused, the match
    // gone before the battle) looks like the battle's cancel: one sentence,
    // 다시 매칭 and 홈으로 돌아가기 (2026-11-29).
    if (session?.terminal == true || _error != null) {
      return BattleEndedView(
        title: OnlineLobbyScreen.searchEndedTitle(session, _error),
        message: OnlineLobbyScreen.searchEndedMessage(session, _error),
        onHome: () => unawaited(_cancelSearch()),
        onRematch: login == null
            ? null
            : () {
                if (_session != null) _release();
                unawaited(_join());
              },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('실시간 배틀')),
      body: GridBackground(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Palette B: text is ink; lime only fills.
            Text(
              'LIVE BATTLE',
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: 16),
            Text(
              login == null
                  ? '로그인이 필요해요.'
                  : '${login.account.nickname} 계정으로 참가합니다.',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              '상대 카메라 영상 대신 상대의 캐릭터만 표시해요. 관절 좌표·캐릭터 종류·판정만 전송하고 영상과 음성은 전송하지 않습니다.',
            ),
            const SizedBox(height: 24),
            Text('캐릭터 · ${CharacterRig.standard.art(widget.myCharacter).name}'),
            const Text('캐릭터는 게임 시작의 캐릭터 줄에서 바꿀 수 있어요.'),
            const SizedBox(height: 24),
            // Ink words on an amber band (palette B: amber only fills).
            if (_error ?? session?.error case final text?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DecoratedBox(
                  decoration: AppHighlight.band(AppColors.warning),
                  child: Padding(
                    padding: AppHighlight.bandPadding,
                    child: Text(
                      text,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: AppColors.ink),
                    ),
                  ),
                ),
              ),
            if (session?.terminal == true && session?.error == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('매칭이 종료됐어요. 다시 상대를 찾아주세요.'),
              ),
            // An invite I accepted cannot be sent again from here.
            if (widget.friendBattle?.inviting ?? true)
              FilledButton(
                onPressed: login == null
                    ? null
                    : () {
                        if (_session != null) _release();
                        unawaited(_join());
                      },
                child: Text(switch (widget.friendBattle) {
                  null => '온라인 상대 찾기',
                  final battle => '${battle.friend.nickname}님에게 다시 신청',
                }),
              ),
            const SizedBox(height: 20),
            const Text(
              '고정 팀 서버 · HTTPS/WSS 암호화 연결\n두 기기는 서로 다른 계정으로 로그인해주세요.',
              style: TextStyle(fontSize: 12),
            ),
            if (syntheticOnlineEnabled)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('에뮬레이터 개발 모드: 매칭 후 가상 자세를 전송합니다. 실제 운동 기록이 아닙니다.'),
              ),
          ],
        ),
      ),
    );
  }
}
