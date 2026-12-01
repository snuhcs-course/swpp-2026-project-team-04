import '../../models/exercise_type.dart';
import 'coach_script.dart';
import 'form_analyzer.dart';
import 'hold_metrics.dart';
import 'report_metrics.dart';

/// 코치 한마디 of the detailed report (A20 spec 3.7): said like a person,
/// not a single name such as "정확도 100%". Made by rules only, in the voice
/// of the character that played ([CoachVoice]: its ending after a sentence
/// in '다', and '!').
///
/// - **First sentence**, the battle's biggest fact:
///   - with a thing to fix: "‘{its title}’ 하나만 고치면 된다범!", the title
///     marked, then that issue's fix (or its detail) as it is;
///   - else with no rep turned down and at least [allCountedFrom] counted:
///     "{n}번 모두 인정받았다범!", "{n}번 모두" marked;
///   - else "수고했다범!".
/// - **Second sentence**, only without a thing to fix: what to do next
///   time for the 부족 axis of the largest weight (accuracy left out: a
///   turned-down rep is already a thing to fix), or, with none, to keep the
///   form.
abstract final class ReportCoachLine {
  /// Counted reps from which "n번 모두" is said.
  static const allCountedFrom = 5;

  /// The line for a battle with [findings] (the analyzer's, in its order)
  /// and [metrics], in [voice].
  static List<CoachPiece> match({
    required List<FormFinding> findings,
    required ReportMetrics metrics,
    required CoachVoice voice,
  }) {
    final issue = findings
        .where((f) => f.kind == FindingKind.issue)
        .firstOrNull;
    if (issue != null) {
      return [
        const CoachPiece('‘'),
        CoachPiece(issue.title, marked: true),
        CoachPiece(
          '’ ${voice.exclaim('하나만 고치면 된다')} ${issue.fix ?? issue.detail}',
        ),
      ];
    }
    final valid = metrics.validReps;
    final first = metrics.invalidReps == 0 && valid >= allCountedFrom
        ? [
            CoachPiece('$valid번 모두', marked: true),
            CoachPiece(' ${voice.exclaim('인정받았다')}'),
          ]
        : [CoachPiece(voice.exclaim('수고했다'))];
    return [...first, ...next(metrics)];
  }

  /// The 부족 axis the second sentence speaks of: the one of the largest
  /// weight, accuracy left out; null when none is 부족.
  static ReportAxis? weakest(ReportMetrics metrics) {
    final low = [
      for (final axis in ReportAxis.values)
        if (axis != ReportAxis.accuracy &&
            metrics.statusOf(axis) == ReportStatus.low)
          axis,
    ]..sort((a, b) => b.weight.compareTo(a.weight));
    return low.firstOrNull;
  }

  /// The second sentence, with a space before it.
  static List<CoachPiece> next(ReportMetrics metrics) {
    final pushUp = metrics.exercise == ExerciseType.pushUp;
    final go = pushUp ? '내려가 보자.' : '앉아 보자.';
    return switch (weakest(metrics)) {
      ReportAxis.tempo => [
        const CoachPiece(' 다음엔 내려갈 때 조금만 더 '),
        const CoachPiece('천천히', marked: true),
        CoachPiece(' $go'),
      ],
      ReportAxis.depth => [CoachPiece(' 다음엔 조금 더 깊이 $go')],
      ReportAxis.lateHold => [const CoachPiece(' 다음엔 후반에도 처음 속도를 지켜 보자.')],
      ReportAxis.balance => [const CoachPiece(' 다음엔 양팔을 고르게 써 보자.')],
      ReportAxis.accuracy ||
      null => [const CoachPiece(' 이 자세 그대로 다음 판도 가 보자.')],
    };
  }

  /// The hold report's line (A20 spec 5.6), in [voice]: with no warning,
  /// every star got or the next star's seconds; with a warning, when the
  /// first one came and its words, then the next star or keeping clear to
  /// the end. Marked: the stars, the seconds and the warning's words. The
  /// numbers and the star's name follow [HoldMetrics] as before.
  static List<CoachPiece> hold(HoldMetrics metrics, CoachVoice voice) {
    final record = metrics.record;
    final next = metrics.nextStar;
    final warnings = record.warnings;
    String seconds(int star) => '${record.starSeconds[star - 1]}초';
    if (warnings.isEmpty) {
      if (next == null) {
        return [
          const CoachPiece('경고 없이 '),
          const CoachPiece('별을 모두', marked: true),
          CoachPiece(' ${voice.exclaim('받았다')} 다음 스테이지도 이 자세로 가 보자.'),
        ];
      }
      return [
        CoachPiece(
          '${voice.exclaim('경고 없이 버텼다')} '
          '${HoldMetrics.starWords(next.star)}은 ',
        ),
        CoachPiece(seconds(next.star), marked: true),
        const CoachPiece('야. 조금만 더 버텨 보자.'),
      ];
    }
    final first = warnings.first;
    final when = '${first.at.inSeconds}초쯤 ';
    final words = CoachPiece('‘${first.words}’', marked: true);
    if (next == null) {
      return [
        CoachPiece('${voice.exclaim('좋다')} 별은 다 받았어. $when'),
        words,
        const CoachPiece(' 경고가 나왔으니 다음엔 경고 없이 끝까지 가 보자.'),
      ];
    }
    return [
      CoachPiece('${voice.exclaim('아깝다')} $when'),
      words,
      const CoachPiece(' 경고가 나왔어. 다음엔 그 순간을 넘겨 '),
      CoachPiece('${seconds(next.star)} 별', marked: true),
      const CoachPiece('을 노려 보자.'),
    ];
  }
}
