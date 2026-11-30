import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../shared/battle_protocol.dart';
import '../../models/character_rig.dart';
import '../../models/exercise_type.dart';
import '../../models/battle_rules.dart';
import '../../models/game_score.dart';
import '../../models/pose_frame.dart';
import '../../models/rep_event.dart';
import '../game/player_game_score.dart';
import '../game/rep_grade.dart';
import '../pose/rep_judge.dart';
import 'pose_wire.dart';

enum OnlinePhase {
  idle,
  connecting,
  queued,
  preparing,
  scheduled,
  playing,
  awaitingResult,
  finished,
  cancelled,
  voided,
  failed,
}

class OnlinePlayer {
  const OnlinePlayer(this.id, this.name, this.character);
  final String id, name;

  /// The character the stage draws for this player: the one they sent in
  /// `avatar_id` when a person may pick it, or else the default (`mouse`):
  /// nothing sent, an older app's avatar id, `bot` or an unknown id.
  final String character;

  factory OnlinePlayer.fromJson(dynamic raw) {
    final p = object(raw), id = p['player_id'], name = p['display_name'];
    if (id is! String || name is! String) invalid();
    final sent = p['avatar_id'];
    return OnlinePlayer(
      id,
      name,
      CharacterRig.standard.selectableOrDefault(sent is String ? sent : null),
    );
  }
}

/// One socket survives lobby → camera preparation → battle → result.
/// Only explicit joint coordinates, the character id, verdicts and control
/// data leave.
class OnlineBattleSession extends ChangeNotifier {
  OnlineBattleSession({
    required this.endpoint,
    required this.accessToken,
    this.character = CharacterRig.defaultId,
    this.exercise = ExerciseType.pushUp,
    this.allowInsecureLoopback = false,
    this.friendId,
  });
  final Uri endpoint;
  final String accessToken;

  /// The user's character id, sent in `queue.join`'s `avatar_id` (W3).
  final String character;

  /// What an older server, which knows only the avatar ids, gets instead
  /// once it refuses [character] with `INVALID_AVATAR`.
  static const legacyAvatarId = 'avatar_01';

  /// Whether the server refused [character], so every join of this
  /// session (a reconnect too) sends [legacyAvatarId].
  bool _sentLegacyAvatar = false;
  final ExerciseType exercise;
  final bool allowInsecureLoopback;

  /// The friend's player id for a friend battle (P9), sent in `queue.join`'s
  /// `friend_id`: the server then pairs this player only with that friend.
  /// Null searches the main match. Set before [connect].
  String? friendId;

  /// Far above any real score; a larger number on the wire is invalid.
  static const _maxGameScore = 1 << 30;
  final _clock = Stopwatch()..start();
  final _nonce = Random.secure().nextInt(0x7fffffff).toRadixString(16);
  final _pending = <int, Map<String, dynamic>>{};
  WebSocket? _socket;
  Timer? _timer, _retry;
  bool _disposed = false, _joining = false;
  int _generation = 0,
      _request = 0,
      _frameSeq = 0,
      _repSeq = 0,
      _lastPoseSeq = 0,
      _retries = 0;
  int _serverAnchor = DateTime.now().millisecondsSinceEpoch,
      _localAnchor = 0,
      _bestRtt = 1 << 30,
      _lastReceived = 0,
      _lastPoseSent = -1000,
      _poseAt = -1000,
      _remotePoseAt = -1000;
  PoseFrame? _latestPose;
  OnlinePhase phase = OnlinePhase.idle;
  String? playerId, matchId, queueId, error;
  OnlinePlayer? opponent;
  int durationMs = 30000;
  int? startAtMs, endAtMs;
  int myReps = 0, myInvalidReps = 0, opponentReps = 0;

  /// The opponent's reps that earned nothing, as the server reported them.
  int opponentMisses = 0;

  /// The game's numbers, from the server. Null with an older server, which
  /// has no game: the reps then decide and no grade may be sent.
  BattleRules? rules;

  /// Game scores as the server accepted them, the same on both phones.
  int myScore = 0, opponentScore = 0;

  /// What each side's latest scoring rep earned; null before the first. The
  /// user's shows at once from [_myPreview]; the server's answer then decides.
  GameRepScore? myLastScore, opponentLastScore;

  /// The user's combo as the phone counts it, by the code and the time the
  /// server scores with, so the two normally agree.
  PlayerGameScore? _myPreview;
  bool connected = false, opponentConnected = true;
  bool authenticationRejected = false;

  /// The error when the same account connected elsewhere (close code 4001).
  static const sameAccountError = '같은 계정이 다른 연결에서 사용 중이에요.';
  Set<String> readyPlayers = {};

  /// Players whose setup camera is on, as the server reported them
  /// (`match.setup_state`, P12).
  Set<String> setupPlayers = {};

  /// When the server cancels the match unless both are ready: set once both
  /// setups are open; null before, and with an older server.
  int? setupDeadlineMs;

  /// Each player's setup time left as of [setupAtMs] (server time), and
  /// whose time runs (2026-11-29: a ready player's time stops). Empty from
  /// an older server.
  Map<String, int> setupLeftMs = {};
  Set<String> setupRunning = {};
  int? setupAtMs;

  /// The `match.setup` request sent, so the server's answer to it is known.
  String? _setupRequest;

  /// What the server was last told about the user's pose (`match.setup_ok`,
  /// green or not); null before anything was sent.
  bool? _setupOkSent;

  /// The `match.setup_ok` requests sent, so their answers are known.
  final _setupOkRequests = <String>{};

  /// An older server does not know `match.setup_ok`: it is not sent again.
  bool _setupOkUnsupported = false;

  /// Errors to `match.setup` after which it is not sent again.
  /// How long after a turned-down `match.setup` it may be sent again; the
  /// camera reports the open setup on every frame.
  static const setupRetryMs = 1000;
  int _setupRetryAt = 0;

  static const _setupAnswersToKeep = {
    'UNKNOWN_TYPE',
    'INVALID_STATE',
    'MATCH_NOT_FOUND',
  };
  PoseFrame? opponentFrame;
  Map<String, dynamic>? result;
  int get serverNow =>
      _serverAnchor + _clock.elapsedMilliseconds - _localAnchor;
  int get elapsedMs =>
      startAtMs == null ? 0 : (serverNow - startAtMs!).clamp(0, durationMs);

  /// Stops counting when the server ends the match, which a KO does early.
  int get remainingMs => endAtMs == null
      ? durationMs
      : (endAtMs! - ((result?['ended_at_ms'] as int?) ?? serverNow)).clamp(
          0,
          durationMs,
        );
  int get countdownSeconds => startAtMs == null
      ? 0
      : ((startAtMs! - serverNow) / 1000).ceil().clamp(0, 60);
  bool get terminal => {
    OnlinePhase.finished,
    OnlinePhase.cancelled,
    OnlinePhase.voided,
    OnlinePhase.failed,
  }.contains(phase);
  bool get roundRunning =>
      startAtMs != null &&
      serverNow >= startAtMs! &&
      remainingMs > 0 &&
      !terminal;
  bool get canReady => connected && phase == OnlinePhase.preparing;

  /// Whole seconds left of the user's own setup time while preparing; it
  /// stands still while the user is ready. Null when it is not counting
  /// (one setup not open yet, or after it). From an older server, the one
  /// deadline for both.
  int? get setupSecondsLeft => _setupSecondsOf(playerId);

  /// The opponent's setup time left in whole seconds, as [setupSecondsLeft]
  /// is the user's: while the user is ready, the match ends when it runs out.
  int? get opponentSetupSecondsLeft => _setupSecondsOf(opponent?.id);

  int? _setupSecondsOf(String? id) {
    if (phase != OnlinePhase.preparing) return null;
    final left = setupLeftMs[id];
    final at = setupAtMs;
    if (left != null && at != null) {
      final now = setupRunning.contains(id) ? left - (serverNow - at) : left;
      return (now / 1000).ceil().clamp(0, 60);
    }
    final deadline = setupDeadlineMs;
    if (deadline == null) return null;
    return ((deadline - serverNow) / 1000).ceil().clamp(0, 60);
  }

  /// The user's setup time stands still: they are ready (green).
  bool get setupPaused =>
      setupLeftMs.containsKey(playerId) && !setupRunning.contains(playerId);

  /// Cancelled because the setup time ran out: nobody won or lost.
  bool get setupTimedOut =>
      phase == OnlinePhase.cancelled &&
      result?['reason'] == battleSetupTimeoutReason;

  /// The user's share of the health bar, from 0 to 1.
  double get myBarShare => rules?.barShare(myScore - opponentScore) ?? .5;

  /// Whether the user is about to lose.
  bool get inDanger => rules?.inDanger(myScore - opponentScore) ?? false;

  /// Whether the round is in fever time.
  bool get fever => rules?.isFever(Duration(milliseconds: elapsedMs)) ?? false;

  // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
  /// The battle server lost this battle (restart, protocol §8): it ended
  /// void with no result, or the server no longer knows it.
  bool get matchUnconfirmed => serverRestarted || matchNotFound;

  /// Ended void because the battle server restarted.
  bool get serverRestarted =>
      phase == OnlinePhase.voided && result?['reason'] == 'server_restarted';

  /// The battle server no longer knows this battle (restart or expired).
  bool get matchNotFound => phase == OnlinePhase.failed && _matchNotFound;
  bool _matchNotFound = false;
  String? get outcome {
    if (result?['players'] is! List) return null;
    for (final p in result!['players'] as List) {
      if (p['player_id'] == playerId) return p['outcome'] as String?;
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  String _rid() => '$_nonce-${++_request}';

  /// Asks for a match with [avatarId] in `avatar_id`.
  void _join(String avatarId) => _send(
    _message('queue.join', {
      'exercise': exercise == ExerciseType.squat ? 'squat' : 'push_up',
      'avatar_id': avatarId,
      'friend_id': ?friendId,
      // P10: the main match takes a simulated opponent after the wait.
      if (friendId == null) 'accept_virtual': true,
    }),
  );

  Map<String, dynamic> _message(
    String type,
    Map<String, dynamic> payload, {
    String? requestId,
  }) => {
    'v': 1,
    'type': type,
    if (type != 'pose.frame') 'request_id': requestId ?? _rid(),
    if (matchId != null) 'match_id': matchId,
    'payload': payload,
  };
  void _send(Map<String, dynamic> message) {
    if (connected && _socket?.readyState == WebSocket.open) {
      _socket!.add(jsonEncode(message));
    }
  }

  Future<void> connect() async {
    if (_disposed || _joining || terminal) return;
    final loopback = {'127.0.0.1', 'localhost', '::1'}.contains(endpoint.host);
    if (endpoint.path != '/ws/v1/battle' ||
        endpoint.hasQuery ||
        endpoint.userInfo.isNotEmpty ||
        (endpoint.scheme != 'wss' &&
            !(endpoint.scheme == 'ws' &&
                allowInsecureLoopback &&
                !kReleaseMode &&
                loopback)) ||
        accessToken.trim().isEmpty) {
      error = '안전한 온라인 서버 주소와 로그인 토큰이 필요해요.';
      phase = OnlinePhase.failed;
      _notify();
      return;
    }
    _joining = true;
    final generation = ++_generation;
    if (matchId == null) phase = OnlinePhase.connecting;
    _notify();
    try {
      final socket = await WebSocket.connect(
        endpoint.toString(),
        headers: {HttpHeaders.authorizationHeader: 'Bearer $accessToken'},
        compression: CompressionOptions.compressionOff,
        maxPayloadLength: 16384,
      ).timeout(const Duration(seconds: 8));
      if (_disposed || generation != _generation) {
        await socket.close();
        return;
      }
      _socket = socket;
      connected = true;
      _lastReceived = _clock.elapsedMilliseconds;
      socket.pingInterval = const Duration(seconds: 5);
      socket.listen(
        (data) => _receive(data, generation),
        onDone: () => _lost(generation),
        onError: (_) => _lost(generation),
      );
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => _tick(),
      );
    } catch (error) {
      if (!_disposed && generation == _generation) {
        if (error is WebSocketException && error.httpStatusCode == 401) {
          authenticationRejected = true;
          phase = OnlinePhase.failed;
          this.error = '로그인이 만료됐어요. 다시 로그인해주세요.';
          _retry?.cancel();
        } else if (matchId == null) {
          phase = OnlinePhase.failed;
          this.error = '서버에 연결하지 못했어요. 로그인·인터넷 연결·서버 실행 상태를 확인해주세요.';
        } else {
          _scheduleReconnect();
        }
        _notify();
      }
    } finally {
      _joining = false;
    }
  }

  void _receive(dynamic raw, int generation) {
    if (_disposed || generation != _generation) return;
    try {
      if (raw is! String || utf8.encode(raw).length > 16384) invalid();
      final m = object(jsonDecode(raw));
      if (m['v'] != 1) invalid();
      final p = object(m['payload']), type = m['type'];
      _lastReceived = _clock.elapsedMilliseconds;
      if (type == 'session.welcome') {
        playerId = m['payload']['player_id'] as String;
        matchId ??= p['active_match_id'] as String?;
        _serverAnchor = (m['server_time_ms'] as num).toInt();
        _localAnchor = _clock.elapsedMilliseconds;
        _bestRtt = 1 << 30;
        _retries = 0;
        for (var i = 0; i < 3; i++) {
          _send(
            _message('clock.sync', {
              'client_sent_ms': _clock.elapsedMilliseconds,
            }),
          );
        }
        if (matchId != null) {
          _send(_message('match.resume', {}));
        } else {
          _join(_sentLegacyAvatar ? legacyAvatarId : character);
        }
      } else if (type == 'clock.synced') {
        final sent = integer(p['client_sent_ms'], 0, 0x1fffffffffffff),
            rtt = _clock.elapsedMilliseconds - sent;
        if (rtt < _bestRtt) {
          _bestRtt = rtt;
          _serverAnchor = (p['server_sent_ms'] as num).toInt() + rtt ~/ 2;
          _localAnchor = _clock.elapsedMilliseconds;
        }
      } else if (type == 'queue.joined') {
        queueId = p['queue_id'] as String;
        if (matchId == null) phase = OnlinePhase.queued;
      } else if (type == 'queue.cancelled') {
        phase = OnlinePhase.cancelled;
      } else if (type == 'match.found') {
        matchId = m['match_id'] as String;
        _matchNotFound = false;
        durationMs = integer(p['duration_ms'], 1, 60000);
        _readPlayers(p['players']);
        phase = OnlinePhase.preparing;
        _readRules(p);
      } else if (m['match_id'] == matchId && matchId != null) {
        switch (type) {
          case 'match.ready_state':
            readyPlayers = (p['ready_player_ids'] as List)
                .cast<String>()
                .toSet();
          case 'match.setup_state':
            _readSetup(p);
          case 'match.start':
            startAtMs = (p['start_at_ms'] as num).toInt();
            endAtMs = (p['end_at_ms'] as num).toInt();
            phase = OnlinePhase.scheduled;
          case 'pose.frame':
            if (p['player_id'] != opponent?.id) return;
            final wire = Map<String, dynamic>.from(p)..remove('player_id');
            final seq = integer(wire['frame_seq'], 1, 0x7fffffff);
            if (seq <= _lastPoseSeq) return;
            final frame = decodeBattlePose(wire, durationMs: durationMs);
            opponentFrame = frame.hasPerson ? frame : null;
            _lastPoseSeq = seq;
            _remotePoseAt = _clock.elapsedMilliseconds;
          case 'rep.accepted':
            myReps = max(myReps, integer(p['valid_reps'], 0, 10000));
            myInvalidReps = max(
              myInvalidReps,
              integer(p['invalid_reps'], 0, 10000),
            );
            final seq = integer(p['rep_seq'], 1, 10000);
            if (rules != null) {
              myScore = max(myScore, _gameScore(p));
              // Only the latest rep's first answer can change the words: a
              // rep sent again is no longer pending when its second one comes.
              if (_pending[seq]?['payload'] case final Map<String, dynamic> rep
                  when seq == _repSeq) {
                final answer = _repScore(rep, p), shown = myLastScore;
                // The same numbers keep the same object: no second popup.
                if (answer != null &&
                    (answer.points != shown?.points ||
                        answer.combo != shown?.combo)) {
                  myLastScore = answer;
                }
              }
            }
            _pending.removeWhere((key, _) => key <= seq);
          case 'rep.updated':
            if (p['player_id'] == opponent?.id) {
              opponentReps = integer(p['valid_reps'], 0, 10000);
              if (p['valid'] == false && (p['points'] ?? 0) == 0) {
                opponentMisses++;
              }
              if (rules != null) {
                opponentScore = _gameScore(p);
                opponentLastScore = _repScore(p, p) ?? opponentLastScore;
              }
            }
          case 'match.connection_state':
            if (p['player_id'] == opponent?.id) {
              opponentConnected = p['state'] == 'reconnected';
              if (!opponentConnected) opponentFrame = null;
            }
          case 'match.snapshot':
            _snapshot(p);
          case 'match.finished':
            result = p;
            _readFinalScores(p);
            phase = OnlinePhase.finished;
            _pending.clear();
          case 'match.cancelled':
            result = p;
            phase = OnlinePhase.cancelled;
          case 'match.void':
            result = p;
            phase = OnlinePhase.voided;
        }
      }
      if (type == 'error') {
        final code = p['code'];
        if (_setupOkRequests.remove(m['request_id'])) {
          // An older server without it: the time stops at ready, as
          // before. Anything else (the match ended, too many requests):
          // the next change sends it again.
          if (code == 'UNKNOWN_TYPE') {
            _setupOkUnsupported = true;
          } else {
            _setupOkSent = null;
          }
        } else if (_setupRequest != null && m['request_id'] == _setupRequest) {
          // An older server, which has no setup time, or a match that ended
          // meanwhile: nothing to tell. Anything else (too many requests):
          // the next setupOpened sends it again.
          if (!_setupAnswersToKeep.contains(code)) {
            _setupRequest = null;
            _setupRetryAt = _clock.elapsedMilliseconds + setupRetryMs;
          }
        } else if (code == 'REP_OUT_OF_ORDER') {
          for (final message in _pending.values) {
            _send(message);
          }
        } else if (code == 'INVALID_STATE' &&
            (phase == OnlinePhase.awaitingResult || terminal)) {
        } else if (code == 'QUEUE_NOT_FOUND' && matchId != null) {
          _send(_message('match.leave', {'reason': 'user_exit'}));
        } else if (code == 'RATE_LIMITED') {
        } else if (code == 'INVALID_AVATAR' &&
            matchId == null &&
            !_sentLegacyAvatar) {
          // An older server that knows only the avatar ids: join once more
          // as one of them. The opponent then sees the default character.
          _sentLegacyAvatar = true;
          _join(legacyAvatarId);
        } else {
          error = '온라인 요청 오류: $code';
          if (code == 'MATCH_NOT_FOUND' || matchId == null) {
            _matchNotFound = code == 'MATCH_NOT_FOUND';
            phase = OnlinePhase.failed;
          }
        }
      }
      _notify();
    } catch (_) {
      error = '잘못된 서버 데이터를 무시했어요.';
      _notify();
    }
  }

  void _readPlayers(dynamic value) {
    if (value is! List || value.length != 2) invalid();
    final players = value.map(OnlinePlayer.fromJson).toList();
    if (players.where((p) => p.id == playerId).length != 1) invalid();
    opponent = players.firstWhere((p) => p.id != playerId);
  }

  /// The game's numbers in a match message; an older server sends none.
  void _readRules(Map<String, dynamic> p) {
    if (p['fever_start_ms'] == null) return;
    rules = BattleRules(
      feverStart: Duration(
        milliseconds: integer(p['fever_start_ms'], 0, 60000),
      ),
      koLead: integer(p['ko_lead'], 1, _maxGameScore),
      // An older server does not announce Average, and refuses a rejected rep
      // that has a grade, so Average stays off with it.
      kneeAverageEnabled: p['knee_average'] == true,
      averagePoints: p['average_points'] == null
          ? 0
          : integer(p['average_points'], 0, _maxGameScore),
    );
  }

  int _gameScore(Map<String, dynamic> p) =>
      integer(p['game_score'], 0, _maxGameScore);

  /// What a rep earned, from what was [submitted] and the server's [answer]
  /// to it. Null for a rejected rep that earned nothing.
  GameRepScore? _repScore(
    Map<String, dynamic> submitted,
    Map<String, dynamic> answer,
  ) {
    final grade = submitted['valid'] == true
        ? (submitted['grade'] == GameGrade.excellent.name
              ? GameGrade.excellent
              : GameGrade.good)
        : (submitted['grade'] == GameGrade.average.name
              ? GameGrade.average
              : null);
    if (grade == null) return null;
    return GameRepScore(
      grade: grade,
      combo: integer(answer['combo'], 0, 10000),
      fever: rules!.isFever(
        Duration(milliseconds: integer(submitted['elapsed_ms'], 0, 60000)),
      ),
      points: integer(answer['points'], 0, _maxGameScore),
    );
  }

  void _readFinalScores(Map<String, dynamic> p) {
    for (final player in p['players'] as List) {
      if (player['player_id'] == playerId) {
        myReps = integer(player['valid_reps'], 0, 10000);
        myInvalidReps = integer(player['invalid_reps'], 0, 10000);
        if (rules != null) myScore = _gameScore(player as Map<String, dynamic>);
      } else {
        opponentReps = integer(player['valid_reps'], 0, 10000);
        if (rules != null) {
          opponentScore = _gameScore(player as Map<String, dynamic>);
        }
      }
    }
  }

  void _snapshot(Map<String, dynamic> p) {
    _readPlayers(p['players']);
    _readRules(p);
    durationMs = integer(p['duration_ms'], 1, 60000);
    startAtMs = p['start_at_ms'] as int?;
    endAtMs = p['end_at_ms'] as int?;
    readyPlayers = (p['ready_player_ids'] as List).cast<String>().toSet();
    _readSetup(p);
    // The server has not got the user's open setup (lost with the old
    // connection): the next setupOpened sends it again.
    if (!setupPlayers.contains(playerId)) _setupRequest = null;
    final scores = object(p['scores']),
        mine = object(scores[playerId]),
        other = object(scores[opponent!.id]);
    myReps = integer(mine['valid_reps'], 0, 10000);
    myInvalidReps = integer(mine['invalid_reps'], 0, 10000);
    opponentReps = integer(other['valid_reps'], 0, 10000);
    if (rules != null) {
      myScore = _gameScore(mine);
      opponentScore = _gameScore(other);
    }
    final accepted = integer(mine['last_rep_seq'], 0, 10000);
    _frameSeq = max(
      _frameSeq,
      integer(mine['last_pose_seq'] ?? 0, 0, 0x7fffffff),
    );
    _repSeq = max(_repSeq, accepted);
    _pending.removeWhere((seq, _) => seq <= accepted);
    opponentConnected = !(p['disconnected_player_ids'] as List).contains(
      opponent!.id,
    );
    phase = switch (p['status']) {
      'preparing' => OnlinePhase.preparing,
      'scheduled' => OnlinePhase.scheduled,
      'playing' => OnlinePhase.playing,
      'finished' => OnlinePhase.finished,
      'cancelled' => OnlinePhase.cancelled,
      'void' => OnlinePhase.voided,
      _ => OnlinePhase.failed,
    };
    if (p['result'] is Map) {
      result = object(p['result']);
      if (phase == OnlinePhase.finished) {
        _readFinalScores(result!);
      }
    }
    if (!terminal) {
      for (final message in _pending.values) {
        _send(message);
      }
    }
  }

  /// The setup's numbers in a server message; an older server sends none.
  void _readSetup(Map<String, dynamic> p) {
    if (p['setup_player_ids'] case final List ids) {
      setupPlayers = ids.cast<String>().toSet();
    }
    final deadline = p['setup_deadline_ms'];
    setupDeadlineMs = deadline == null
        ? null
        : integer(deadline, 0, 0x1fffffffffffff);
    if (p['setup_left_ms'] case final Map left) {
      setupLeftMs = {
        for (final MapEntry(:key, :value) in left.entries)
          key as String: integer(value, 0, 3600000),
      };
      setupRunning = switch (p['setup_running_ids']) {
        final List ids => ids.cast<String>().toSet(),
        _ => {},
      };
      setupAtMs = switch (p['setup_at_ms']) {
        final int at => at,
        _ => serverNow,
      };
    }
  }

  /// Tells the server the setup camera is on, once per match: the setup
  /// time counts from both. Sent again only when the server has not got it
  /// (a snapshot without the user, after a lost connection).
  void setupOpened() {
    if (!canReady || setupPlayers.contains(playerId)) return;
    if (_setupRequest != null) return;
    if (_clock.elapsedMilliseconds < _setupRetryAt) return;
    _setupRequest = _rid();
    _send(_message('match.setup', {}, requestId: _setupRequest));
  }

  void ready(bool value) {
    if (canReady) _send(_message('match.ready', {'ready': value}));
  }

  /// Tells the server whether the user's pose is seen right (green), so
  /// their setup time stops from that moment, before the hold that sends
  /// [ready] (2026-11-29). Sent only when it changes.
  void setupOk(bool ok) {
    if (!canReady || _setupOkUnsupported || _setupOkSent == ok) return;
    _setupOkSent = ok;
    final request = _rid();
    _setupOkRequests.add(request);
    _send(_message('match.setup_ok', {'ok': ok}, requestId: request));
  }

  void publishPose(PoseFrame? frame) {
    if (!identical(frame, _latestPose)) {
      _latestPose = frame;
      _poseAt = _clock.elapsedMilliseconds;
    }
  }

  /// Sends a judged rep. [passDepth] is its judge's, for the rep's grade; a
  /// caller with no judge gets the push-up judge's.
  void submitRep(RepEvent rep, {double? passDepth}) {
    if (!roundRunning) return;
    final reason = switch (rep.reason) {
      RejectReason.insufficientDepth => 'insufficient_depth',
      RejectReason.incompleteExtension => 'incomplete_extension',
      RejectReason.shouldersNotLevel => 'shoulders_not_level',
      RejectReason.tooFast => 'too_fast',
      RejectReason.kneesDown => 'knees_down',
      RejectReason.armsStraight => 'arms_straight',
      RejectReason.bellyDown => 'belly_down',
      RejectReason.notFloorPushUp => 'not_floor_push_up',
      RejectReason.phoneMoved => 'phone_moved',
      RejectReason.shallowSquat => 'shallow_squat',
      RejectReason.standUpFully => 'stand_up_fully',
      null => null,
    };
    final grade = rules?.gradeOf(
      rep,
      passDepth: passDepth ?? const RepJudgeConfig().bottomDepth,
    );
    final elapsed = elapsedMs;
    final seq = ++_repSeq,
        message = _message('rep.submit', {
          'rep_seq': seq,
          'elapsed_ms': elapsed,
          'valid': rep.valid,
          'reason': rep.valid ? null : reason,
          'grade': ?grade?.name,
        }, requestId: '$_nonce-rep-$seq');
    _pending[seq] = message;
    _send(message);
    if (rules case final rules?) {
      final preview = _myPreview ??= PlayerGameScore(rules);
      myLastScore =
          preview.addRep(
            grade,
            Duration(milliseconds: elapsed),
            kneePushup: rep.reason == RejectReason.kneesDown,
          ) ??
          myLastScore;
      _notify();
    }
  }

  void _tick() {
    if (_disposed) return;
    final local = _clock.elapsedMilliseconds;
    if (!terminal && startAtMs != null && serverNow >= startAtMs!) {
      phase = remainingMs == 0
          ? OnlinePhase.awaitingResult
          : OnlinePhase.playing;
    }
    if (opponentFrame != null && local - _remotePoseAt > 500) {
      opponentFrame = null;
    }
    if (connected && local - _lastReceived > 15000) {
      _lost(_generation);
    }
    if (connected && roundRunning && local - _lastPoseSent >= 100) {
      _lastPoseSent = local;
      final frame = local - _poseAt <= 500 ? _latestPose : null;
      try {
        _send(
          _message(
            'pose.frame',
            encodeBattlePose(
              frame,
              sequence: ++_frameSeq,
              elapsedMs: elapsedMs,
            ),
          ),
        );
      } on BattleProtocolError {
        /* Drop malformed detector data, never queue it. */
      }
    }
    // A pong/clock reply refreshes the receive watchdog, even when no pose exists.
    if (connected && local % 5000 < 100) _send(_message('session.ping', {}));
    _notify();
  }

  void _lost(int generation) {
    if (_disposed || generation != _generation || !connected) return;
    connected = false;
    opponentFrame = null;
    final old = _socket;
    _socket = null;
    ++_generation;
    if (old?.closeCode == 4001) {
      phase = OnlinePhase.failed;
      error = sameAccountError;
    } else if (!terminal) {
      _scheduleReconnect();
    }
    unawaited(old?.close());
    _notify();
  }

  void _scheduleReconnect() {
    if (_disposed || terminal || _retry?.isActive == true) return;
    if (++_retries > 10) {
      phase = OnlinePhase.failed;
      error = '연결을 복구하지 못했어요. 임의의 승패는 기록하지 않습니다.';
      return;
    }
    _retry = Timer(
      Duration(seconds: min(_retries, 3)),
      () => unawaited(connect()),
    );
  }

  Future<void> leave() async {
    if (connected && !terminal) {
      if (matchId != null) {
        _send(_message('match.leave', {'reason': 'user_exit'}));
      } else if (queueId != null) {
        _send(_message('queue.cancel', {'queue_id': queueId}));
      }
    }
    phase = OnlinePhase.cancelled;
    _retry?.cancel();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _timer?.cancel();
    _retry?.cancel();
    unawaited(_socket?.close());
    super.dispose();
  }
}
