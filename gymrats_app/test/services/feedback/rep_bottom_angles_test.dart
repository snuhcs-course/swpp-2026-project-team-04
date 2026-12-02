import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/form_report.dart';
import 'package:gymrats_app/models/rep_event.dart';
import 'package:gymrats_app/services/feedback/form_analyzer.dart';
import 'package:gymrats_app/services/feedback/rep_bottom_angles.dart';
import 'package:gymrats_app/viewmodels/feedback_viewmodel.dart';

Duration _s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

RepRecord _rep(int index, num at, {bool valid = true, double? maxDepth}) =>
    RepRecord(
      index: index,
      valid: valid,
      at: _s(at),
      reason: valid ? null : RejectReason.insufficientDepth,
      maxDepth: maxDepth,
    );

FormReport _report(
  List<RepRecord> reps,
  List<FormSample> samples, {
  ExerciseType exercise = ExerciseType.squat,
}) => FormReport(
  endedAt: DateTime.utc(2026, 11, 30, 4, 52),
  opponentName: 'RepBot',
  exercise: exercise,
  roundLength: const Duration(seconds: 30),
  reps: reps,
  samples: samples,
);

FormSample _hip(num at, double? angle) =>
    FormSample(at: _s(at), hipAngle: angle);

FormSample _arms(num at, double? left, double? right) =>
    FormSample(at: _s(at), leftElbow: left, rightElbow: right);

void main() {
  group('windows (SPEC 4.4)', () {
    test("each rep's window runs from the rep before it (any rep) to the rep "
        'itself; the first from the start', () {
      final report = _report(
        [_rep(2, 4), _rep(1, 2), _rep(3, 6, valid: false)],
        [_hip(0.5, 100), _hip(2, 90), _hip(3, 80), _hip(4, 85), _hip(5, 70)],
      );
      final windows = RepBottomAngles.windows(report);
      expect(windows.map((w) => w.$1.index), [1, 2, 3]);
      expect(windows[0].$2.map((s) => s.hipAngle), [100, 90]);
      expect(windows[1].$2.map((s) => s.hipAngle), [80, 85]);
      expect(windows[2].$2.map((s) => s.hipAngle), [70]);
    });
  });

  group('the hip (SPEC 4.4)', () {
    test("each counted rep's least angle; a turned-down rep and a rep with "
        'none seen are left out, and do not leak into the next', () {
      final report = _report(
        [
          _rep(1, 2),
          _rep(2, 4, valid: false),
          _rep(3, 6),
          _rep(4, 8),
          _rep(5, 10),
        ],
        [
          _hip(1, 120), _hip(1.5, 50), // rep 1: 50
          _hip(3, 20), // rep 2, turned down: not kept
          _hip(5, 60), _hip(5.5, 55), // rep 3: 55
          _hip(7, null), // rep 4: none seen
          _hip(9, 70), // rep 5: 70
        ],
      );
      final range = RepBottomAngles.hip(report)!;
      expect(range.bottoms, [50, 55, 70]);
      expect(range.deepest, 50);
      expect(range.shallowest, 70);
      expect(range.mean, closeTo(58.33, 0.01));
      expect(range.count, 3);
    });

    test('fewer than three reps with an angle: none', () {
      final report = _report(
        [_rep(1, 2), _rep(2, 4), _rep(3, 6)],
        [_hip(1, 50), _hip(3, 60)],
      );
      expect(RepBottomAngles.hip(report), isNull);
      expect(RepBottomAngles.fewest, 3);
    });

    test('alike up to a 30° spread, not past it', () {
      expect(RepBottomAngles.evenSpread, 30);
      expect(RepAngleRange([43, 51, 73]).even, isTrue);
      expect(RepAngleRange([43, 51, 73.5]).even, isFalse);
    });
  });

  group('the elbow (SPEC 4.5)', () {
    test("both arms seen: their least values' mean; one arm: that one; each "
        "arm's own mean", () {
      final report = _report(
        [_rep(1, 2), _rep(2, 4), _rep(3, 6), _rep(4, 8)],
        [
          _arms(1, 84, 90), _arms(1.5, 82, 96), // rep 1: (82 + 90) / 2 = 86
          _arms(3, 88, null), // rep 2: left only, 88
          _arms(5, null, 94), // rep 3: right only, 94
          _arms(7, 86, 92), // rep 4: 89
        ],
        exercise: ExerciseType.pushUp,
      );
      final range = RepBottomAngles.elbow(report)!;
      expect(range.bottoms, [86, 88, 94, 89]);
      expect(range.leftMean, closeTo((82 + 88 + 86) / 3, 1e-9));
      expect(range.rightMean, closeTo((90 + 94 + 92) / 3, 1e-9));
    });

    test('an arm seen in fewer than three reps has no mean', () {
      final report = _report(
        [_rep(1, 2), _rep(2, 4), _rep(3, 6)],
        [_arms(1, 80, 90), _arms(3, 82, null), _arms(5, 84, null)],
        exercise: ExerciseType.pushUp,
      );
      final range = RepBottomAngles.elbow(report)!;
      expect(range.leftMean, closeTo(82, 1e-9));
      expect(range.rightMean, isNull);
    });

    test('fewer than three reps with an angle: none', () {
      final report = _report(
        [_rep(1, 2), _rep(2, 4)],
        [_arms(1, 80, 90), _arms(3, 82, 92)],
        exercise: ExerciseType.pushUp,
      );
      expect(RepBottomAngles.elbow(report), isNull);
    });
  });

  group("the analyzer's left-right verdict beside the arms' means (PR #133 "
      'review)', () {
    ElbowAngleRange arms(double? left, double? right) =>
        ElbowAngleRange(const [80, 85, 90], leftMean: left, rightMean: right);
    bool agrees(ArmBalance b, double? left, double? right) =>
        arms(left, right).agreesWith(b, evenGap: 15);

    test('said only when the shown means agree with it', () {
      expect(agrees(ArmBalance.even, 87, 90), isTrue);
      expect(agrees(ArmBalance.even, 87, 102), isTrue);
      expect(agrees(ArmBalance.even, 87, 103), isFalse);
      expect(agrees(ArmBalance.leftDeeper, 90, 120), isTrue);
      expect(agrees(ArmBalance.leftDeeper, 120, 90), isFalse);
      expect(agrees(ArmBalance.rightDeeper, 120, 90), isTrue);
      expect(agrees(ArmBalance.rightDeeper, 90, 120), isFalse);
    });

    test('compared in the whole degrees the screen shows', () {
      // 88.4° and 88.2° both show as 88°: neither arm is "more bent".
      expect(agrees(ArmBalance.leftDeeper, 88.2, 88.4), isFalse);
      expect(agrees(ArmBalance.even, 88.2, 88.4), isTrue);
    });

    test("an arm shown as '—', or no verdict: nothing to say", () {
      for (final b in ArmBalance.values) {
        expect(agrees(b, 90, null), isFalse);
        expect(agrees(b, null, 90), isFalse);
      }
      expect(agrees(ArmBalance.unknown, 90, 90), isFalse);
    });
  });

  group('the view model gives the screen (FormFeedback)', () {
    test("a squat gets the hip's range, a push-up the elbow's", () {
      final squat = FormFeedback.of(
        _report(
          [_rep(1, 2), _rep(2, 4), _rep(3, 6)],
          [_hip(1, 50), _hip(3, 60), _hip(5, 55)],
        ),
      );
      expect(squat.hipRange!.bottoms, [50, 60, 55]);
      expect(squat.elbowRange, isNull);
      final pushUp = FormFeedback.of(
        _report(
          [_rep(1, 2), _rep(2, 4), _rep(3, 6)],
          [_arms(1, 80, 90), _arms(3, 82, 92), _arms(5, 84, 94)],
          exercise: ExerciseType.pushUp,
        ),
      );
      expect(pushUp.elbowRange!.bottoms, [85, 87, 89]);
      expect(pushUp.hipRange, isNull);
    });

    test('the deepest counted rep and its place among the reps', () {
      final feedback = FormFeedback.of(
        _report([
          _rep(1, 2, maxDepth: 1.2),
          _rep(2, 4, valid: false, maxDepth: 1.9),
          _rep(3, 6, maxDepth: 1.44),
          _rep(4, 8),
        ], const []),
      );
      expect(feedback.deepest, (depth: 1.44, rep: 3));
      expect(FormFeedback.of(_report([_rep(1, 2)], const [])).deepest, isNull);
    });
  });
}
