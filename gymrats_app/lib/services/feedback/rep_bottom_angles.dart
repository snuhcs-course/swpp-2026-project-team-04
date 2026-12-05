import 'dart:math' as math;

import '../../models/form_report.dart';
import 'form_analyzer.dart';

/// The joint angle at the bottom of each counted rep (A20 spec 4.4, 4.5):
/// how far the body folded each time, and whether it folded alike.
///
/// A rep's window runs from the rep before it (any rep, counted or not, so
/// a turned-down rep's motion stays its own) to the rep itself; the first
/// rep's from the start of the round. Its bottom angle is the least value
/// in that window's samples. Only counted reps with a value are kept.
abstract final class RepBottomAngles {
  /// Fewer reps with an angle than this, and the screen says the part was
  /// not seen.
  static const fewest = 3;

  /// Spreads of this many degrees or less are "alike" (user, 2026-12-01; one
  /// value for the hip and the elbow).
  static const evenSpread = 30.0;

  /// Each judged rep in time order with the samples of its window: after
  /// the rep before it, up to and with the rep itself.
  static List<(RepRecord, List<FormSample>)> windows(FormReport report) {
    final reps = [...report.reps]..sort((a, b) => a.at.compareTo(b.at));
    final samples = [...report.samples]..sort((a, b) => a.at.compareTo(b.at));
    final windows = <(RepRecord, List<FormSample>)>[];
    Duration? from;
    for (final rep in reps) {
      final start = from;
      windows.add((
        rep,
        [
          for (final s in samples)
            if ((start == null || s.at > start) && s.at <= rep.at) s,
        ],
      ));
      from = rep.at;
    }
    return windows;
  }

  /// The least of [values] that are present; null when none is.
  static double? _least(Iterable<double?> values) {
    final present = values.whereType<double>();
    return present.isEmpty ? null : present.reduce(math.min);
  }

  /// The hip's bottom angle (shoulder–hip–knee) of each counted squat rep,
  /// and their range; null with fewer than [fewest] reps that have one.
  static RepAngleRange? hip(FormReport report) {
    final bottoms = [
      for (final (rep, window) in windows(report))
        if (rep.valid) ?_least(window.map((s) => s.hipAngle)),
    ];
    return bottoms.length < fewest ? null : RepAngleRange(bottoms);
  }

  /// The elbow's bottom angle (shoulder–elbow–wrist) of each counted
  /// push-up rep: the mean of both arms' least values when both were seen,
  /// else the one arm's; with each arm's own mean. Null with fewer than
  /// [fewest] reps that have one.
  static ElbowAngleRange? elbow(FormReport report) {
    final bottoms = <double>[];
    final lefts = <double>[];
    final rights = <double>[];
    for (final (rep, window) in windows(report)) {
      if (!rep.valid) continue;
      final left = _least(window.map((s) => s.leftElbow));
      final right = _least(window.map((s) => s.rightElbow));
      if (left != null) lefts.add(left);
      if (right != null) rights.add(right);
      final bottom = left != null && right != null
          ? (left + right) / 2
          : left ?? right;
      if (bottom != null) bottoms.add(bottom);
    }
    if (bottoms.length < fewest) return null;
    double? mean(List<double> values) => values.length < fewest
        ? null
        : values.reduce((a, b) => a + b) / values.length;
    return ElbowAngleRange(
      bottoms,
      leftMean: mean(lefts),
      rightMean: mean(rights),
    );
  }
}

/// The bottom angles of the counted reps, in degrees, in rep order.
class RepAngleRange {
  RepAngleRange(List<double> bottoms) : bottoms = List.unmodifiable(bottoms) {
    assert(bottoms.isNotEmpty, 'A range needs at least one angle');
  }

  final List<double> bottoms;

  /// The deepest fold: the least angle.
  double get deepest => bottoms.reduce(math.min);

  /// The shallowest fold: the greatest angle.
  double get shallowest => bottoms.reduce(math.max);

  /// The mean, as the figure draws it.
  double get mean => bottoms.reduce((a, b) => a + b) / bottoms.length;

  /// Whether every rep folded within [RepBottomAngles.evenSpread] degrees.
  bool get even => shallowest - deepest <= RepBottomAngles.evenSpread;

  /// The reps with an angle.
  int get count => bottoms.length;
}

/// [RepAngleRange] of the elbows, with each arm's mean of its own bottom
/// angles (null for an arm seen in fewer than [RepBottomAngles.fewest]
/// reps).
class ElbowAngleRange extends RepAngleRange {
  ElbowAngleRange(super.bottoms, {this.leftMean, this.rightMean});

  final double? leftMean;
  final double? rightMean;

  /// Whether [balance], the analyzer's left-right verdict over the whole
  /// round, agrees with these arms' means as the screen shows them, in
  /// whole degrees: both shown, and the arm it names the more bent, or for
  /// [ArmBalance.even] at most [evenGap] apart. The screen says the verdict
  /// only then, so it never contradicts the numbers beside it (PR #133
  /// review).
  bool agreesWith(ArmBalance balance, {required double evenGap}) {
    final left = leftMean?.round(), right = rightMean?.round();
    if (left == null || right == null) return false;
    return switch (balance) {
      ArmBalance.even => (left - right).abs() <= evenGap,
      ArmBalance.leftDeeper => left < right,
      ArmBalance.rightDeeper => right < left,
      ArmBalance.unknown => false,
    };
  }
}
