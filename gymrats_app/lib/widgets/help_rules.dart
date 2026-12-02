import '../models/battle_rules.dart';
import '../models/exercise_type.dart';
import '../models/tutorial_page.dart';
import '../viewmodels/tutorial_viewmodel.dart';

/// The words of one tutorial page: a one-line title and a one-line body.
class HelpPage {
  const HelpPage({required this.title, required this.body});

  final String title;

  /// Empty on a page told by its title alone (the KO page, A12 spec 2):
  /// the page then draws no body line.
  final String body;

  bool get hasBody => body.isNotEmpty;
}

/// Everything the tutorial says, in one place (team chat 2026-11-14: one
/// picture and one line a page, the game rules only; A12 spec 2 words).
/// No page names RepBot or the bot: RepBot is now one arcade character.
///
/// The numbers are the game's, from [battleRules] and [battleDuration];
/// change them there and the pages follow.
/// The tutorial's four sections, in the order its chips show them (A24
/// spec 4.1): the game, each exercise, then 운동일지.
enum TutorialSection { game, pushUp, squat, archive }

abstract final class HelpRules {
  static int get totalSeconds => battleDuration.inSeconds;
  static int get feverSeconds => battleRules.feverLength.inSeconds;
  static int get feverMultiplier => battleRules.feverMultiplier;
  static int get excellent => battleRules.excellentPoints;
  static int get good => battleRules.goodPoints;
  static int get average => battleRules.averagePoints;
  static int get koLead => battleRules.koLead;

  static int get comboBonus => battleRules.comboBonus;

  /// The combo window in seconds as the page writes it: "1.5".
  static String get comboSeconds => secondsText(battleRules.comboWindow);

  /// [time] in seconds: "1.5", or "2" when whole.
  static String secondsText(Duration time) {
    final seconds = time.inMilliseconds / Duration.millisecondsPerSecond;
    return seconds == seconds.truncateToDouble()
        ? '${seconds.toInt()}'
        : '$seconds';
  }

  /// An excellent rep in fever, as the fever page shows it.
  static int get feverExcellent => excellent * feverMultiplier;

  /// The pages in the order the tutorial shows them.
  static List<TutorialPage> get order =>
      TutorialViewModel.pagesFor(battleRules);

  /// The words of every page, in [order].
  static List<HelpPage> get pages => [for (final page in order) of(page)];

  /// The exercise as the tabs and the page count name it.
  static String exerciseName(ExerciseType exercise) => switch (exercise) {
    ExerciseType.pushUp => '푸시업',
    ExerciseType.squat => '스쿼트',
  };

  /// The section [page] belongs to: the game on the first pages, its
  /// exercise, or 운동일지 on the last (A24).
  static TutorialSection sectionOf(TutorialPage page) =>
      switch (page.exercise) {
        ExerciseType.pushUp => TutorialSection.pushUp,
        ExerciseType.squat => TutorialSection.squat,
        null when page.step == TutorialStep.archive => TutorialSection.archive,
        null => TutorialSection.game,
      };

  /// A section's name, as its chip and the counter above the title say it.
  static String sectionLabel(TutorialSection section) => switch (section) {
    TutorialSection.game => '게임 소개',
    TutorialSection.pushUp => exerciseName(ExerciseType.pushUp),
    TutorialSection.squat => exerciseName(ExerciseType.squat),
    TutorialSection.archive => '운동일지',
  };

  /// What the counter above the title names: [page]'s section.
  static String sectionName(TutorialPage page) => sectionLabel(sectionOf(page));

  /// The words of [page].
  static HelpPage of(TutorialPage page) {
    final squat = page.exercise == ExerciseType.squat;
    return switch (page.step) {
      TutorialStep.welcome => const HelpPage(
        title: '운동으로 겨루는 1:1 대결',
        body: '온라인 대결과 아케이드에서 겨뤄요.',
      ),
      // Told by its title and picture alone (A13 spec 2.3).
      TutorialStep.modes => const HelpPage(title: '온라인 대결과 아케이드', body: ''),
      TutorialStep.intro => HelpPage(
        title: squat ? '스쿼트로 1:1 대결해요' : '푸시업으로 1:1 대결해요',
        body: squat
            ? '$totalSeconds초 대결이에요. Average는 없어요.'
            : '$totalSeconds초 동안 상대와 겨뤄요.',
      ),
      TutorialStep.setup =>
        squat
            ? const HelpPage(
                title: '초록 선 안에 몸을 맞춰요',
                body: '두 손을 가슴 앞에 모으고 서요.',
              )
            : const HelpPage(
                title: '초록 선 안에 몸을 맞춰요',
                body: '선 안에 들어오면 준비 완료예요.',
              ),
      TutorialStep.battle => HelpPage(
        title: '점수로 겨루는 대결이에요',
        body: squat ? '한 번 앉을 때마다 체력 바가 밀려요.' : '한 번 할 때마다 체력 바가 밀려요.',
      ),
      TutorialStep.excellent => HelpPage(
        title: squat ? '깊게 앉으면 Excellent' : '깊게 내려가면 Excellent',
        body: squat
            ? '엉덩이를 충분히 낮추면 $excellent점.'
            : '가슴을 바닥 가까이까지 내리면 $excellent점.',
      ),
      TutorialStep.good => HelpPage(
        title: '바른 자세면 Good',
        body: squat ? '기준 깊이까지 앉으면 $good점.' : '무릎을 떼고 기준 깊이까지 내려가면 $good점.',
      ),
      TutorialStep.average => HelpPage(
        title: '조금 얕으면 Average',
        body: '기준 깊이에서 조금 모자라면 $average점을 줘요.',
      ),
      TutorialStep.fail => HelpPage(
        title: squat ? '얕게 앉으면 Fail' : '자세가 무너지면 Fail',
        body: squat ? '기준선보다 얕게 앉으면 0점이에요.' : '무릎을 대거나 너무 얕으면 0점이에요.',
      ),
      TutorialStep.combo => HelpPage(
        title: '이어서 하면 콤보',
        body: 'Good 이상을 $comboSeconds초 안에 이어서 하면 +$comboBonus점.',
      ),
      TutorialStep.fever => HelpPage(
        title: '마지막 $feverSeconds초는 피버 타임',
        body: '모든 점수가 $feverMultiplier배로 들어와요.',
      ),
      TutorialStep.ko => HelpPage(title: '$koLead점 앞서면 KO 승리', body: ''),
      TutorialStep.report => const HelpPage(
        title: '끝나면 리포트를 받아요',
        body: '캐릭터가 이번 판을 이야기해 줘요.',
      ),
      TutorialStep.archive => const HelpPage(
        title: '지난 판은 운동일지에서',
        body: '홈에서 운동일지를 누르면 다시 볼 수 있어요.',
      ),
    };
  }
}
