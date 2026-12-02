import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/arcade_stage.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/hold_record.dart';
import 'package:gymrats_app/services/feedback/coach_script.dart';
import 'package:gymrats_app/services/feedback/form_analyzer.dart';
import 'package:gymrats_app/services/feedback/hold_metrics.dart';
import 'package:gymrats_app/services/feedback/report_coach_line.dart';
import 'package:gymrats_app/services/feedback/report_metrics.dart';

/// A battle's numbers with [axes] as measured, [valid] counted and
/// [invalid] turned-down reps.
ReportMetrics _metrics({
  ExerciseType exercise = ExerciseType.squat,
  Map<ReportAxis, double> axes = const {},
  int valid = 24,
  int invalid = 0,
}) => ReportMetrics(
  exercise: exercise,
  roundLength: const Duration(seconds: 30),
  axes: axes,
  score: ReportMetrics.scoreOf(axes),
  activeTime: const Duration(seconds: 29),
  kcal: 4.8,
  liftedKg: 1428,
  weightKg: 70,
  weightAssumed: false,
  splitValid: [valid, 0, 0],
  splitInvalid: [invalid, 0, 0],
  rejectCounts: const [],
  pace: ReportPace.steady,
);

/// Every axis 우수 but [low], which is 부족.
Map<ReportAxis, double> _lowOnly(Iterable<ReportAxis> low) => {
  for (final axis in ReportAxis.values) axis: low.contains(axis) ? 0.3 : 0.9,
};

FormFinding _issue(String title, {String? fix}) => FormFinding(
  kind: FindingKind.issue,
  title: title,
  detail: '$title 설명',
  fix: fix,
);

const _good = FormFinding(
  kind: FindingKind.good,
  title: '자세 유지',
  detail: '경기 내내 고칠 점이 보이지 않았어요.',
);

final _seal = CoachVoice.of('seal');

String _said(List<CoachPiece> pieces) => pieces.map((p) => p.text).join();

List<String> _marked(List<CoachPiece> pieces) => [
  for (final p in pieces)
    if (p.marked) p.text,
];

void main() {
  test('24 counted, none turned down, depth 부족 (the design\'s example '
      'had tempo, taken out 12/2)', () {
    final line = ReportCoachLine.match(
      findings: const [_good],
      metrics: _metrics(axes: _lowOnly([ReportAxis.depth])),
      voice: _seal,
    );
    expect(_said(line), '24번 모두 인정받았다범! 다음엔 조금 더 깊이 앉아 보자.');
    expect(_marked(line), ['24번 모두']);
    expect(_said(line), isNot(contains('천천히')));
  });

  group('first sentence', () {
    test('a thing to fix: its title marked, then its fix as it is, and no '
        'second sentence', () {
      final line = ReportCoachLine.match(
        findings: [
          _good,
          _issue('얕은 깊이 3회', fix: '엉덩이를 무릎 높이까지 내려 보자.'),
          _issue('내려가는 속도'),
        ],
        metrics: _metrics(axes: _lowOnly([ReportAxis.depth]), invalid: 3),
        voice: _seal,
      );
      expect(_said(line), '‘얕은 깊이 3회’ 하나만 고치면 된다범! 엉덩이를 무릎 높이까지 내려 보자.');
      expect(_marked(line), ['얕은 깊이 3회']);
    });

    test('a thing to fix without a fix: its detail', () {
      final line = ReportCoachLine.match(
        findings: [_issue('후반 깊이 감소')],
        metrics: _metrics(),
        voice: _seal,
      );
      expect(_said(line), '‘후반 깊이 감소’ 하나만 고치면 된다범! 후반 깊이 감소 설명');
    });

    test('n번 모두 only with none turned down and at least 5 counted', () {
      String first(int valid, int invalid) => _said(
        ReportCoachLine.match(
          findings: const [],
          metrics: _metrics(
            axes: _lowOnly(const []),
            valid: valid,
            invalid: invalid,
          ),
          voice: _seal,
        ),
      ).split('! ').first;
      expect(first(5, 0), '5번 모두 인정받았다범');
      expect(ReportCoachLine.allCountedFrom, 5);
      expect(first(4, 0), '수고했다범');
      expect(first(24, 1), '수고했다범');
      expect(first(0, 0), '수고했다범');
    });
  });

  group('second sentence: the 부족 axis of the largest weight', () {
    String next(Iterable<ReportAxis> low, ExerciseType exercise) => _said(
      ReportCoachLine.match(
        findings: const [],
        metrics: _metrics(exercise: exercise, axes: _lowOnly(low), valid: 3),
        voice: _seal,
      ),
    ).replaceFirst('수고했다범! ', '');

    test('each axis, squat and push-up', () {
      for (final (axis, squat, pushUp) in [
        (ReportAxis.depth, '다음엔 조금 더 깊이 앉아 보자.', '다음엔 조금 더 깊이 내려가 보자.'),
        (
          ReportAxis.lateHold,
          '다음엔 후반에도 처음 속도를 지켜 보자.',
          '다음엔 후반에도 처음 속도를 지켜 보자.',
        ),
        (ReportAxis.balance, '다음엔 양팔을 고르게 써 보자.', '다음엔 양팔을 고르게 써 보자.'),
      ]) {
        expect(next([axis], ExerciseType.squat), squat, reason: '$axis');
        expect(next([axis], ExerciseType.pushUp), pushUp, reason: '$axis');
      }
    });

    test('accuracy is left out: a turned-down rep is already a thing to '
        'fix', () {
      expect(
        next([ReportAxis.accuracy], ExerciseType.squat),
        '이 자세 그대로 다음 판도 가 보자.',
      );
      expect(
        ReportCoachLine.weakest(
          _metrics(axes: _lowOnly([ReportAxis.accuracy])),
        ),
        isNull,
      );
    });

    test('nothing 부족, squat and push-up: keep the form', () {
      for (final exercise in ExerciseType.values) {
        expect(next(const [], exercise), '이 자세 그대로 다음 판도 가 보자.');
      }
    });

    test('the largest weight wins: depth, then late hold, then balance '
        '(tempo taken out 12/2)', () {
      ReportAxis? pick(List<ReportAxis> low) =>
          ReportCoachLine.weakest(_metrics(axes: _lowOnly(low)));
      expect(pick(ReportAxis.values), ReportAxis.depth);
      expect(
        pick([ReportAxis.balance, ReportAxis.lateHold]),
        ReportAxis.lateHold,
      );
      expect(pick([ReportAxis.balance]), ReportAxis.balance);
      expect(ReportAxis.values.map((a) => a.name), [
        'depth',
        'accuracy',
        'lateHold',
        'balance',
      ]);
    });

    test('an axis not measured is not 부족', () {
      expect(
        ReportCoachLine.weakest(_metrics(axes: {ReportAxis.accuracy: 1.0})),
        isNull,
      );
    });
  });

  test("each character's ending: 범, 찍, 깡, 곰, 펭; an unknown one is the "
      'mouse', () {
    for (final (id, ending) in [
      ('seal', '범'),
      ('mouse', '찍'),
      ('kangaroo', '깡'),
      ('bear', '곰'),
      ('penguin', '펭'),
      ('nobody', '찍'),
    ]) {
      final line = ReportCoachLine.match(
        findings: [_issue('손 간격', fix: '손을 어깨너비로.')],
        metrics: _metrics(),
        voice: CoachVoice.of(id),
      );
      expect(_said(line), contains('하나만 고치면 된다$ending!'), reason: id);
      final praise = ReportCoachLine.match(
        findings: const [],
        metrics: _metrics(axes: _lowOnly(const [])),
        voice: CoachVoice.of(id),
      );
      expect(_said(praise), startsWith('24번 모두 인정받았다$ending!'), reason: id);
    }
  });

  group('the hold report (SPEC 5.6)', () {
    HoldRecord hold({
      List<HoldRecordWarning> warnings = const [],
      int stars = 2,
    }) => HoldRecord(
      stage: 3,
      pose: HoldPose.plank,
      endedAt: DateTime.utc(2026, 11, 30, 4),
      held: const Duration(milliseconds: 24600),
      elapsed: const Duration(milliseconds: 26700),
      stars: stars,
      starSeconds: const [10, 20, 30],
      warnings: warnings,
      pauses: const [],
      endedByWarnings: false,
    );
    const knees = HoldRecordWarning(
      at: Duration(milliseconds: 18400),
      faultId: 'plank.kneeDown',
      words: '무릎 떼요',
    );

    for (final (warned, stars, line, marked) in [
      (false, 3, '경고 없이 별을 모두 받았다범! 다음 스테이지도 이 자세로 가 보자.', ['별을 모두']),
      (false, 2, '경고 없이 버텼다범! 세 번째 별은 30초야. 조금만 더 버텨 보자.', ['30초']),
      (
        true,
        2,
        '아깝다범! 18초쯤 ‘무릎 떼요’ 경고가 나왔어. 다음엔 그 순간을 넘겨 30초 별을 노려 보자.',
        ['‘무릎 떼요’', '30초 별'],
      ),
      (
        true,
        3,
        '좋다범! 별은 다 받았어. 18초쯤 ‘무릎 떼요’ 경고가 나왔으니 다음엔 경고 없이 끝까지 가 보자.',
        ['‘무릎 떼요’'],
      ),
    ]) {
      test('${warned ? 'a warning' : 'no warning'}, '
          '${stars == 3 ? 'every star' : 'a star left'}', () {
        final pieces = ReportCoachLine.hold(
          HoldMetrics.of(hold(warnings: warned ? [knees] : [], stars: stars)),
          _seal,
        );
        expect(_said(pieces), line);
        expect(_marked(pieces), marked);
      });
    }

    test("each character's ending", () {
      for (final (id, ending) in [('mouse', '찍'), ('bear', '곰')]) {
        expect(
          _said(
            ReportCoachLine.hold(
              HoldMetrics.of(hold(warnings: [knees])),
              CoachVoice.of(id),
            ),
          ),
          startsWith('아깝다$ending!'),
        );
      }
    });
  });

  // Phone check 12/3: the coach said the analyzer's '-요' fix.
  test('the seven issues, for every character: the user\'s sentences in '
      '반말, no "-요", the ending after each sentence', () {
    const endings = {
      'mouse': '찍',
      'kangaroo': '깡',
      'bear': '곰',
      'penguin': '펭',
      'seal': '범',
    };
    const seven = [
      (
        'imbalance',
        ExerciseType.pushUp,
        '손을 어깨 바로 아래 같은 거리에 두고, 양손에 체중을 똑같이 실어라범!',
      ),
      (
        'depth_loss',
        ExerciseType.squat,
        '지쳐도 속도를 줄이고, 매번 허벅지가 바닥과 나란해질 때까지 앉아라범!',
      ),
      ('depth_loss', ExerciseType.pushUp, '지치면 속도를 줄이더라도 매번 같은 깊이까지 내려가라범!'),
      (
        'fast_descent',
        ExerciseType.pushUp,
        '떨어지듯 내려가지 말고, 팔과 몸에 힘을 유지한 채 내려가라범!',
      ),
      ('elbow_flare', ExerciseType.pushUp, '팔꿈치를 옆이 아니라 몸통 쪽으로 접어라범!'),
      (
        'hand_width',
        ExerciseType.pushUp,
        '손을 어깨보다 조금만 넓게 짚어라범! 너무 넓으면 어깨에 부담이 커진다범!',
      ),
      ('head_lead', ExerciseType.pushUp, '고개만 숙이지 말고, 가슴과 같이 내려가라범!'),
    ];
    for (final MapEntry(key: id, value: e) in endings.entries) {
      for (final (code, exercise, sealSays) in seven) {
        final said = _said(
          ReportCoachLine.match(
            findings: [
              FormFinding(
                kind: FindingKind.issue,
                code: code,
                title: '고칠 점',
                detail: '설명이에요.',
                fix: '분석기의 문장이에요.',
              ),
            ],
            metrics: _metrics(exercise: exercise),
            voice: CoachVoice.of(id),
          ),
        );
        final reason = '$id, $code, ${exercise.name}';
        expect(
          said,
          '‘고칠 점’ 하나만 고치면 된다$e! ${sealSays.replaceAll('범!', '$e!')}',
          reason: reason,
        );
        for (final sentence in said.split(RegExp(r'(?<=[.!?])\s+'))) {
          expect(sentence, isNot(endsWith('요.')), reason: reason);
          expect(sentence, matches(RegExp('[다라]$e!\$')), reason: reason);
        }
      }
    }
  });

  // The user, 12/3: kneesDown's two sentences put the ending three times in
  // a row in 코치 한마디; joined into one, it comes twice.
  test('knees on the floor, for every character: one fix sentence, the '
      'ending twice in the whole line', () {
    for (final (id, e) in const [
      ('mouse', '찍'),
      ('kangaroo', '깡'),
      ('bear', '곰'),
      ('penguin', '펭'),
      ('seal', '범'),
    ]) {
      final said = _said(
        ReportCoachLine.match(
          findings: const [
            FormFinding(
              kind: FindingKind.issue,
              code: 'reject.kneesDown',
              title: '무릎 대고 함 2회',
              detail: '설명이에요.',
              fix: '무릎을 펴고 발끝으로 버텨요. 힘들면 횟수를 줄여요.',
            ),
          ],
          metrics: _metrics(exercise: ExerciseType.pushUp),
          voice: CoachVoice.of(id),
        ),
      );
      expect(
        said,
        '‘무릎 대고 함 2회’ 하나만 고치면 된다$e! '
        '무릎을 펴고 발끝으로 버티고, 힘들면 횟수를 줄여라$e!',
        reason: id,
      );
      expect(e.allMatches(said).length, 2, reason: id);
    }
  });
}
