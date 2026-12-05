import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/models/exercise_type.dart';
import 'package:gymrats_app/models/feedback_summary.dart';
import 'package:gymrats_app/models/game_score.dart';
import 'package:gymrats_app/models/match_record.dart';

void main() {
  MatchRecord record(int myReps, int opponentReps) => MatchRecord(
    exercise: ExerciseType.pushUp,
    opponentName: 'RepBot',
    myReps: myReps,
    opponentReps: opponentReps,
  );

  test('more reps wins, fewer loses, the same count is a draw', () {
    expect(record(24, 19).outcome, MatchOutcome.win);
    expect(record(19, 24).outcome, MatchOutcome.lose);
    expect(record(20, 20).outcome, MatchOutcome.draw);
  });

  // AI-generated with Claude Code (Opus 5.5), 2026-10-21, reviewed by Jinyoung Park
  test('a stored outcome wins over the reps, e.g. a forfeit', () {
    const forfeit = MatchRecord(
      exercise: ExerciseType.pushUp,
      opponentName: '진영',
      myReps: 20,
      opponentReps: 3,
      decidedOutcome: MatchOutcome.lose,
    );
    expect(forfeit.outcome, MatchOutcome.lose);
  });

  test('how the game stopped is kept; a record from elsewhere has none', () {
    expect(record(1, 2).gameEnd, isNull);
    const ko = MatchRecord(
      exercise: ExerciseType.pushUp,
      opponentName: 'RepBot',
      myReps: 5,
      opponentReps: 1,
      gameEnd: GameEnd.ko,
    );
    expect(ko.gameEnd, GameEnd.ko);
  });

  test('bot or online is unknown unless the server said', () {
    expect(record(1, 2).isOnline, isNull);
    expect(record(1, 2).opponentLeft, isFalse);
    expect(record(1, 2).endedEarly, isFalse);
    const online = MatchRecord(
      exercise: ExerciseType.squat,
      opponentName: '우현',
      myReps: 5,
      opponentReps: 1,
      isOnline: true,
    );
    expect(online.isOnline, isTrue);
  });

  test('a battle has scores only when it kept both', () {
    expect(record(1, 2).hasScores, isFalse);
    const both = MatchRecord(
      exercise: ExerciseType.pushUp,
      opponentName: 'RepBot',
      myReps: 7,
      opponentReps: 9,
      myScore: 150,
      opponentScore: 90,
    );
    expect(both.hasScores, isTrue);
    const zero = MatchRecord(
      exercise: ExerciseType.pushUp,
      opponentName: 'RepBot',
      myReps: 0,
      opponentReps: 0,
      myScore: 0,
      opponentScore: 0,
    );
    expect(zero.hasScores, isTrue);
    const onlyMine = MatchRecord(
      exercise: ExerciseType.pushUp,
      opponentName: 'RepBot',
      myReps: 7,
      opponentReps: 9,
      myScore: 150,
    );
    expect(onlyMine.hasScores, isFalse);
    const onlyTheirs = MatchRecord(
      exercise: ExerciseType.pushUp,
      opponentName: 'RepBot',
      myReps: 7,
      opponentReps: 9,
      opponentScore: 90,
    );
    expect(onlyTheirs.hasScores, isFalse);
  });

  test('a battle has feedback only with a summary', () {
    expect(record(1, 2).hasFeedback, isFalse);
    expect(record(1, 2).id, isNull);
    const withFeedback = MatchRecord(
      id: 4,
      exercise: ExerciseType.pushUp,
      opponentName: 'RepBot',
      myReps: 1,
      opponentReps: 2,
      feedbackSummary: FeedbackSummary(
        validReps: 1,
        invalidReps: 0,
        issueCount: 0,
      ),
    );
    expect(withFeedback.hasFeedback, isTrue);
  });
}
