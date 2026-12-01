import 'dart:convert';

import '../models/character_rig.dart';
import 'character_idle_rig_data.dart';
import 'character_motion.dart';

/// Which idle motion a character makes (A18 spec 2): [select] where it
/// stands alone (캐릭터 선택, 친구 대기, 매칭 대기, ...), with the one-two of
/// GYM마우스 and 그루; [stage] where two face each other (the battle stage,
/// MATCH FOUND, the result scenes, the tutorial's stage), without it.
enum IdleKind { select, stage }

/// The idle motions of the parts (A18 spec 2), read once from
/// [characterIdleRigJson]: for GYM마우스, 그루, 곰탱이 and 펭뚱이 a [select]
/// and a [stage] motion in the home rig's form, so a frame is a pose table
/// `CharacterFigurePainter` draws as it draws home's exercise. 물렁범 and
/// RepBot have none: they keep the W3 idle motion of the whole picture.
class CharacterIdleRig {
  const CharacterIdleRig({
    required this.version,
    required this.extendsVersion,
    required this.motions,
  });

  /// Reads a rig in the `idle_rig.json` format; anything malformed throws a
  /// [FormatException].
  factory CharacterIdleRig.parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('the idle rig is not a JSON object');
    }
    return _read('idle rig', () {
      final characters = decoded['characters'] as Map<String, dynamic>;
      return CharacterIdleRig(
        version: decoded['version'] as String,
        extendsVersion: decoded['extends'] as String,
        motions: {
          for (final MapEntry(key: id, value: kinds) in characters.entries)
            id: {
              for (final MapEntry(key: kind, value: json)
                  in (kinds as Map<String, dynamic>).entries)
                IdleKind.values.byName(kind): CharacterIdleRigMotion._fromJson(
                  id,
                  IdleKind.values.byName(kind),
                  json as Map<String, dynamic>,
                ),
            },
        },
      );
    });
  }

  /// The app's idle motions, read from [characterIdleRigJson] on first use.
  static final standard = CharacterIdleRig.parse(characterIdleRigJson);

  /// idle-rig-1.
  final String version;

  /// The W3 rig version it draws on (w3-rig-2).
  final String extendsVersion;

  /// Character id -> its motions by kind.
  final Map<String, Map<IdleKind, CharacterIdleRigMotion>> motions;

  /// [characterId]'s [kind] motion, or null for a character that keeps the
  /// W3 idle motion (물렁범, RepBot) or an unknown id.
  CharacterIdleRigMotion? motionOf(String characterId, IdleKind kind) =>
      motions[characterId]?[kind];

  /// [motionOf] for the id the W3 rig draws: an unknown id draws the
  /// default character (`mouse`), so it idles as the default does.
  CharacterIdleRigMotion? motionFor(String characterId, IdleKind kind) =>
      motionOf(CharacterRig.standard.art(characterId).id, kind);
}

/// One character's idle motion of one kind: its key poses and timetable.
class CharacterIdleRigMotion {
  CharacterIdleRigMotion({
    required this.characterId,
    required this.kind,
    required this.motion,
    required this.keyPoses,
  });

  factory CharacterIdleRigMotion._fromJson(
    String characterId,
    IdleKind kind,
    Map<String, dynamic> json,
  ) {
    return _read('"$characterId" ${kind.name}', () {
      final motion = CharacterMotion.fromJson(
        json['motion'] as Map<String, dynamic>,
      );
      final keyPoses = readKeyPoses(json['keyposes'] as Map<String, dynamic>);
      motion.checkKeyPoses(keyPoses);
      // An idle motion moves the parts only; a move of the whole picture
      // would be dropped by [frameAt], so it is refused.
      if (motion.global.isNotEmpty) {
        throw const FormatException('an idle motion moves the parts only');
      }
      return CharacterIdleRigMotion(
        characterId: characterId,
        kind: kind,
        motion: motion,
        keyPoses: keyPoses,
      );
    });
  }

  final String characterId;
  final IdleKind kind;
  final CharacterMotion motion;
  final Map<String, RigPoseTable> keyPoses;

  /// The pose [tMs] ms into the motion (it loops).
  CharacterIdlePose frameAt(double tMs) {
    final frame = motion.frameAt(tMs, keyPoses);
    return CharacterIdlePose(
      pose: frame.pose,
      expression: frame.expression,
      flags: motion.flags,
    );
  }

  /// The one pose shown when the device asks for less motion.
  late final CharacterIdlePose rest = CharacterIdlePose(
    pose: keyPoses[motion.restKey]!,
    expression: motion.restExpression,
    flags: motion.flags,
  );
}

/// What a frame of an idle motion gives the painter: the pose table, the
/// expression and the motion's flags. It moves the parts only; the picture
/// as a whole stays where its feet are.
class CharacterIdlePose {
  const CharacterIdlePose({
    required this.pose,
    required this.expression,
    required this.flags,
  });

  final RigPoseTable pose;
  final String expression;
  final Set<String> flags;
}

T _read<T>(String where, T Function() read) {
  try {
    return read();
  } on TypeError catch (error) {
    throw FormatException('$where: $error');
  } on ArgumentError catch (error) {
    // An unknown kind in IdleKind.values.byName.
    throw FormatException('$where: ${error.message}');
  }
}
