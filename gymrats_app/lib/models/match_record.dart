import 'exercise_type.dart';
import 'feedback_summary.dart';
import 'game_score.dart';

/// How a battle ended for the user.
enum MatchOutcome {
  win('승'),
  lose('패'),
  draw('무');

  const MatchOutcome(this.label);

  /// Short label for the result badge.
  final String label;
}

/// A finished battle, seen from the user's side.
class MatchRecord {
  const MatchRecord({
    required this.exercise,
    required this.opponentName,
    required this.myReps,
    required this.opponentReps,
    this.myScore,
    this.opponentScore,
    this.playedAt,
    this.id,
    this.decidedOutcome,
    this.gameEnd,
    this.feedbackSummary,
    this.isOnline,
    this.opponentLeft = false,
    this.endedEarly = false,
  });

  final ExerciseType exercise;

  /// e.g. "RepBot".
  final String opponentName;

  /// Reps counted for the user.
  final int myReps;

  /// Reps counted for the opponent.
  final int opponentReps;

  /// The user's game score; null for a battle saved before scores were kept.
  final int? myScore;

  /// The opponent's game score; null like [myScore].
  final int? opponentScore;

  /// When the battle ended; null for sample data that has no time.
  final DateTime? playedAt;

  // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
  /// The server's id for this battle, used to load its feedback; null for a
  /// battle not stored yet.
  final int? id;

  /// The outcome the server stored. An online forfeit or disconnect is a
  /// loss whatever the reps, so it wins over [myReps] and [opponentReps].
  final MatchOutcome? decidedOutcome;

  /// How the battle stopped: a battle just played sets it for its upload,
  /// and a stored one reads it back (KO or time up). Null when it ended
  /// another way (an online forfeit or disconnect) or is not known.
  final GameEnd? gameEnd;

  /// Whether it was an online 1v1 (true) or a battle against the bot
  /// (false); null when the server did not say.
  final bool? isOnline;

  /// An online battle won because the opponent forfeited or dropped out; the
  /// result screen then says so instead of the score gap.
  final bool opponentLeft;

  /// An online battle ended because a player forfeited or dropped out, won
  /// or lost: a battle with no form report then says why (2026-11-29).
  final bool endedEarly;

  /// The battle's one-line form feedback; null when none was stored, e.g.
  /// for a battle saved before feedback was kept.
  final FeedbackSummary? feedbackSummary;

  bool get hasFeedback => feedbackSummary != null;

  /// Whether the battle kept both game scores; otherwise it shows its reps.
  bool get hasScores => myScore != null && opponentScore != null;

  /// The stored outcome; otherwise more reps wins and the same count is a
  /// draw.
  MatchOutcome get outcome =>
      decidedOutcome ??
      switch (myReps.compareTo(opponentReps)) {
        > 0 => MatchOutcome.win,
        < 0 => MatchOutcome.lose,
        _ => MatchOutcome.draw,
      };
}
