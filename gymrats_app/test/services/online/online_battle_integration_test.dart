import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/character_rig.dart';
import 'package:gymrats_app/models/pose_frame.dart';
import 'package:gymrats_app/models/rep_event.dart';
import 'package:gymrats_app/services/online/online_battle_session.dart';
import 'package:gymrats_app/services/online/pose_wire.dart';

// Sibling standalone server is intentionally exercised through real sockets.
// ignore: avoid_relative_lib_imports
import '../../../../server/lib/battle_server.dart';
// ignore: avoid_relative_lib_imports
import '../../../../server/lib/result_store.dart';

// The same library the server imports: by package: it would be another type.
// ignore: avoid_relative_lib_imports
import '../../../lib/models/battle_rules.dart';

import 'package:gymrats_app/shared/battle_protocol.dart';

Future<void> until(bool Function() condition) async {
  final clock = Stopwatch()..start();
  while (!condition()) {
    if (clock.elapsedMilliseconds > 5000) {
      throw TimeoutException('state not reached');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

class Wire {
  static int nextConnection = 0;
  final prefix = 'wire-${nextConnection++}';
  Wire(this.socket) {
    socket.listen(
      (raw) => events.add(
        Map<String, dynamic>.from(jsonDecode(raw as String) as Map),
      ),
    );
  }
  final WebSocket socket;
  final events = <Map<String, dynamic>>[];
  int cursor = 0, sequence = 0;
  String? match;
  static Future<Wire> open(BattleServer server, String token) async {
    final wire = Wire(
      await WebSocket.connect(
        'ws://127.0.0.1:${server.port}/ws/v1/battle',
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
    await wire.next('session.welcome');
    return wire;
  }

  Map<String, dynamic> send(
    String type,
    Map<String, dynamic> payload, {
    String? rid,
  }) {
    final message = {
      'v': 1,
      'type': type,
      if (type != 'pose.frame') 'request_id': rid ?? '$prefix-r${++sequence}',
      if (match != null) 'match_id': match,
      'payload': payload,
    };
    socket.add(jsonEncode(message));
    return message;
  }

  Future<Map<String, dynamic>> next(String type) async {
    int index() => events.indexWhere((e) => e['type'] == type, cursor);
    try {
      await until(() => index() >= 0);
    } catch (_) {
      throw StateError(
        'Waiting for $type; received ${events.map((e) => e['type']).toList()}',
      );
    }
    final found = index();
    cursor = found + 1;
    return events[found];
  }

  Future<void> close() => socket.close();
}

class _FailedWriteSocket extends Fake implements WebSocket {
  _FailedWriteSocket(this.error);

  final Object error;
  int writes = 0;

  @override
  int get readyState => WebSocket.open;

  @override
  void add(dynamic data) {
    writes++;
    throw error;
  }
}

void main() {
  test('a failed socket write drops only that frame without retrying', () {
    for (final error in [
      StateError('StreamSink is closed'),
      const SocketException('Connection closed'),
    ]) {
      final socket = _FailedWriteSocket(error);
      sendBattleFrame(socket, {'type': 'session.pong'});
      expect(socket.writes, 1);
    }
  });

  test('production battle server defaults to thirty seconds', () async {
    final s = BattleServer(authenticate: (_) => null);
    expect(s.durationMs, 30000);
    await s.close();
  });
  Future<BattleServer> server({
    int duration = 1500,
    int reconnect = 300,
    int ready = 1000,
    BattleRules rules = battleRules,
  }) async {
    final s = BattleServer(
      authenticate: (token) => switch (token) {
        'alpha' => const BattleIdentity('a', 'Alpha'),
        'beta' => const BattleIdentity('b', 'Beta'),
        'third' => const BattleIdentity('c', 'Third'),
        'fourth' => const BattleIdentity('d', 'Fourth'),
        _ => null,
      },
      durationMs: duration,
      countdownMs: 80,
      readyTimeoutMs: ready,
      reconnectMs: reconnect,
      rules: rules,
    );
    await s.start();
    addTearDown(s.close);
    return s;
  }

  test(
    'rejected login token stops connection without retrying as another user',
    () async {
      final s = await server();
      final session = OnlineBattleSession(
        endpoint: Uri.parse('ws://127.0.0.1:${s.port}/ws/v1/battle'),
        accessToken: 'invalid-token',
        character: 'mouse',
        allowInsecureLoopback: true,
      );
      addTearDown(session.dispose);
      await session.connect();
      expect(session.authenticationRejected, isTrue);
      expect(session.phase, OnlinePhase.failed);
      expect(session.connected, isFalse);
      expect(session.playerId, isNull);
    },
  );

  Future<(Wire, Wire)> paired(
    BattleServer s, {
    String first = 'alpha',
    String second = 'beta',
  }) async {
    final a = await Wire.open(s, first), b = await Wire.open(s, second);
    addTearDown(a.close);
    addTearDown(b.close);
    a.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'avatar_02'});
    b.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'avatar_04'});
    final found = await a.next('match.found');
    await b.next('match.found');
    a.match = b.match = found['match_id'] as String;
    return (a, b);
  }

  Future<void> ready(Wire a, Wire b) async {
    a.send('match.ready', {'ready': true});
    b.send('match.ready', {'ready': true});
    final x = await a.next('match.start'), y = await b.next('match.start');
    expect(x['payload'], y['payload']);
    await Future<void>.delayed(const Duration(milliseconds: 110));
  }

  Future<void> joinQueue(Wire wire) async {
    wire.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'avatar_01'});
    await wire.next('queue.joined');
  }

  List<String> rosterIds(Map<String, dynamic> found) =>
      (found['payload']['players'] as List)
          .map((p) => p['player_id'] as String)
          .toList();

  group('the game on the server', () {
    Map<String, dynamic> rep(
      int seq,
      int elapsed, {
      String? grade,
      String? reason,
    }) => {
      'rep_seq': seq,
      'elapsed_ms': elapsed,
      'valid': reason == null,
      'reason': reason,
      'grade': ?grade,
    };

    Map<String, dynamic> player(Map<String, dynamic> finished, String id) =>
        (finished['payload']['players'] as List)
            .cast<Map<String, dynamic>>()
            .firstWhere((p) => p['player_id'] == id);

    test('match.found names the fever start and the KO lead', () async {
      final s = await server();
      final (a, b) = await paired(s);
      for (final wire in [a, b]) {
        final found = wire.events.firstWhere((e) => e['type'] == 'match.found');
        expect(found['payload']['fever_start_ms'], 20000);
        expect(found['payload']['ko_lead'], 100);
        expect(found['payload']['average_points'], 5);
      }
    });

    group('an average rep', () {
      Map<String, dynamic> average(int seq, int elapsed) =>
          rep(seq, elapsed, grade: 'average', reason: 'insufficient_depth');

      test('earns its points on both phones, stays rejected, and sends no '
          'combo', () async {
        final s = await server();
        final (a, b) = await paired(s);
        await ready(a, b);
        a.send('rep.submit', average(1, 10));
        final answer = (await a.next('rep.accepted'))['payload'];
        expect(answer['points'], 5);
        expect(answer['combo'], 0);
        expect(answer['game_score'], 5);
        expect(answer['valid_reps'], 0);
        expect(answer['invalid_reps'], 1);

        final seen = (await b.next('rep.updated'))['payload'];
        expect(seen['grade'], 'average');
        expect(seen['valid'], isFalse);
        expect(seen['reason'], 'insufficient_depth');
        expect(seen['points'], 5);
        expect(seen['game_score'], 5);
      });

      test(
        'doubles in fever, with no combo bonus, and breaks the combo',
        () async {
          final s = await server(
            rules: const BattleRules(feverStart: Duration(milliseconds: 100)),
          );
          final (a, b) = await paired(s);
          await ready(a, b);
          a.send('rep.submit', rep(1, 99));
          expect((await a.next('rep.accepted'))['payload']['points'], 10);
          a.send('rep.submit', average(2, 100));
          final answer = (await a.next('rep.accepted'))['payload'];
          expect(answer['points'], 10);
          expect(answer['combo'], 0);
          a.send('rep.submit', rep(3, 200));
          final next = (await a.next('rep.accepted'))['payload'];
          expect(next['points'], 20);
          expect(next['combo'], 1);
          expect(next['game_score'], 40);
        },
      );

      test('can land the KO', () async {
        final s = await server(rules: const BattleRules(koLead: 5));
        final (a, b) = await paired(s);
        await ready(a, b);
        a.send('rep.submit', average(1, 10));
        await a.next('rep.accepted');
        final finished = await a.next('match.finished');
        expect(finished['payload']['reason'], 'ko');
        expect(player(finished, 'a')['game_score'], 5);
        expect(player(finished, 'a')['valid_reps'], 0);
        expect(player(finished, 'a')['outcome'], 'win');
      });

      test('is refused on a valid rep and on any other reason', () async {
        final s = await server();
        final (a, b) = await paired(s);
        await ready(a, b);
        a.send('rep.submit', rep(1, 10, grade: 'average'));
        expect((await a.next('error'))['payload']['code'], 'INVALID_PAYLOAD');
        a.send('rep.submit', rep(1, 10, grade: 'average', reason: 'too_fast'));
        expect((await a.next('error'))['payload']['code'], 'INVALID_PAYLOAD');
        // Go lower takes no other grade.
        for (final grade in const ['good', 'excellent', 'perfect']) {
          a.send(
            'rep.submit',
            rep(1, 10, grade: grade, reason: 'insufficient_depth'),
          );
          expect(
            (await a.next('error'))['payload']['code'],
            'INVALID_PAYLOAD',
            reason: grade,
          );
        }
        a.send('rep.submit', average(1, 10));
        expect((await a.next('rep.accepted'))['payload']['game_score'], 5);
      });

      test('sent again gets the same answer, not more points', () async {
        final s = await server();
        final (a, b) = await paired(s);
        await ready(a, b);
        a.send('rep.submit', average(1, 10));
        expect((await a.next('rep.accepted'))['payload']['game_score'], 5);
        a.send('rep.submit', average(1, 10));
        expect((await a.next('rep.accepted'))['payload']['game_score'], 5);
      });

      test('the snapshot has the number and the score', () async {
        final s = await server();
        final (a, b) = await paired(s);
        await ready(a, b);
        a.send('rep.submit', average(1, 10));
        await a.next('rep.accepted');
        a.send('match.resume', {});
        final snapshot = (await a.next('match.snapshot'))['payload'];
        expect(snapshot['average_points'], 5);
        expect(snapshot['scores']['a']['game_score'], 5);
      });

      test(
        'an older app sends no grade for the same rep, and it earns nothing',
        () async {
          final s = await server();
          final (a, b) = await paired(s);
          await ready(a, b);
          a.send('rep.submit', rep(1, 10, reason: 'insufficient_depth'));
          final answer = (await a.next('rep.accepted'))['payload'];
          expect(answer['points'], 0);
          expect(answer['game_score'], 0);
        },
      );
    });

    test('points, combo, and the grade reach both players', () async {
      final s = await server();
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10, grade: 'good'));
      final first = (await a.next('rep.accepted'))['payload'];
      expect(first['points'], 10);
      expect(first['combo'], 1);
      expect(first['game_score'], 10);

      a.send('rep.submit', rep(2, 20, grade: 'excellent'));
      final second = (await a.next('rep.accepted'))['payload'];
      expect(second['points'], 20);
      expect(second['combo'], 2);
      expect(second['game_score'], 30);

      await b.next('rep.updated');
      final seen = (await b.next('rep.updated'))['payload'];
      expect(seen['player_id'], 'a');
      expect(seen['grade'], 'excellent');
      expect(seen['combo'], 2);
      expect(seen['points'], 20);
      expect(seen['game_score'], 30);
      expect(seen['valid_reps'], 2);
    });

    test('no grade counts as good; a rejected rep breaks the combo', () async {
      final s = await server();
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10));
      expect((await a.next('rep.accepted'))['payload']['game_score'], 10);

      a.send('rep.submit', rep(2, 20, reason: 'insufficient_depth'));
      final rejected = (await a.next('rep.accepted'))['payload'];
      expect(rejected['points'], 0);
      expect(rejected['combo'], 0);
      expect(rejected['game_score'], 10);

      a.send('rep.submit', rep(3, 30));
      final next = (await a.next('rep.accepted'))['payload'];
      expect(next['points'], 10);
      expect(next['combo'], 1);
    });

    test('a bad grade, or a grade on a rejected rep, is refused', () async {
      final s = await server();
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10, grade: 'perfect'));
      expect((await a.next('error'))['payload']['code'], 'INVALID_PAYLOAD');
      a.send('rep.submit', rep(1, 10, grade: 'good', reason: 'too_fast'));
      expect((await a.next('error'))['payload']['code'], 'INVALID_PAYLOAD');
      a.send('rep.submit', rep(1, 10, grade: 'good'));
      expect((await a.next('rep.accepted'))['payload']['valid_reps'], 1);
    });

    test('a rep from the fever start on scores double', () async {
      final s = await server(
        rules: const BattleRules(feverStart: Duration(milliseconds: 100)),
      );
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 99));
      expect((await a.next('rep.accepted'))['payload']['points'], 10);
      b.send('rep.submit', rep(1, 100));
      expect((await b.next('rep.accepted'))['payload']['points'], 20);
    });

    test('a sent-again rep does not score twice', () async {
      final s = await server();
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10), rid: 'first');
      expect((await a.next('rep.accepted'))['payload']['game_score'], 10);
      a.send('rep.submit', rep(1, 10), rid: 'again');
      expect((await a.next('rep.accepted'))['payload']['game_score'], 10);
    });

    test('at time up the game score decides, not the reps', () async {
      final s = await server(
        duration: 400,
        rules: const BattleRules(excellentPoints: 50),
      );
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10, grade: 'excellent'));
      await a.next('rep.accepted');
      b.send('rep.submit', rep(1, 10));
      await b.next('rep.accepted');
      b.send('rep.submit', rep(2, 20));
      await b.next('rep.accepted');

      final finished = await a.next('match.finished');
      expect(finished['payload']['reason'], 'time_up');
      expect(finished['payload']['winner_id'], 'a');
      expect(player(finished, 'a')['game_score'], 50);
      expect(player(finished, 'a')['valid_reps'], 1);
      expect(player(finished, 'b')['game_score'], 25);
      expect(player(finished, 'b')['outcome'], 'loss');
    });

    test('the same game score goes to more valid reps', () async {
      final s = await server(
        duration: 400,
        rules: const BattleRules(excellentPoints: 25),
      );
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10, grade: 'excellent'));
      await a.next('rep.accepted');
      b.send('rep.submit', rep(1, 10));
      await b.next('rep.accepted');
      b.send('rep.submit', rep(2, 20));
      await b.next('rep.accepted');
      final finished = await a.next('match.finished');
      expect(player(finished, 'a')['game_score'], 25);
      expect(player(finished, 'b')['game_score'], 25);
      expect(finished['payload']['winner_id'], 'b');
    });

    test('the same game score and reps are a draw', () async {
      final s = await server(duration: 400);
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10));
      await a.next('rep.accepted');
      b.send('rep.submit', rep(1, 10));
      await b.next('rep.accepted');
      final finished = await a.next('match.finished');
      expect(finished['payload']['winner_id'], isNull);
      expect(player(finished, 'a')['outcome'], 'draw');
    });

    test('a KO ends the match at once, after the ACK, for both', () async {
      final s = await server(
        duration: 5000,
        rules: const BattleRules(koLead: 20),
      );
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10));
      await a.next('rep.accepted');
      a.send('rep.submit', rep(2, 20));
      expect((await a.next('rep.accepted'))['payload']['game_score'], 25);

      final finished = await a.next('match.finished');
      expect(finished['payload']['reason'], 'ko');
      expect(finished['payload']['winner_id'], 'a');
      expect(player(finished, 'a')['game_score'], 25);
      expect(player(finished, 'b')['outcome'], 'loss');
      await b.next('rep.updated');
      await b.next('rep.updated');
      expect((await b.next('match.finished'))['payload']['reason'], 'ko');

      b.send('rep.submit', rep(1, 30));
      expect((await b.next('error'))['payload']['code'], 'INVALID_STATE');
    });

    test('the KO rep sent again after the end gets its first ACK', () async {
      final s = await server(
        duration: 5000,
        rules: const BattleRules(koLead: 10),
      );
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10));
      final first = (await a.next('rep.accepted'))['payload'];
      await a.next('match.finished');

      a.send('rep.submit', rep(1, 10));
      expect((await a.next('rep.accepted'))['payload'], first);
      expect(
        a.events.where((e) => e['type'] == 'match.finished'),
        hasLength(1),
      );
    });

    test('the same rep with another grade is a conflict', () async {
      final s = await server();
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10, grade: 'good'));
      await a.next('rep.accepted');
      a.send('rep.submit', rep(1, 10, grade: 'excellent'));
      expect((await a.next('error'))['payload']['code'], 'REP_CONFLICT');
    });

    test('the snapshot restores the game score', () async {
      final s = await server(duration: 3000);
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', rep(1, 10, grade: 'excellent'));
      await a.next('rep.accepted');
      a.send('match.resume', {});
      final snapshot = (await a.next('match.snapshot'))['payload'];
      expect(snapshot['scores']['a']['game_score'], 15);
      expect(snapshot['scores']['b']['game_score'], 0);
      expect(snapshot['fever_start_ms'], 20000);
      expect(snapshot['ko_lead'], 100);
    });
  });

  test('every character a person may pick matches and appears on the '
      'opponent client', () async {
    for (final art in CharacterRig.standard.selectable) {
      final s = BattleServer(
        authenticate: (token) => token == 'alpha'
            ? const BattleIdentity('a', 'Alpha')
            : const BattleIdentity('b', 'Beta'),
        readyTimeoutMs: 10000,
      );
      await s.start();
      final endpoint = Uri.parse('ws://127.0.0.1:${s.port}/ws/v1/battle');
      final a = OnlineBattleSession(
        endpoint: endpoint,
        accessToken: 'alpha',
        character: art.id,
        allowInsecureLoopback: true,
      );
      final b = OnlineBattleSession(
        endpoint: endpoint,
        accessToken: 'beta',
        character: 'seal',
        allowInsecureLoopback: true,
      );
      try {
        await a.connect();
        await until(() => a.phase == OnlinePhase.queued);
        await b.connect();
        await until(
          () =>
              a.phase == OnlinePhase.preparing &&
              b.phase == OnlinePhase.preparing,
        );
        expect(b.opponent!.character, art.id);
        expect(a.opponent!.character, 'seal');
        expect(a.error, isNull);
        await a.leave();
        await until(() => b.terminal);
      } finally {
        a.dispose();
        b.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await s.close();
      }
    }
  });

  test('exercise queues stay separate and each preserves FIFO', () async {
    final s = await server(ready: 10000);
    final a = await Wire.open(s, 'alpha');
    final b = await Wire.open(s, 'beta');
    final c = await Wire.open(s, 'third');
    final d = await Wire.open(s, 'fourth');
    for (final wire in [a, b, c, d]) {
      addTearDown(wire.close);
    }
    a.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'avatar_01'});
    await a.next('queue.joined');
    b.send('queue.join', {'exercise': 'squat', 'avatar_id': 'avatar_01'});
    await b.next('queue.joined');
    c.send('queue.join', {'exercise': 'squat', 'avatar_id': 'avatar_01'});
    await c.next('queue.joined');
    final squat = await b.next('match.found');
    expect(rosterIds(squat), ['b', 'c']);
    expect((await c.next('match.found'))['match_id'], squat['match_id']);
    expect(a.events.where((e) => e['type'] == 'match.found'), isEmpty);
    d.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'avatar_01'});
    await d.next('queue.joined');
    final pushUp = await a.next('match.found');
    expect(rosterIds(pushUp), ['a', 'd']);
    expect((await d.next('match.found'))['match_id'], pushUp['match_id']);
  });

  test('FIFO pairs by queue arrival, not connection order', () async {
    final s = await server(ready: 10000);
    final a = await Wire.open(s, 'alpha');
    final b = await Wire.open(s, 'beta');
    final c = await Wire.open(s, 'third');
    final d = await Wire.open(s, 'fourth');
    for (final wire in [a, b, c, d]) {
      addTearDown(wire.close);
    }
    // Reverse socket order deliberately: C,D must pair, then B,A.
    await joinQueue(c);
    expect(c.events.where((e) => e['type'] == 'match.found'), isEmpty);
    await joinQueue(d);
    final first = await c.next('match.found');
    expect(rosterIds(first), ['c', 'd']);
    expect((await d.next('match.found'))['match_id'], first['match_id']);
    await joinQueue(b);
    await joinQueue(a);
    final second = await b.next('match.found');
    expect(rosterIds(second), ['b', 'a']);
    expect((await a.next('match.found'))['match_id'], second['match_id']);
    expect(second['match_id'], isNot(first['match_id']));
  });

  test(
    'FIFO excludes cancelled waiters and rejoin starts a new queue entry',
    () async {
      final s = await server();
      final a = await Wire.open(s, 'alpha');
      final b = await Wire.open(s, 'beta');
      final c = await Wire.open(s, 'third');
      for (final wire in [a, b, c]) {
        addTearDown(wire.close);
      }
      await joinQueue(a);
      a.send('queue.cancel', {'queue_id': 'a'});
      await a.next('queue.cancelled');
      await joinQueue(b);
      await joinQueue(a);
      expect(rosterIds(await b.next('match.found')), ['b', 'a']);
      await a.next('match.found');
      await joinQueue(c);
      expect(c.events.where((e) => e['type'] == 'match.found'), isEmpty);
    },
  );

  test(
    'FIFO removes disconnected waiters before matching the next player',
    () async {
      final s = await server();
      final a = await Wire.open(s, 'alpha');
      await joinQueue(a);
      await a.close();
      // Open subsequent clients only after the first socket has closed.
      final b = await Wire.open(s, 'beta');
      final c = await Wire.open(s, 'third');
      addTearDown(b.close);
      addTearDown(c.close);
      await joinQueue(b);
      await joinQueue(c);
      expect(rosterIds(await b.next('match.found')), ['b', 'c']);
      await c.next('match.found');
      expect(a.events.where((e) => e['type'] == 'match.found'), isEmpty);
    },
  );

  test(
    'pose wire preserves aspect, z and screen movement; rejects image fields',
    () {
      const frame = PoseFrame(
        imageWidth: 480,
        imageHeight: 640,
        keypoints: {
          BodyLandmark.leftElbow: Keypoint(
            landmark: BodyLandmark.leftElbow,
            x: 240,
            y: 320,
            z: -24,
            likelihood: .9,
          ),
        },
      );
      final packet = encodeBattlePose(frame, sequence: 1, elapsedMs: 20),
          decoded = decodeBattlePose(packet);
      expect(decoded.imageWidth / decoded.imageHeight, .75);
      final elbow = decoded[BodyLandmark.leftElbow]!;
      expect(elbow.x / decoded.imageWidth, .5);
      expect(elbow.y / decoded.imageHeight, .5);
      expect(elbow.z / decoded.imageWidth, -.05);
      expect(
        () => checkedPose({...packet, 'image': 'not-allowed'}),
        throwsA(isA<BattleProtocolError>()),
      );
      expect(
        () => checkedPose({
          ...packet,
          'joints': [
            [13, 0, 0, 0, 1],
            [13, 0, 0, 0, 1],
          ],
        }),
        throwsA(isA<BattleProtocolError>()),
      );
      expect(
        () => checkedPose({
          ...packet,
          'joints': [
            [13, double.nan, 0, 0, 1],
          ],
        }),
        throwsA(isA<BattleProtocolError>()),
      );
      expect(
        encodeBattlePose(null, sequence: 2, elapsedMs: 30)['has_person'],
        false,
      );
    },
  );
  test('authentication required and unknown avatar rejected', () async {
    final s = await server();
    await expectLater(
      WebSocket.connect('ws://127.0.0.1:${s.port}/ws/v1/battle'),
      throwsA(isA<WebSocketException>()),
    );
    final a = await Wire.open(s, 'alpha');
    addTearDown(a.close);
    a.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'evil-url'});
    expect((await a.next('error'))['payload']['code'], 'INVALID_AVATAR');
  });

  group('avatar_id carries the character (W3, Option A)', () {
    test('the shape is all the server checks: 1 to 32 lowercase letters, '
        'digits or _, as a string', () {
      for (final ok in ['mouse', 'bear', 'avatar_01', 'a', 'x' * 32, 'b0t_2']) {
        expect(isBattleAvatarId(ok), isTrue, reason: ok);
      }
      for (final bad in <Object?>[
        '',
        'x' * 33,
        'Bear',
        'evil-url',
        'https://x/y.glb',
        'mouse ',
        7,
        null,
      ]) {
        expect(isBattleAvatarId(bad), isFalse, reason: '$bad');
      }
    });

    test('a character id is passed on to the opponent as it came, in '
        'match.found, the snapshot and the result', () async {
      final s = await server();
      final a = await Wire.open(s, 'alpha'), b = await Wire.open(s, 'beta');
      addTearDown(a.close);
      addTearDown(b.close);
      a.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'penguin'});
      await a.next('queue.joined');
      // Not one the app draws: still passed on, the app decides.
      b.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'dragon'});
      final found = await a.next('match.found');
      final players = {
        for (final p in found['payload']['players'] as List)
          p['player_id']: p['avatar_id'],
      };
      expect(players, {'a': 'penguin', 'b': 'dragon'});
      a.match = b.match = found['match_id'] as String;
      a.send('match.resume', {});
      final snapshot = await a.next('match.snapshot');
      expect(
        [
          for (final p in snapshot['payload']['players'] as List)
            p['avatar_id'],
        ],
        ['penguin', 'dragon'],
      );
      await ready(a, b);
      a.send('match.leave', {'reason': 'user_exit'});
      final ended = await b.next('match.finished');
      expect(
        {
          for (final p in ended['payload']['players'] as List)
            p['player_id']: p['avatar_id'],
        },
        {'a': 'penguin', 'b': 'dragon'},
      );
    });

    test('avatar_id may be left out: that player has none in players[], '
        'and the other app draws the mouse', () async {
      final s = await server();
      final wire = await Wire.open(s, 'alpha');
      addTearDown(wire.close);
      wire.send('queue.join', {'exercise': 'push_up'});
      await wire.next('queue.joined');
      final session = OnlineBattleSession(
        endpoint: Uri.parse('ws://127.0.0.1:${s.port}/ws/v1/battle'),
        accessToken: 'beta',
        character: 'bear',
        allowInsecureLoopback: true,
      );
      addTearDown(session.dispose);
      await session.connect();
      final found = await wire.next('match.found');
      final players = found['payload']['players'] as List;
      final mine = players.singleWhere((p) => p['player_id'] == 'a') as Map;
      expect(mine.containsKey('avatar_id'), isFalse);
      final theirs = players.singleWhere((p) => p['player_id'] == 'b') as Map;
      expect(theirs['avatar_id'], 'bear');
      await until(() => session.phase == OnlinePhase.preparing);
      expect(session.opponent!.character, 'mouse');
      await session.leave();
      await until(() => session.terminal);
      await wire.next('match.cancelled');
    });

    test('an opponent that sent RepBot, an old avatar id or nothing is drawn '
        'as the mouse', () {
      for (final sent in <Object?>['bot', 'avatar_02', 'dragon', 7, null]) {
        final player = OnlinePlayer.fromJson({
          'player_id': 'other',
          'display_name': 'Other',
          'avatar_id': ?sent,
        });
        expect(player.character, 'mouse', reason: '$sent');
      }
      expect(
        OnlinePlayer.fromJson({
          'player_id': 'other',
          'display_name': 'Other',
          'avatar_id': 'kangaroo',
        }).character,
        'kangaroo',
      );
    });

    test(
      'an older server that refuses the character: the app joins once '
      'more as avatar_01 and keeps searching, also after a reconnect',
      () async {
        final old = await _OldServer.start();
        addTearDown(old.close);
        final session = OnlineBattleSession(
          endpoint: Uri.parse('ws://127.0.0.1:${old.port}/ws/v1/battle'),
          accessToken: 'alpha',
          character: 'seal',
          allowInsecureLoopback: true,
        );
        addTearDown(session.dispose);
        await session.connect();
        await until(() => session.phase == OnlinePhase.queued);
        expect(old.joins, ['seal', 'avatar_01']);
        expect(session.error, isNull);
        // The next connection of this session asks as avatar_01 at once.
        await old.dropAll();
        await until(() => old.joins.length == 3);
        expect(old.joins.last, 'avatar_01');
      },
    );

    test('an older server that refuses avatar_01 too: the search fails with '
        'the error, without a third join', () async {
      final old = await _OldServer.start(refuseAll: true);
      addTearDown(old.close);
      final session = OnlineBattleSession(
        endpoint: Uri.parse('ws://127.0.0.1:${old.port}/ws/v1/battle'),
        accessToken: 'alpha',
        character: 'seal',
        allowInsecureLoopback: true,
      );
      addTearDown(session.dispose);
      await session.connect();
      await until(() => session.phase == OnlinePhase.failed);
      expect(old.joins, ['seal', 'avatar_01']);
      expect(session.error, contains('INVALID_AVATAR'));
    });
  });
  test('server deduplicates verdicts, rejects conflicts, relays only pose whitelist', () async {
    final s = await server();
    final (a, b) = await paired(s);
    await ready(a, b);
    final rep = {
      'rep_seq': 1,
      'elapsed_ms': 120,
      'valid': true,
      'reason': null,
    };
    final original = a.send('rep.submit', rep, rid: 'rep-first');
    expect((await a.next('rep.accepted'))['payload']['valid_reps'], 1);
    await b.next('rep.updated');
    a.socket.add(jsonEncode(original));
    expect((await a.next('rep.accepted'))['payload']['valid_reps'], 1);
    a.socket.add(
      jsonEncode({
        for (final key in original.keys.toList().reversed) key: original[key],
      }),
    );
    expect((await a.next('rep.accepted'))['payload']['valid_reps'], 1);
    a.send('rep.submit', rep, rid: 'rep-replay');
    expect((await a.next('rep.accepted'))['payload']['valid_reps'], 1);
    a.send('rep.submit', {
      ...rep,
      'valid': false,
      'reason': 'too_fast',
    }, rid: 'conflict');
    expect((await a.next('error'))['payload']['code'], 'REP_CONFLICT');
    a.send('rep.submit', {...rep, 'rep_seq': 3}, rid: 'out-of-order');
    expect((await a.next('error'))['payload']['code'], 'REP_OUT_OF_ORDER');
    a.send('rep.submit', {...rep, 'rep_seq': 2}, rid: 'rep-first');
    expect((await a.next('error'))['payload']['code'], 'REQUEST_ID_REUSED');
    final pose = {
      'frame_seq': 1,
      'elapsed_ms': 130,
      'aspect_ratio': .75,
      'has_person': true,
      'joints': [
        [13, .4, .5, -.1, .9],
      ],
    };
    a.send('pose.frame', pose);
    final received = await b.next('pose.frame');
    expect(received['payload']['player_id'], 'a');
    expect(received['payload']['joints'], pose['joints']);
    a.send('pose.frame', {...pose, 'frame_seq': 2, 'video': 'forbidden'});
    expect((await a.next('error'))['payload']['code'], 'INVALID_PAYLOAD');
    final result = await b.next('match.finished');
    expect(result['payload']['winner_id'], 'a');
    final players = result['payload']['players'] as List;
    expect(players.singleWhere((p) => p['player_id'] == 'a')['valid_reps'], 1);
  });
  test(
    'ready timeout cancels; leaving preparation never fabricates a win',
    () async {
      final s = await server(ready: 150);
      final (a, b) = await paired(s);
      expect(
        (await a.next('match.cancelled'))['payload']['reason'],
        'ready_timeout',
      );
      expect(
        (await b.next('match.cancelled'))['payload'].containsKey('winner_id'),
        false,
      );
    },
  );
  test(
    'disconnect grace resumes and snapshot restores accepted score',
    () async {
      final s = await server(duration: 2000, reconnect: 800);
      final (a, b) = await paired(s);
      await ready(a, b);
      a.send('rep.submit', {
        'rep_seq': 1,
        'elapsed_ms': 120,
        'valid': true,
        'reason': null,
      });
      await a.next('rep.accepted');
      await a.close();
      expect(
        (await b.next('match.connection_state'))['payload']['state'],
        'disconnected',
      );
      final again = await Wire.open(s, 'alpha');
      addTearDown(again.close);
      again.match = a.match;
      again.send('match.resume', {});
      final snapshot = (await again.next('match.snapshot'))['payload'];
      expect(snapshot['scores']['a']['valid_reps'], 1);
      expect(
        (await b.next('match.connection_state'))['payload']['state'],
        'reconnected',
      );
      again.send('match.leave', {'reason': 'user_exit'});
      expect((await b.next('match.finished'))['payload']['winner_id'], 'b');
    },
  );
  test(
    'a disconnect in one match lets a second match score and finish',
    () async {
      final s = await server(duration: 1800);
      final (a, b) = await paired(s);
      final (c, d) = await paired(s, first: 'third', second: 'fourth');
      expect(c.match, isNot(a.match));
      await Future.wait([ready(a, b), ready(c, d)]);

      await a.close();
      final notice = await b.next('match.connection_state');
      expect(notice['payload']['player_id'], 'a');
      expect(notice['payload']['state'], 'disconnected');

      c.send('rep.submit', {
        'rep_seq': 1,
        'elapsed_ms': 120,
        'valid': true,
        'reason': null,
      });
      expect((await c.next('rep.accepted'))['payload']['valid_reps'], 1);
      expect((await d.next('rep.updated'))['payload']['player_id'], 'c');

      final forfeited = await b.next('match.finished');
      expect(forfeited['payload']['reason'], 'disconnect_timeout');
      for (final peer in [c, d]) {
        final result = await peer.next('match.finished');
        expect(result['match_id'], c.match);
        expect(result['payload']['reason'], 'time_up');
        expect(result['payload']['winner_id'], 'c');
        expect(
          result['payload']['players'],
          contains(
            allOf(
              containsPair('player_id', 'c'),
              containsPair('valid_reps', 1),
            ),
          ),
        );
      }
    },
  );
  test(
    'one lost connection forfeits, two lost connections void rather than win',
    () async {
      final s = await server(duration: 2000);
      final (a, b) = await paired(s);
      await ready(a, b);
      await a.close();
      expect(
        (await b.next('match.finished'))['payload']['reason'],
        'disconnect_timeout',
      );
      expect(
        b.events.lastWhere(
          (e) => e['type'] == 'match.finished',
        )['payload']['winner_id'],
        'b',
      );
      // New match after final result; queued session state is cleared by join.
      final again = await Wire.open(s, 'alpha');
      addTearDown(again.close);
      again.send('queue.join', {
        'exercise': 'push_up',
        'avatar_id': 'avatar_01',
      });
      b.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'avatar_02'});
      again.match = (await again.next('match.found'))['match_id'] as String;
      b.match = (await b.next('match.found'))['match_id'] as String;
      await ready(again, b);
      await again.close();
      await b.close();
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final resumed = await Wire.open(s, 'alpha');
      addTearDown(resumed.close);
      resumed.match = again.match;
      resumed.send('match.resume', {});
      final p = (await resumed.next('match.snapshot'))['payload'];
      expect(p['status'], 'void');
      expect(p['result']['reason'], 'both_disconnected');
      expect(p['result'].containsKey('winner_id'), false);
    },
  );
  test('two real Flutter sessions match, exchange avatar pose and use server result', () async {
    final s = await server(duration: 3000);
    final uri = Uri.parse('ws://127.0.0.1:${s.port}/ws/v1/battle');
    final a = OnlineBattleSession(
          endpoint: uri,
          accessToken: 'alpha',
          character: 'seal',
          allowInsecureLoopback: true,
        ),
        b = OnlineBattleSession(
          endpoint: uri,
          accessToken: 'beta',
          character: 'bear',
          allowInsecureLoopback: true,
        );
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    await a.connect();
    await b.connect();
    await until(
      () =>
          a.phase == OnlinePhase.preparing && b.phase == OnlinePhase.preparing,
    );
    expect(a.opponent!.character, 'bear');
    expect(b.opponent!.character, 'seal');
    a.ready(true);
    b.ready(true);
    await until(() => a.roundRunning && b.roundRunning);
    const frame = PoseFrame(
      imageWidth: 480,
      imageHeight: 640,
      keypoints: {
        BodyLandmark.leftElbow: Keypoint(
          landmark: BodyLandmark.leftElbow,
          x: 200,
          y: 300,
          z: -10,
          likelihood: .9,
        ),
      },
    );
    a.publishPose(frame);
    await until(() => b.opponentFrame != null);
    expect(b.opponentFrame![BodyLandmark.leftElbow]!.likelihood, .9);
    a.submitRep(const RepEvent(index: 99, valid: true, at: Duration.zero));
    await until(() => b.opponentReps == 1 && a.myReps == 1);
    expect(b.opponentMisses, 0);
    var rejected = 0;
    for (final reason in RejectReason.values) {
      a.submitRep(
        RepEvent(
          index: 100 + rejected,
          valid: false,
          reason: reason,
          at: Duration.zero,
        ),
      );
      rejected++;
      await until(() => a.myInvalidReps == rejected);
      await until(() => b.opponentMisses == rejected);
      expect(a.error, isNull, reason: 'Server must accept ${reason.name}');
      // Leave room under the server's per-second control-message limit.
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await until(
      () => b.opponentFrame == null,
    ); // no new camera frame → clear stale pose
    await until(
      () => a.phase == OnlinePhase.finished && b.phase == OnlinePhase.finished,
    );
    expect(a.outcome, 'win');
    expect(b.outcome, 'loss');
    expect(a.result!['result_id'], b.result!['result_id']);
  });
  group('the game on the phones', () {
    const deep = RepEvent(
      index: 1,
      valid: true,
      at: Duration.zero,
      maxDepth: 1.9,
    );
    const normal = RepEvent(
      index: 2,
      valid: true,
      at: Duration.zero,
      maxDepth: 1.4,
    );

    Future<(OnlineBattleSession, OnlineBattleSession)> playing(
      BattleServer s,
    ) async {
      OnlineBattleSession open(String token) {
        final session = OnlineBattleSession(
          endpoint: Uri.parse('ws://127.0.0.1:${s.port}/ws/v1/battle'),
          accessToken: token,
          character: 'seal',
          allowInsecureLoopback: true,
        );
        addTearDown(session.dispose);
        return session;
      }

      final a = open('alpha'), b = open('beta');
      await a.connect();
      await b.connect();
      await until(
        () =>
            a.phase == OnlinePhase.preparing &&
            b.phase == OnlinePhase.preparing,
      );
      a.ready(true);
      b.ready(true);
      await until(() => a.roundRunning && b.roundRunning);
      return (a, b);
    }

    test('the phones read the rules from the server', () async {
      final s = await server(
        duration: 5000,
        rules: const BattleRules(feverStart: Duration(seconds: 3), koLead: 70),
      );
      final (a, b) = await playing(s);
      for (final session in [a, b]) {
        expect(session.rules!.feverStart, const Duration(seconds: 3));
        expect(session.rules!.koLead, 70);
        expect(session.fever, isFalse);
        expect(session.myBarShare, .5);
      }
    });

    test('both phones show the same score, the bar mirrored, and +N with its '
        'grade; a deep rep goes as excellent', () async {
      final s = await server(duration: 3000);
      final (a, b) = await playing(s);
      a.submitRep(deep);
      await until(() => a.myScore == 15 && b.opponentScore == 15);
      expect(a.myLastScore!.grade.name, 'excellent');
      expect(a.myLastScore!.points, 15);
      expect(a.myLastScore!.combo, 1);
      expect(a.myLastScore!.fever, isFalse);
      expect(b.opponentLastScore!.grade.name, 'excellent');
      expect(b.opponentLastScore!.points, 15);
      b.submitRep(normal);
      await until(() => b.myScore == 10 && a.opponentScore == 10);
      expect(b.myLastScore!.grade.name, 'good');
      expect(a.opponentLastScore!.grade.name, 'good');
      expect(a.myBarShare, closeTo(.525, 1e-9));
      expect(b.myBarShare, closeTo(.475, 1e-9));
      await until(
        () =>
            a.phase == OnlinePhase.finished && b.phase == OnlinePhase.finished,
      );
      expect(a.myScore, 15);
      expect(a.opponentScore, 10);
      expect(b.myScore, 10);
      expect(b.opponentScore, 15);
      expect(a.outcome, 'win');
      expect(b.outcome, 'loss');
    });

    test("a rep's grade goes by the pass depth it is given; with none, by the "
        "push-up judge's", () async {
      const rep = RepEvent(
        index: 1,
        valid: true,
        at: Duration.zero,
        maxDepth: 1.2,
      );
      final s = await server(duration: 3000);
      final (a, b) = await playing(s);
      a.submitRep(rep, passDepth: .75);
      await until(() => a.myScore == 15 && b.opponentScore == 15);
      expect(b.opponentLastScore!.grade.name, 'excellent');
      b.submitRep(rep);
      await until(() => b.myScore == 10 && a.opponentScore == 10);
      expect(a.opponentLastScore!.grade.name, 'good');
    });

    test('a combo reaches the phones; a rejected rep sends no grade and is '
        'accepted', () async {
      final s = await server(duration: 5000);
      final (a, b) = await playing(s);
      a.submitRep(normal);
      a.submitRep(normal);
      await until(() => a.myScore == 25 && b.opponentScore == 25);
      expect(a.myLastScore!.combo, 2);
      expect(a.myLastScore!.points, 15);
      final last = a.myLastScore;
      a.submitRep(
        const RepEvent(
          index: 3,
          valid: false,
          at: Duration.zero,
          reason: RejectReason.insufficientDepth,
        ),
      );
      await until(() => a.myInvalidReps == 1);
      expect(a.error, isNull);
      expect(a.myScore, 25);
      expect(a.myLastScore, same(last));
    });

    const averageRep = RepEvent(
      index: 3,
      valid: false,
      at: Duration.zero,
      reason: RejectReason.insufficientDepth,
      // Exactly the line: an online rep plays by the same one.
      minElbowAngle: 120,
    );

    test('an average rep shows the same score and bar on both phones, and '
        'stays rejected', () async {
      final s = await server(duration: 3000);
      final (a, b) = await playing(s);
      for (final session in [a, b]) {
        expect(session.rules!.averagePoints, 5);
      }
      a.submitRep(averageRep);
      await until(() => a.myScore == 5 && b.opponentScore == 5);
      expect(a.myLastScore!.grade.name, 'average');
      expect(a.myLastScore!.points, 5);
      expect(a.myLastScore!.combo, 0);
      expect(b.opponentLastScore!.grade.name, 'average');
      expect(b.opponentLastScore!.points, 5);
      expect(a.myReps, 0);
      expect(a.myInvalidReps, 1);
      expect(b.opponentReps, 0);
      expect(b.opponentMisses, 0);
      expect(a.myBarShare, closeTo(.525, 1e-9));
      expect(b.myBarShare, closeTo(.475, 1e-9));
      expect(a.error, isNull);
      await until(
        () =>
            a.phase == OnlinePhase.finished && b.phase == OnlinePhase.finished,
      );
      expect(a.myScore, 5);
      expect(a.outcome, 'win');
      expect(b.outcome, 'loss');
    });

    test('a shallow rep just above the line, or with straight arms, or another '
        'reason, sends no grade and earns nothing', () async {
      final s = await server(duration: 5000);
      final (a, b) = await playing(s);
      a.submitRep(
        const RepEvent(
          index: 1,
          valid: false,
          at: Duration.zero,
          reason: RejectReason.insufficientDepth,
          minElbowAngle: 121,
        ),
      );
      a.submitRep(
        const RepEvent(
          index: 2,
          valid: false,
          at: Duration.zero,
          reason: RejectReason.insufficientDepth,
          minElbowAngle: 170,
        ),
      );
      a.submitRep(
        const RepEvent(
          index: 3,
          valid: false,
          at: Duration.zero,
          reason: RejectReason.armsStraight,
          minElbowAngle: 90,
        ),
      );
      await until(() => a.myInvalidReps == 3);
      await until(() => b.opponentMisses == 3);
      expect(a.error, isNull);
      expect(a.myScore, 0);
      expect(a.myLastScore, isNull);
      expect(b.opponentLastScore, isNull);
      expect(b.opponentReps, 0);
    });

    test('a knee push-up earns zero on both phones even in fever', () async {
      final s = await server(
        duration: 5000,
        rules: const BattleRules(feverStart: Duration.zero),
      );
      final (a, b) = await playing(s);
      a.submitRep(
        const RepEvent(
          index: 1,
          valid: false,
          at: Duration.zero,
          reason: RejectReason.kneesDown,
        ),
      );
      expect(a.myLastScore, isNull);
      await until(() => b.opponentMisses == 1 && a.myInvalidReps == 1);
      expect(a.myScore, 0);
      expect(b.opponentScore, 0);
      expect(b.opponentLastScore, isNull);
      expect(b.opponentReps, 0);
      expect(a.myInvalidReps, 1);
      expect(a.myReps, 0);
    });

    test('fever doubles the points on both phones', () async {
      final s = await server(
        duration: 5000,
        rules: const BattleRules(feverStart: Duration.zero),
      );
      final (a, b) = await playing(s);
      expect(a.fever, isTrue);
      a.submitRep(normal);
      await until(() => a.myScore == 20 && b.opponentScore == 20);
      expect(a.myLastScore!.fever, isTrue);
      expect(b.opponentLastScore!.fever, isTrue);
    });

    test('danger is on for the one far behind, and the same score on both '
        'phones ends in a KO with the same winner', () async {
      final s = await server(
        duration: 5000,
        rules: const BattleRules(excellentPoints: 60, koLead: 100),
      );
      final (a, b) = await playing(s);
      a.submitRep(deep);
      await until(() => a.myScore == 60 && b.opponentScore == 60);
      expect(b.inDanger, isTrue);
      expect(a.inDanger, isFalse);
      a.submitRep(deep);
      await until(
        () =>
            a.phase == OnlinePhase.finished && b.phase == OnlinePhase.finished,
      );
      expect(a.result!['reason'], 'ko');
      expect(b.result!['reason'], 'ko');
      expect(a.result!['result_id'], b.result!['result_id']);
      expect(a.outcome, 'win');
      expect(b.outcome, 'loss');
      // 120 or 125: whether the second rep made the combo depends on timing.
      expect(a.myScore, greaterThanOrEqualTo(120));
      expect(b.opponentScore, a.myScore);
      expect(a.myBarShare, 1);
      expect(b.myBarShare, 0);
      expect(a.error, isNull);
    });

    /// A phone on a hand-written server: [answer] replies to each of its
    /// messages. The phone is player a; every message carries match m.
    Future<OnlineBattleSession> scripted(
      void Function(
        String type,
        Map<String, dynamic> payload,
        void Function(String type, Map<String, dynamic> payload) send,
      )
      answer,
    ) async {
      final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => http.close(force: true));
      http.listen((request) async {
        final socket = await WebSocketTransformer.upgrade(request);
        addTearDown(socket.close);
        void send(String type, Map<String, dynamic> payload) => socket.add(
          jsonEncode({
            'v': 1,
            'type': type,
            'server_time_ms': DateTime.now().millisecondsSinceEpoch,
            if (type != 'session.welcome') 'match_id': 'm',
            'payload': payload,
          }),
        );
        send('session.welcome', {'player_id': 'a'});
        socket.listen((raw) {
          final message = jsonDecode(raw as String) as Map<String, dynamic>;
          answer(
            message['type'] as String,
            message['payload'] as Map<String, dynamic>,
            send,
          );
        });
      });
      final session = OnlineBattleSession(
        endpoint: Uri.parse('ws://127.0.0.1:${http.port}/ws/v1/battle'),
        accessToken: 'alpha',
        character: 'seal',
        allowInsecureLoopback: true,
      );
      addTearDown(session.dispose);
      await session.connect();
      return session;
    }

    const players = [
      {'player_id': 'a', 'display_name': 'A', 'avatar_id': 'avatar_01'},
      {'player_id': 'b', 'display_name': 'B', 'avatar_id': 'avatar_02'},
    ];

    /// Times for a round that began a moment ago.
    Map<String, int> running() {
      final now = DateTime.now().millisecondsSinceEpoch;
      return {'start_at_ms': now - 100, 'end_at_ms': now + 29900};
    }

    test('the snapshot restores the rules and both scores', () async {
      final session = await scripted((type, _, send) {
        if (type != 'queue.join') return;
        // Without the rules, so they can come only from the snapshot.
        send('match.found', {'players': players, 'duration_ms': 30000});
        send('match.snapshot', {
          ...running(),
          'status': 'playing',
          'players': players,
          'duration_ms': 30000,
          'ready_player_ids': <String>[],
          'disconnected_player_ids': <String>[],
          'fever_start_ms': 20000,
          'ko_lead': 80,
          'average_points': 7,
          'scores': {
            'a': {
              'valid_reps': 1,
              'invalid_reps': 0,
              'game_score': 15,
              'last_rep_seq': 1,
            },
            'b': {
              'valid_reps': 4,
              'invalid_reps': 1,
              'game_score': 55,
              'last_rep_seq': 5,
            },
          },
        });
      });
      await until(() => session.phase == OnlinePhase.playing);
      expect(session.rules!.koLead, 80);
      expect(session.rules!.averagePoints, 7);
      expect(session.myScore, 15);
      expect(session.opponentScore, 55);
      expect(session.myBarShare, closeTo(.25, 1e-9));
      // Its invalid reps were missed meanwhile: they are not played again.
      expect(session.opponentReps, 4);
      expect(session.opponentMisses, 0);
      expect(session.error, isNull);
    });

    /// The opening a scripted server sends for a match with the game.
    void openGame(void Function(String, Map<String, dynamic>) send) {
      send('match.found', {
        'players': players,
        'duration_ms': 30000,
        'fever_start_ms': 20000,
        'ko_lead': 100,
      });
      send('match.start', running());
    }

    test('+N and its label show at once, before the server answers; the score '
        'and the bar wait for it', () async {
      final session = await scripted((type, _, send) {
        if (type == 'queue.join') openGame(send);
      });
      await until(() => session.roundRunning);
      session.submitRep(deep);
      final shown = session.myLastScore!;
      expect(shown.points, 15);
      expect(shown.grade.name, 'excellent');
      expect(shown.combo, 1);
      expect(session.myScore, 0);
      expect(session.myBarShare, .5);
      session.submitRep(normal);
      expect(session.myLastScore!.points, 15, reason: '10 + combo 5');
      expect(session.myLastScore!.combo, 2);
      session.submitRep(
        const RepEvent(
          index: 3,
          valid: false,
          at: Duration.zero,
          reason: RejectReason.insufficientDepth,
        ),
      );
      session.submitRep(normal);
      expect(
        session.myLastScore!.combo,
        1,
        reason: 'the rejected rep broke the combo',
      );
    });

    test(
      "the server's answer corrects the +N when the numbers differ",
      () async {
        final session = await scripted((type, payload, send) {
          if (type == 'queue.join') {
            openGame(send);
          } else if (type == 'rep.submit') {
            send('rep.accepted', {
              'rep_seq': payload['rep_seq'],
              'valid_reps': 1,
              'invalid_reps': 0,
              'combo': 3,
              'points': 30,
              'game_score': 30,
            });
          }
        });
        await until(() => session.roundRunning);
        session.submitRep(deep);
        expect(session.myLastScore!.points, 15);
        await until(() => session.myScore == 30);
        expect(session.myLastScore!.points, 30);
        expect(session.myLastScore!.combo, 3);
      },
    );

    test(
      'an answer with the same numbers keeps the +N, so it pops up once',
      () async {
        final session = await scripted((type, payload, send) {
          if (type == 'queue.join') {
            openGame(send);
          } else if (type == 'rep.submit') {
            send('rep.accepted', {
              'rep_seq': payload['rep_seq'],
              'valid_reps': 1,
              'invalid_reps': 0,
              'combo': 1,
              'points': 15,
              'game_score': 15,
            });
          }
        });
        await until(() => session.roundRunning);
        session.submitRep(deep);
        final shown = session.myLastScore;
        await until(() => session.myScore == 15);
        expect(session.myLastScore, same(shown));
      },
    );

    test(
      "an answer to an older rep leaves the latest rep's +N alone",
      () async {
        final session = await scripted((type, payload, send) {
          if (type == 'queue.join') {
            openGame(send);
          } else if (type == 'rep.submit' && payload['rep_seq'] == 2) {
            send('rep.accepted', {
              'rep_seq': 1,
              'valid_reps': 1,
              'invalid_reps': 0,
              'combo': 1,
              'points': 99,
              'game_score': 99,
            });
          }
        });
        await until(() => session.roundRunning);
        session.submitRep(deep);
        session.submitRep(normal);
        final shown = session.myLastScore;
        await until(() => session.myScore == 99);
        expect(session.myLastScore, same(shown));
      },
    );

    test('the final scores are the ones in the result; the clock stops at the '
        'end', () async {
      final session = await scripted((type, _, send) {
        if (type != 'queue.join') return;
        openGame(send);
        send('match.finished', {
          'reason': 'ko',
          'ended_at_ms': DateTime.now().millisecondsSinceEpoch + 5000,
          'players': [
            {
              'player_id': 'a',
              'valid_reps': 3,
              'invalid_reps': 1,
              'game_score': 70,
              'outcome': 'win',
            },
            {
              'player_id': 'b',
              'valid_reps': 2,
              'invalid_reps': 0,
              'game_score': 40,
              'outcome': 'loss',
            },
          ],
        });
      });
      await until(() => session.phase == OnlinePhase.finished);
      expect(session.myScore, 70);
      expect(session.opponentScore, 40);
      final left = session.remainingMs;
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(session.remainingMs, left);
    });

    test('a second answer to a rep sent again is no new +N', () async {
      final session = await scripted((type, payload, send) {
        if (type == 'queue.join') {
          send('match.found', {
            'players': players,
            'duration_ms': 30000,
            'fever_start_ms': 20000,
            'ko_lead': 100,
          });
          send('match.start', running());
        } else if (type == 'rep.submit') {
          final answer = {
            'rep_seq': payload['rep_seq'],
            'valid_reps': 1,
            'invalid_reps': 0,
            'combo': 1,
            'points': 15,
            'game_score': 15,
          };
          send('rep.accepted', answer);
          // Other numbers, so reading this one as news would show.
          send('rep.accepted', {...answer, 'points': 99, 'game_score': 0});
        }
      });
      await until(() => session.roundRunning);
      session.submitRep(deep);
      await until(() => session.myReps == 1);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(session.myLastScore!.points, 15);
      expect(session.myScore, 15);
      expect(session.error, isNull);
    });

    test('+5 AVERAGE shows at once; the same answer keeps it, and a third '
        "phone's average rep reads as average", () async {
      final answers = <Map<String, dynamic>>[];
      final session = await scripted((type, payload, send) {
        if (type == 'queue.join') {
          send('match.found', {
            'players': players,
            'duration_ms': 30000,
            'fever_start_ms': 20000,
            'ko_lead': 100,
            'average_points': 5,
          });
          send('match.start', running());
        } else if (type == 'rep.submit') {
          answers.add(payload);
          send('rep.accepted', {
            'rep_seq': payload['rep_seq'],
            'valid_reps': 0,
            'invalid_reps': 1,
            'combo': 0,
            'points': 5,
            'game_score': 5,
          });
          send('rep.updated', {
            'player_id': 'b',
            'valid': false,
            'reason': 'insufficient_depth',
            'grade': 'average',
            'elapsed_ms': 50,
            'valid_reps': 0,
            'combo': 0,
            'points': 5,
            'game_score': 5,
          });
        }
      });
      await until(() => session.roundRunning);
      session.submitRep(averageRep);
      final shown = session.myLastScore!;
      expect(shown.grade.name, 'average');
      expect(shown.points, 5);
      expect(session.myScore, 0);
      await until(() => session.myScore == 5);
      expect(session.myLastScore, same(shown));
      expect(answers.single['grade'], 'average');
      expect(answers.single['valid'], isFalse);
      expect(answers.single['reason'], 'insufficient_depth');
      expect(session.opponentScore, 5);
      expect(session.opponentLastScore!.grade.name, 'average');
      expect(session.opponentLastScore!.fever, isFalse);
      expect(session.error, isNull);
    });

    test('a server with the game but no Average gets no grade on a rejected '
        'rep, which it would refuse', () async {
      final submitted = <Map<String, dynamic>>[];
      final session = await scripted((type, payload, send) {
        if (type == 'queue.join') {
          openGame(send);
        } else if (type == 'rep.submit') {
          submitted.add(payload);
          send('rep.accepted', {
            'rep_seq': payload['rep_seq'],
            'valid_reps': 0,
            'invalid_reps': 1,
            'combo': 0,
            'points': 0,
            'game_score': 0,
          });
        }
      });
      await until(() => session.roundRunning);
      expect(session.rules!.averagePoints, 0);
      session.submitRep(averageRep);
      await until(() => session.myInvalidReps == 1);
      expect(submitted.single.containsKey('grade'), isFalse);
      expect(session.myLastScore, isNull);
      expect(session.myScore, 0);
      expect(session.error, isNull);
    });

    test(
      'an older server gets no grade, and the session plays no game',
      () async {
        final submitted = <Map<String, dynamic>>[];
        final session = await scripted((type, payload, send) {
          if (type == 'queue.join') {
            send('match.found', {'players': players, 'duration_ms': 30000});
            send('match.start', running());
          } else if (type == 'rep.submit') {
            submitted.add(payload);
            send('rep.accepted', {
              'rep_seq': payload['rep_seq'],
              'valid_reps': 1,
              'invalid_reps': 0,
            });
            send('rep.updated', {
              'player_id': 'b',
              'valid': false,
              'reason': 'too_fast',
              'valid_reps': 2,
              'invalid_reps': 1,
            });
            send('rep.updated', {'player_id': 'b', 'valid_reps': 3});
          }
        });
        await until(() => session.roundRunning);
        session.submitRep(deep);
        await until(() => session.myReps == 1 && session.opponentReps == 3);
        // The rejected report is a miss; the one without a verdict is not.
        expect(session.opponentMisses, 1);
        expect(submitted.single.containsKey('grade'), isFalse);
        expect(session.rules, isNull);
        expect(session.myScore, 0);
        expect(session.myLastScore, isNull);
        expect(session.fever, isFalse);
        expect(session.inDanger, isFalse);
        expect(session.myBarShare, .5);
        expect(session.error, isNull);
      },
    );
  });
  test(
    'client refuses insecure public endpoint without attempting a socket',
    () async {
      final session = OnlineBattleSession(
        endpoint: Uri.parse('ws://52.78.38.225/ws/v1/battle'),
        accessToken: 'not-sent',
        character: 'mouse',
        allowInsecureLoopback: true,
      );
      addTearDown(session.dispose);
      await session.connect();
      expect(session.phase, OnlinePhase.failed);
      expect(session.connected, false);
    },
  );

  group('the setup time (P12)', () {
    /// A server whose setup time is [setup] ms and whose ready time from
    /// `match.found` is [ready] ms (long by default, so only the setup time
    /// can end a match).
    Future<(BattleServer, _Stored)> setupServer({
      int setup = 300,
      int tick = 50,
      int ready = 20000,
    }) async {
      final stored = _Stored();
      final s = BattleServer(
        authenticate: (token) => switch (token) {
          'alpha' => const BattleIdentity('a', 'Alpha'),
          'beta' => const BattleIdentity('b', 'Beta'),
          _ => null,
        },
        durationMs: 1500,
        countdownMs: 80,
        readyTimeoutMs: ready,
        setupTimeoutMs: setup,
        tickMs: tick,
        results: stored,
      );
      await s.start();
      addTearDown(s.close);
      return (s, stored);
    }

    int count(Wire wire, String type) =>
        wire.events.where((e) => e['type'] == type).length;

    /// The next setup state on [wire] whose payload passes [ok].
    Future<Map<String, dynamic>> setupState(
      Wire wire,
      bool Function(Map<String, dynamic> payload) ok,
    ) async {
      while (true) {
        final p =
            (await wire.next('match.setup_state'))['payload']
                as Map<String, dynamic>;
        if (ok(p)) return p;
      }
    }

    test("the production setup time is the protocol's 30 seconds "
        '(2026-11-29)', () async {
      final s = BattleServer(authenticate: (_) => null);
      expect(s.setupTimeoutMs, battleSetupTimeout.inMilliseconds);
      expect(s.setupTimeoutMs, 30000);
      await s.close();
    });

    test('both setups open: each player has the whole setup time, running '
        'for both, in the setup state', () async {
      final (s, _) = await setupServer(setup: 2000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      final both = await setupState(a, (p) => p['setup_left_ms'] != null);
      final left = both['setup_left_ms'] as Map;
      expect(left.keys, unorderedEquals(['a', 'b']));
      // The whole time, less the milliseconds before the message went out.
      for (final ms in left.values) {
        expect(ms, inInclusiveRange(1950, 2000));
      }
      expect(both['setup_running_ids'], unorderedEquals(['a', 'b']));
      final at = both['setup_at_ms'] as int;
      expect(both['setup_deadline_ms'], at + (left['a'] as int));
    });

    test("a ready player's setup time stands still and runs again when "
        'they are no longer ready (2026-11-29)', () async {
      final (s, _) = await setupServer(setup: 3000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      await setupState(b, (p) => p['setup_left_ms'] != null);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      a.send('match.ready', {'ready': true});
      final paused = await setupState(
        b,
        (p) => (p['setup_running_ids'] as List?)?.length == 1,
      );
      expect(paused['setup_running_ids'], ['b']);
      final aLeft = paused['setup_left_ms']['a'] as int;
      expect(aLeft, inInclusiveRange(2400, 2750));
      // Only b's time ends the match now.
      expect(paused['setup_deadline_ms'], greaterThan(paused['setup_at_ms']));
      await Future<void>.delayed(const Duration(milliseconds: 600));
      a.send('match.ready', {'ready': false});
      final again = await setupState(
        b,
        (p) => (p['setup_running_ids'] as List?)?.length == 2,
      );
      // a's time did not run while ready.
      expect(again['setup_left_ms']['a'], aLeft);
      expect(again['setup_running_ids'], unorderedEquals(['a', 'b']));
      expect(count(a, 'match.cancelled'), 0);
    });

    test('green before the hold that sends ready stops the time at once; '
        'losing it lets the time run again (2026-11-29)', () async {
      final (s, _) = await setupServer(setup: 3000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      await setupState(b, (p) => p['setup_left_ms'] != null);
      a.send('match.setup_ok', {'ok': true});
      final green = await setupState(
        b,
        (p) => (p['setup_running_ids'] as List?)?.length == 1,
      );
      expect(green['setup_running_ids'], ['b']);
      final aLeft = green['setup_left_ms']['a'] as int;
      // Ready after the hold keeps it stopped; green lost while ready too.
      a.send('match.ready', {'ready': true});
      await a.next('match.ready_state');
      a.send('match.setup_ok', {'ok': false});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      a.send('match.ready', {'ready': false});
      final running = await setupState(
        b,
        (p) => (p['setup_running_ids'] as List?)?.length == 2,
      );
      expect(running['setup_left_ms']['a'], aLeft);
      expect(count(a, 'match.cancelled'), 0);
    });

    test('with both clocks paused and ready never coming, the server ends '
        'the setup at three setup times: setup_timeout (2026-11-30)', () async {
      final (s, _) = await setupServer(setup: 300);
      expect(s.setupLimitMs, 900);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      final both = await setupState(a, (p) => p['setup_at_ms'] != null);
      final opened = both['setup_at_ms'] as int;
      // Both green, then the hold that sends ready stalls on both phones.
      a.send('match.setup_ok', {'ok': true});
      b.send('match.setup_ok', {'ok': true});
      final paused = await setupState(
        a,
        (p) => (p['setup_running_ids'] as List?)?.isEmpty ?? false,
      );
      expect(paused['setup_deadline_ms'], isNull);
      // Past every player's own time, the match still waits.
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(count(a, 'match.cancelled'), 0);
      final cancelled = await a.next('match.cancelled');
      expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
      expect(
        cancelled['payload']['ended_at_ms'],
        greaterThanOrEqualTo(opened + 900),
      );
      expect((await b.next('match.cancelled'))['payload'], cancelled['payload']);
    });

    test('one player ready and the other green, with ready never coming, '
        'also ends at the setup limit (2026-11-30)', () async {
      final (s, _) = await setupServer(setup: 300);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      final both = await setupState(a, (p) => p['setup_at_ms'] != null);
      final opened = both['setup_at_ms'] as int;
      a.send('match.ready', {'ready': true});
      b.send('match.setup_ok', {'ok': true});
      final cancelled = await b.next('match.cancelled');
      expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
      expect(
        cancelled['payload']['ended_at_ms'],
        greaterThanOrEqualTo(opened + 900),
      );
    });

    test('match.setup_ok needs a bool and a match being prepared', () async {
      final (s, _) = await setupServer();
      final (a, _) = await paired(s);
      a.send('match.setup_ok', {'ok': 'yes'});
      final error = await a.next('error');
      expect(error['payload']['code'], 'INVALID_STATE');
    });

    test("with one player ready, the match ends when the other player's "
        'time runs out: setup_timeout, not before', () async {
      final (s, _) = await setupServer(setup: 600);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      final both = await setupState(a, (p) => p['setup_at_ms'] != null);
      final opened = both['setup_at_ms'] as int;
      a.send('match.ready', {'ready': true});
      final cancelled = await b.next('match.cancelled');
      expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
      expect(
        cancelled['payload']['ended_at_ms'],
        greaterThanOrEqualTo(opened + 600),
      );
    });

    test('a player ready the whole time has no deadline of their own: with '
        'both ready the match starts however long it took', () async {
      final (s, _) = await setupServer(setup: 500);
      final (a, b) = await paired(s);
      a.send('match.ready', {'ready': true});
      a.send('match.setup', {});
      b.send('match.setup', {});
      final both = await setupState(b, (p) => p['setup_left_ms'] != null);
      expect(both['setup_running_ids'], ['b']);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      b.send('match.ready', {'ready': true});
      await a.next('match.start');
      expect(count(a, 'match.cancelled'), 0);
    });

    test('the setup time counts from both setups open, not from '
        'match.found', () async {
      final (s, _) = await setupServer();
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      final first = await b.next('match.setup_state');
      expect(first['payload']['setup_player_ids'], ['a']);
      expect(first['payload']['setup_deadline_ms'], isNull);
      expect((await a.next('match.setup_state'))['payload'], first['payload']);
      // Past the setup time with one setup open: the match waits.
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(count(a, 'match.cancelled'), 0);
      final opened = s.now;
      b.send('match.setup', {});
      final both = await a.next('match.setup_state');
      expect(both['payload']['setup_player_ids'], unorderedEquals(['a', 'b']));
      final deadline = both['payload']['setup_deadline_ms'] as int;
      expect(deadline - opened, inInclusiveRange(300, 550));
      final cancelled = await a.next('match.cancelled');
      expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
      expect(
        cancelled['payload']['ended_at_ms'],
        greaterThanOrEqualTo(deadline),
      );
    });

    test('both ready just before the setup time ends: the match starts and '
        'is not cancelled', () async {
      final (s, _) = await setupServer(setup: 2000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      await a.next('match.setup_state');
      await a.next('match.setup_state');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      a.send('match.ready', {'ready': true});
      b.send('match.ready', {'ready': true});
      await a.next('match.start');
      await b.next('match.start');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(count(a, 'match.cancelled'), 0);
      expect(count(b, 'match.cancelled'), 0);
    });

    test('both setups open just before the ready time ends: the announced '
        'setup deadline replaces it, and both ready after the ready time '
        'start the match', () async {
      final (s, _) = await setupServer(ready: 1500, setup: 3000);
      final (a, b) = await paired(s);
      final found = s.now;
      a.send('match.setup', {});
      await Future<void>.delayed(const Duration(milliseconds: 700));
      b.send('match.setup', {});
      await a.next('match.setup_state');
      final both = await a.next('match.setup_state');
      final deadline = both['payload']['setup_deadline_ms'] as int;
      expect(deadline, greaterThan(found + 1500));
      // Past the ready time, before the setup deadline: still preparing.
      while (s.now < found + 1700) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(s.now, lessThan(deadline));
      expect(count(a, 'match.cancelled'), 0);
      a.send('match.ready', {'ready': true});
      b.send('match.ready', {'ready': true});
      await a.next('match.start');
      await b.next('match.start');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(count(a, 'match.cancelled'), 0);
      expect(count(b, 'match.cancelled'), 0);
    });

    test('both setups open just before the ready time ends and nobody gets '
        'ready: setup_timeout at the announced deadline, once, never '
        'ready_timeout', () async {
      final (s, stored) = await setupServer(ready: 1500, setup: 3000);
      final (a, b) = await paired(s);
      final found = s.now;
      a.send('match.setup', {});
      await Future<void>.delayed(const Duration(milliseconds: 700));
      b.send('match.setup', {});
      await a.next('match.setup_state');
      final deadline =
          (await a.next('match.setup_state'))['payload']['setup_deadline_ms']
              as int;
      expect(deadline, greaterThan(found + 1500));
      final forA = await a.next('match.cancelled');
      final forB = await b.next('match.cancelled');
      for (final cancelled in [forA, forB]) {
        expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
        expect(
          cancelled['payload']['ended_at_ms'],
          greaterThanOrEqualTo(deadline),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(count(a, 'match.cancelled'), 1);
      expect(count(b, 'match.cancelled'), 1);
      expect(stored.calls, isEmpty);
    });

    test('until both setups are open the ready time still ends the match as '
        'ready_timeout', () async {
      final (s, _) = await setupServer(ready: 300, setup: 2000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      final cancelled = await b.next('match.cancelled');
      expect(cancelled['payload']['reason'], 'ready_timeout');
      expect(count(b, 'match.cancelled'), 1);
    });

    test('requests follow the same rule before any check: a ready after the '
        'ready time but before the setup deadline starts the match; with one '
        'setup open it is too late', () async {
      // No deadline check runs during these tests: only requests can end them.
      // The first half guards against a wrong fix that would put the ready
      // deadline back into request handling; the second half fails on the
      // code before the fix.
      final (s, _) = await setupServer(ready: 1000, setup: 3000, tick: 60000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      await a.next('match.setup_state');
      await a.next('match.setup_state');
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      a.send('match.ready', {'ready': true});
      b.send('match.ready', {'ready': true});
      await a.next('match.start');
      expect(count(a, 'match.cancelled'), 0);

      final (s2, _) = await setupServer(ready: 300, setup: 2000, tick: 60000);
      final (c, d) = await paired(s2);
      c.send('match.setup', {});
      await d.next('match.setup_state');
      await Future<void>.delayed(const Duration(milliseconds: 500));
      d.send('match.setup', {});
      expect((await d.next('error'))['payload']['code'], 'INVALID_STATE');
      final cancelled = await c.next('match.cancelled');
      expect(cancelled['payload']['reason'], 'ready_timeout');
      expect(count(c, 'match.start'), 0);
    });

    test('one ready, then the setup time ends: both are told once, nobody '
        'wins or loses, and nothing is stored', () async {
      final (s, stored) = await setupServer();
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      a.send('match.ready', {'ready': true});
      await b.next('match.ready_state');
      final forA = await a.next('match.cancelled');
      final forB = await b.next('match.cancelled');
      for (final cancelled in [forA, forB]) {
        expect(cancelled['payload'].keys, {'reason', 'ended_at_ms'});
        expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
      }
      // A late ready, a leave and a lost connection change nothing.
      b.send('match.ready', {'ready': true});
      expect((await b.next('error'))['payload']['code'], 'INVALID_STATE');
      a.send('match.leave', {'reason': 'user_exit'});
      await a.next('request.accepted');
      await b.close();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(count(a, 'match.cancelled'), 1);
      expect(count(a, 'match.finished'), 0);
      a.send('match.resume', {});
      final snapshot = (await a.next('match.snapshot'))['payload'];
      expect(snapshot['status'], 'cancelled');
      expect(snapshot['result']['reason'], battleSetupTimeoutReason);
      expect(snapshot['scores']['a']['valid_reps'], 0);
      expect(stored.calls, isEmpty);
    });

    test('a ready or setup that comes after the deadline, before any check, '
        'cancels the match instead of starting it', () async {
      // No deadline check runs during this test: only the request can end it.
      final (s, _) = await setupServer(setup: 200, tick: 60000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      await a.next('match.setup_state');
      await a.next('match.setup_state');
      a.send('match.ready', {'ready': true});
      await a.next('match.ready_state');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(count(a, 'match.cancelled'), 0);
      b.send('match.ready', {'ready': true});
      expect((await b.next('error'))['payload']['code'], 'INVALID_STATE');
      final cancelled = await a.next('match.cancelled');
      expect(cancelled['payload']['reason'], battleSetupTimeoutReason);
      expect(count(a, 'match.start'), 0);
      expect(count(b, 'match.start'), 0);
    });

    test('a setup sent again after the deadline also cancels, once', () async {
      final (s, _) = await setupServer(setup: 200, tick: 60000);
      final (a, b) = await paired(s);
      a.send('match.setup', {});
      b.send('match.setup', {});
      await b.next('match.setup_state');
      await b.next('match.setup_state');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      a.send('match.setup', {});
      expect((await a.next('error'))['payload']['code'], 'INVALID_STATE');
      await b.next('match.cancelled');
      a.send('match.setup', {});
      await a.next('error');
      expect(count(b, 'match.cancelled'), 1);
    });

    test('after a setup timeout both join again and get a new match', () async {
      final (s, _) = await setupServer();
      final (a, b) = await paired(s);
      final firstMatch = a.match;
      a.send('match.setup', {});
      b.send('match.setup', {});
      await a.next('match.cancelled');
      await b.next('match.cancelled');
      a.match = b.match = null;
      a.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'mouse'});
      b.send('queue.join', {'exercise': 'push_up', 'avatar_id': 'bear'});
      final found = await a.next('match.found');
      await b.next('match.found');
      expect(found['match_id'], isNot(firstMatch));
      expect(rosterIds(found), unorderedEquals(['a', 'b']));
    });

    test(
      'a snapshot carries the setup state; a setup open twice is one',
      () async {
        final (s, _) = await setupServer(setup: 5000);
        final (a, b) = await paired(s);
        a.send('match.setup', {});
        await b.next('match.setup_state');
        a.send('match.setup', {});
        await a.next('request.accepted');
        await a.next('request.accepted');
        expect(count(b, 'match.setup_state'), 1);
        b.send('match.resume', {});
        final snapshot = (await b.next('match.snapshot'))['payload'];
        expect(snapshot['setup_player_ids'], ['a']);
        expect(snapshot['setup_deadline_ms'], isNull);
      },
    );

    test('match.setup takes no fields and only while preparing', () async {
      final (s, _) = await setupServer(setup: 5000);
      final (a, b) = await paired(s);
      a.send('match.setup', {'camera': 'on'});
      expect((await a.next('error'))['payload']['code'], 'INVALID_PAYLOAD');
      await ready(a, b);
      a.send('match.setup', {});
      expect((await a.next('error'))['payload']['code'], 'INVALID_STATE');
    });

    test(
      'two apps: the setup time counts on both, its end cancels both as '
      'a setup timeout with no outcome, and new sessions match again',
      () async {
        final (s, _) = await setupServer(setup: 400);
        final endpoint = Uri.parse('ws://127.0.0.1:${s.port}/ws/v1/battle');
        OnlineBattleSession open(String token) {
          final session = OnlineBattleSession(
            endpoint: endpoint,
            accessToken: token,
            allowInsecureLoopback: true,
          );
          addTearDown(session.dispose);
          return session;
        }

        final a = open('alpha'), b = open('beta');
        await a.connect();
        await until(() => a.phase == OnlinePhase.queued);
        await b.connect();
        await until(
          () =>
              a.phase == OnlinePhase.preparing &&
              b.phase == OnlinePhase.preparing,
        );
        a.setupOpened();
        b.setupOpened();
        await until(
          () => a.setupDeadlineMs != null && b.setupDeadlineMs != null,
        );
        expect(a.setupDeadlineMs, b.setupDeadlineMs);
        expect(a.setupSecondsLeft, inInclusiveRange(0, 1));
        await until(() => a.terminal && b.terminal);
        for (final session in [a, b]) {
          expect(session.phase, OnlinePhase.cancelled);
          expect(session.setupTimedOut, isTrue);
          expect(session.outcome, isNull);
          expect(session.error, isNull);
          expect(session.setupSecondsLeft, isNull);
        }
        // 다시 매칭 in the app opens a new session from the lobby.
        final again = [open('alpha'), open('beta')];
        await again[0].connect();
        await until(() => again[0].phase == OnlinePhase.queued);
        await again[1].connect();
        await until(
          () =>
              again.every((session) => session.phase == OnlinePhase.preparing),
        );
        expect(again[0].matchId, isNot(a.matchId));
      },
    );
  });
}

/// Records what the battle server stores, to show a cancel stores nothing.
class _Stored implements BattleResultStore {
  final calls = <String>[];
  @override
  Future<void> started(String matchId, int startAtMs, List<String> ids) async =>
      calls.add('started');
  @override
  Future<void> finished(Map<String, dynamic> result) async =>
      calls.add('finished');
  @override
  Future<void> voided(String matchId, String reason) async =>
      calls.add('voided');
  @override
  Future<Map<String, Set<String>>> recover(int bootedAtMs) async => {};
}

/// A battle server from before W3, as far as joining goes: it knows only
/// the avatar ids and refuses anything else with INVALID_AVATAR. With
/// [refuseAll] it refuses every join.
class _OldServer {
  _OldServer(this._http, this.refuseAll);

  final HttpServer _http;
  final bool refuseAll;
  final _sockets = <WebSocket>[];

  /// The avatar_id of every queue.join, in order.
  final joins = <String?>[];

  int get port => _http.port;

  static Future<_OldServer> start({bool refuseAll = false}) async {
    final http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final server = _OldServer(http, refuseAll);
    http.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      server._sockets.add(socket);
      void send(String type, Map<String, dynamic> payload, [Object? rid]) =>
          socket.add(
            jsonEncode({
              'v': 1,
              'type': type,
              'request_id': ?rid,
              'server_time_ms': DateTime.now().millisecondsSinceEpoch,
              'payload': payload,
            }),
          );
      send('session.welcome', {'player_id': 'a'});
      socket.listen((raw) {
        final m = jsonDecode(raw as String) as Map<String, dynamic>;
        if (m['type'] != 'queue.join') return;
        final id = (m['payload'] as Map)['avatar_id'] as String?;
        server.joins.add(id);
        final known = id != null && RegExp(r'^avatar_\d\d$').hasMatch(id);
        if (refuseAll || !known) {
          send('error', {
            'code': 'INVALID_AVATAR',
            'retryable': false,
          }, m['request_id']);
        } else {
          send('queue.joined', {'queue_id': 'q1'}, m['request_id']);
        }
      });
    });
    return server;
  }

  /// Drops every connection, as a network hiccup does.
  Future<void> dropAll() async {
    for (final socket in _sockets) {
      await socket.close();
    }
    _sockets.clear();
  }

  Future<void> close() async {
    await dropAll();
    await _http.close(force: true);
  }
}
