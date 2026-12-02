import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/arcade_stage.dart';
import '../models/battle_rules.dart';
import '../models/exercise_type.dart';
import '../models/feedback_stats.dart';
import '../models/game_score.dart';
import '../models/hold_record.dart';
import '../models/match_record.dart';
import '../screens/character_select_screen.dart'
    show CharacterSelectGridPainter;
import '../theme/app_theme.dart';
import '../viewmodels/history_viewmodel.dart';
import 'archive_cards.dart';
import 'archive_match_row.dart';
import 'lobby_character.dart';
import 'lobby_menu_item.dart';
import 'lobby_parts.dart';
import 'tutorial_setup_scenes.dart';
import 'tutorial_welcome.dart';

/// The 운동일지 page's picture (A24 design `A24S`, 316 x 248): home with its
/// 운동일지 row marked, an arrow, then 운동일지's 전체 and 경기 tabs, each
/// phone the app's own screen drawn from sample data. The phones and their
/// tags are the game page's ([TutorialScreenshot], [TutorialShotName]),
/// narrower (user 2026-12-03).
class TutorialArchive extends StatelessWidget {
  const TutorialArchive({super.key});

  static const size = Size(316, 248);

  /// What a screen reader hears (the design's `aria-label`).
  static const label = '홈 화면의 운동일지 메뉴, 운동일지 전체 탭과 경기 탭 화면';

  /// The three phones' width, their edge included (the design's 98 inside
  /// a 2 edge), and their top-left corners.
  static const phoneWidth = 102.0;
  static const _phoneTop = 6.0;
  static const _homeLeft = 8.0;
  static const _allLeft = 112.0;
  static const homeAt = Offset(_homeLeft, _phoneTop);
  static const allAt = Offset(_allLeft, _phoneTop);
  static const matchesAt = Offset(212, _phoneTop);

  /// The arrow from home to 운동일지, over the first two phones' gap.
  static const arrowAt = Offset(95, 88);
  static const arrowSize = 28.0;

  /// The tags' top, over the phones' bottom edge; 운동일지 names the last
  /// two phones together.
  static const _nameTop = 210.0;
  static const _logTagWidth = 202.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: TutorialGridPainter(background: AppColors.cardHigh),
            ),
          ),
          for (final (at, shot) in const [
            (homeAt, TutorialArchiveHomeShot()),
            (allAt, TutorialArchiveLogShot(tab: TutorialArchiveTab.all)),
            (
              matchesAt,
              TutorialArchiveLogShot(tab: TutorialArchiveTab.matches),
            ),
          ])
            Positioned(
              left: at.dx,
              top: at.dy,
              child: TutorialScreenshot(width: phoneWidth, child: shot),
            ),
          Positioned(left: arrowAt.dx, top: arrowAt.dy, child: const _Arrow()),
          for (final (left, width, name, color) in const [
            (_homeLeft, phoneWidth, '홈', AppColors.card),
            (_allLeft, _logTagWidth, '운동일지', AppColors.accent),
          ])
            Positioned(
              left: left,
              width: width,
              top: _nameTop,
              child: Center(child: TutorialShotName(name, color: color)),
            ),
        ],
      ),
    );
  }
}

/// A lime disc with an ink edge and an arrow to the right in it.
class _Arrow extends StatelessWidget {
  const _Arrow();

  static const _edge = 2.0;
  static const _icon = 16.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: TutorialArchive.arrowSize,
      height: TutorialArchive.arrowSize,
      decoration: BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.ink, width: _edge),
      ),
      alignment: Alignment.center,
      child: const CustomPaint(
        size: Size.square(_icon),
        painter: TutorialArrowPainter(),
      ),
    );
  }
}

/// The design's arrow (a 24 box, a 3 line with round ends) drawn at the
/// painted size.
class TutorialArrowPainter extends CustomPainter {
  const TutorialArrowPainter();

  static const _box = 24.0;
  static const _line = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / _box;
    canvas.scale(scale);
    final paint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = _line
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawLine(const Offset(5, 12), const Offset(19, 12), paint)
      ..drawPath(
        Path()
          ..moveTo(13, 6)
          ..lineTo(19, 12)
          ..lineTo(13, 18),
        paint,
      );
  }

  @override
  bool shouldRepaint(TutorialArrowPainter oldDelegate) => false;
}

/// A 360 x 780 screen as a still picture: an empty strip where the status
/// bar would be, no motion (the device's reduced motion and no tickers), no
/// taps.
class _StillScreen extends StatelessWidget {
  const _StillScreen({required this.child});

  final Widget child;

  /// The room over the screens' content (the design's '?' 32 down, less
  /// home's 8).
  static const _statusRoom = 24.0;
  static const _screen = Size(360, 780);

  @override
  Widget build(BuildContext context) {
    const room = EdgeInsets.only(top: _statusRoom);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: _screen,
        padding: room,
        viewPadding: room,
        viewInsets: EdgeInsets.zero,
        disableAnimations: true,
      ),
      child: IgnorePointer(child: TickerMode(enabled: false, child: child)),
    );
  }
}

void _none() {}

/// Home as the app shows it (design `A24Home`): '?' and the nickname, the
/// title, GYM마우스 holding still, and the menu, its 운동일지 row marked
/// with a pale lime box. The menu rows, the backdrop, the '?' button and
/// the character are home's own; the profile chip and the title are drawn
/// here as home draws them (home's file untouched, as the arcade shot).
class TutorialArchiveHomeShot extends StatelessWidget {
  const TutorialArchiveHomeShot({super.key});

  /// The game page's sample name and character.
  static const nickname = 'hellohello';
  static const character = 'mouse';

  @override
  Widget build(BuildContext context) {
    return _StillScreen(
      child: LobbyPage.fill(
        behind: const LobbyBackdrop(),
        above: const [
          _HomeTopBar(name: nickname),
          SizedBox(height: AppSpacing.s8),
          _HomeTitle(),
        ],
        fill: const LobbyCharacter(characterId: character, onTap: _none),
        fillMinHeight: 0,
        below: const [
          LobbyMenuItem(tag: '01 / PLAY', title: '게임 시작', onTap: _none),
          LobbyMenuItem(tag: '02 / CHARACTER', title: '캐릭터', onTap: _none),
          TutorialArchiveMark(
            child: LobbyMenuItem(
              tag: '03 / ARCHIVE',
              title: '운동일지',
              onTap: _none,
            ),
          ),
          LobbyMenuItem(tag: '04 / SETTINGS', title: '환경설정', onTap: _none),
        ],
      ),
    );
  }
}

/// A pale lime box with a thick ink edge over [child], a little wider than
/// it (the design: 336 x 72 around the 320 wide row, under its line).
class TutorialArchiveMark extends StatelessWidget {
  const TutorialArchiveMark({super.key, required this.child});

  final Widget child;

  static const side = 8.0;
  static const top = 2.0;
  static const bottom = 1.0;
  static const edge = 3.0;
  static const corner = 14.0;
  static const fillAlpha = 0.32;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          left: -side,
          right: -side,
          top: top,
          bottom: bottom,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: fillAlpha),
              border: Border.all(color: AppColors.ink, width: edge),
              borderRadius: const BorderRadius.all(Radius.circular(corner)),
            ),
          ),
        ),
      ],
    );
  }
}

/// Home's top bar: '?' on the left, the profile chip on the right.
class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({required this.name});

  final String name;

  static const _height = 48.0;
  static const _mark = 34.0;
  static const _markEdge = 1.5;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const LobbySquareButton(
          icon: Icons.help_outline_rounded,
          tooltip: '게임 규칙',
          onPressed: _none,
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: Container(
              height: _height,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s4,
                0,
                AppSpacing.s12,
                0,
              ),
              decoration: const ShapeDecoration(
                color: AppColors.card,
                shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: _mark,
                    height: _mark,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.ink,
                        width: _markEdge,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.ink,
                      size: _mark / 2,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.lobbyRowTitle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Home's title: the slanted lime bar, "GYMMOUSE", and the game in a line.
class _HomeTitle extends StatelessWidget {
  const _HomeTitle();

  static const _barWidth = 11.0;
  static const _barHeight = 34.0;
  static const _barEdge = 1.5;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            LobbySkew(
              degrees: 14,
              alignment: Alignment.center,
              child: Container(
                width: _barWidth,
                height: _barHeight,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  border: Border.all(color: AppColors.ink, width: _barEdge),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: LobbySkew(
                  degrees: 10,
                  child: Text(
                    'GYMMOUSE',
                    textScaler: TextScaler.noScaling,
                    style: text.lobbyLogo,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: [
            Text('1V1', style: text.lobbyBadge),
            const SizedBox(width: AppSpacing.s8),
            Flexible(
              child: Text(
                '${battleDuration.inSeconds}초 실시간 운동 대결',
                style: text.lobbyPitch.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 운동일지's two tabs.
enum TutorialArchiveTab { all, matches }

/// The sample 운동일지 (designs `A24LogAll`, `A24LogMatch`): six battles
/// and a hold over three days seen on 12/1, so the first day is 어제.
abstract final class TutorialArchiveSample {
  /// The picture's today, fixed so the days read as designed.
  static final now = DateTime(2026, 12, 1, 9);

  /// The opponents' sample names.
  static const opponents = ['squatking', 'pushupking', 'gymrat99'];

  static MatchRecord _match(
    ExerciseType exercise,
    String opponent,
    DateTime at, {
    required int score,
    required int reps,
    required MatchOutcome outcome,
    bool ko = false,
  }) => MatchRecord(
    exercise: exercise,
    opponentName: opponent,
    myReps: reps,
    opponentReps: reps,
    myScore: score,
    opponentScore: score,
    playedAt: at,
    decidedOutcome: outcome,
    gameEnd: ko ? GameEnd.ko : GameEnd.timeUp,
    isOnline: true,
  );

  /// The days, newest first: each battle or hold with the gain over the
  /// exercise's earlier best when it raised it (its crown), else null.
  static final List<(DateTime, List<(Object, int?)>)> days = [
    (
      DateTime(2026, 11, 30),
      [
        (
          _match(
            ExerciseType.squat,
            opponents[0],
            DateTime(2026, 11, 30, 13, 52),
            score: 620,
            reps: 24,
            outcome: MatchOutcome.win,
          ),
          120,
        ),
        (
          _match(
            ExerciseType.pushUp,
            opponents[0],
            DateTime(2026, 11, 30, 13, 51),
            score: 140,
            reps: 9,
            outcome: MatchOutcome.lose,
            ko: true,
          ),
          30,
        ),
      ],
    ),
    (
      DateTime(2026, 11, 29),
      [
        (
          _match(
            ExerciseType.squat,
            opponents[1],
            DateTime(2026, 11, 29, 0, 34),
            score: 125,
            reps: 7,
            outcome: MatchOutcome.lose,
            ko: true,
          ),
          null,
        ),
      ],
    ),
    (
      DateTime(2026, 11, 28),
      [
        (
          _match(
            ExerciseType.pushUp,
            opponents[2],
            DateTime(2026, 11, 28, 23, 52),
            score: 30,
            reps: 2,
            outcome: MatchOutcome.lose,
          ),
          null,
        ),
        (
          _match(
            ExerciseType.pushUp,
            opponents[1],
            DateTime(2026, 11, 28, 23, 37),
            score: 110,
            reps: 5,
            outcome: MatchOutcome.win,
          ),
          10,
        ),
        // Stage 9, the second floor's high plank, two stars.
        (
          HoldRecord(
            endedAt: DateTime(2026, 11, 28, 22, 10),
            pose: HoldPose.plank,
            stage: 9,
            held: const Duration(seconds: 34),
            elapsed: const Duration(seconds: 34),
            stars: 2,
            starSeconds: const [20, 30, 40],
          ),
          null,
        ),
      ],
    ),
  ];

  /// This week's battles (11/30 on): two, (24 + 9) / 2 reps each, no hold.
  static final growth = ArchiveGrowth(
    period: StatsPeriod.week,
    exercise: null,
    matches: 2,
    repsPerMatch: 16.5,
    bestScore: 620,
    points: [
      ArchivePoint(
        playedAt: DateTime(2026, 11, 30, 13, 51),
        reps: 9,
        score: 140,
      ),
      ArchivePoint(
        playedAt: DateTime(2026, 11, 30, 13, 52),
        reps: 24,
        score: 620,
        exercise: ExerciseType.squat,
      ),
    ],
    bests: const [],
    issues: const [],
    perExercise: const {ExerciseType.pushUp: 1, ExerciseType.squat: 1},
  );

  /// This week against the last (design: 8.2 kcal, 7.6 down; 1.8 t, 877 kg
  /// up), reckoned with an entered 70 kg.
  static const volume = ArchiveVolume(
    current: ArchiveAmount(battles: 2, kcal: 8.2, liftedKg: 1800),
    previous: ArchiveAmount(battles: 4, holds: 1, kcal: 15.8, liftedKg: 923),
    weightKg: 70,
    weightAssumed: false,
  );
}

/// 운동일지 as the app shows it on [tab]: the header with its tabs, then
/// 전체's period, scope, summary, 운동량 and 경기별 점수, or 경기's chips and
/// days. Its cards, chips, tabs and rows are the journal's own; the header
/// is drawn here as the journal screen draws it (that file untouched).
class TutorialArchiveLogShot extends StatelessWidget {
  const TutorialArchiveLogShot({super.key, required this.tab});

  final TutorialArchiveTab tab;

  /// The journal's sides.
  static const _side = AppSpacing.s20;
  static const _sectionGap = 22.0;
  static const _dayGap = 6.0;

  /// Over the periods and the chips, as the journal's tabs.
  static const _allTop = 12.0;
  static const _chipsGap =
      8.0 - (ArchiveChips.tapHeight - ArchiveChips.pillHeight) / 2;
  static const _matchesTop =
      12.0 - (ArchiveChips.tapHeight - ArchiveChips.pillHeight) / 2;

  @override
  Widget build(BuildContext context) {
    final all = tab == TutorialArchiveTab.all;
    return _StillScreen(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomPaint(
          painter: const CharacterSelectGridPainter(),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LogTop(tab: tab),
                Expanded(
                  child: ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      _side,
                      all ? _allTop : _matchesTop,
                      _side,
                      AppSpacing.s24,
                    ),
                    children: all ? _all() : _matches(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void _pick<T>(T _) {}

  List<Widget> _all() => const [
    ArchivePeriodPicker(value: StatsPeriod.week, onChanged: _pick),
    SizedBox(height: _chipsGap),
    ArchiveScopeChips(selected: ArchiveScope.all, onSelected: _pick),
    SizedBox(height: AppSpacing.s8),
    _AllCards(),
  ];

  List<Widget> _matches() => [
    const ArchiveChips<ArchiveFilter>(
      values: ArchiveFilter.values,
      labelOf: _filterLabel,
      selected: ArchiveFilter.all,
      onSelected: _pick,
    ),
    for (final (date, entries) in TutorialArchiveSample.days)
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ArchiveDayHeader(
            date: date,
            count: entries.length,
            now: TutorialArchiveSample.now,
            // As the journal counts a day with a hold among its battles.
            unit: entries.any((e) => e.$1 is HoldRecord) ? '기록' : '경기',
          ),
          for (final (index, (entry, crown)) in entries.indexed) ...[
            if (index > 0) const SizedBox(height: _dayGap),
            switch (entry) {
              final MatchRecord match => ArchiveMatchRow(
                match: match,
                bestGain: crown,
              ),
              final HoldRecord hold => ArchiveHoldRow(hold: hold),
              _ => const SizedBox.shrink(),
            },
          ],
        ],
      ),
  ];

  static String _filterLabel(ArchiveFilter filter) => filter.label;
}

/// The 전체 tab's cards for the sample week.
class _AllCards extends StatelessWidget {
  const _AllCards();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchiveSummary(growth: TutorialArchiveSample.growth),
        const SizedBox(height: TutorialArchiveLogShot._sectionGap),
        const ArchiveVolumeSection(
          volume: TutorialArchiveSample.volume,
          period: StatsPeriod.week,
        ),
        const SizedBox(height: TutorialArchiveLogShot._sectionGap),
        ArchiveScoreChart(points: TutorialArchiveSample.growth.points),
      ],
    );
  }
}

/// The journal's header: back, "03 / ARCHIVE", "운동일지" leaning with a
/// pale "ARCHIVE" behind it, and the 전체 | 경기 tabs.
class _LogTop extends StatelessWidget {
  const _LogTop({required this.tab});

  final TutorialArchiveTab tab;

  static const _side = TutorialArchiveLogShot._side;
  static const _buttonSize = 44.0;
  static const _arrowSize = 24.0;
  static const _titleGap = 18.0;
  static const _tabsGap = 14.0;
  static const _tabsHeight = 40.0;
  static const _watermarkRight = -6.0 - _side;
  static const _watermarkTop = 36.0;
  static const _lean = -10.0;
  static const _tabs = ['전체', '경기'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_side, AppSpacing.s8, _side, 0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: _watermarkRight,
            top: _watermarkTop,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.skewX(_lean * math.pi / 180),
              child: Text(
                'ARCHIVE',
                maxLines: 1,
                softWrap: false,
                textScaler: TextScaler.noScaling,
                style: text.logWatermark.copyWith(color: AppColors.facetDark),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: _buttonSize,
                    height: _buttonSize,
                    decoration: const BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.small),
                      ),
                      border: Border.fromBorderSide(
                        BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: const Icon(
                      Icons.chevron_left_rounded,
                      size: _arrowSize,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      '03 / ARCHIVE',
                      maxLines: 1,
                      style: text.logPageTag,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: _titleGap),
              ArchiveLean(
                child: Text('운동일지', maxLines: 1, style: text.logTitle),
              ),
              const SizedBox(height: _tabsGap),
              ArchiveSegments<int>(
                values: const [0, 1],
                labelOf: (i) => _tabs[i],
                selected: tab.index,
                onSelected: TutorialArchiveLogShot._pick,
                height: _tabsHeight,
                style: text.logTab,
                chosenFill: AppColors.accent,
                chosenText: AppColors.ink,
                tabs: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
