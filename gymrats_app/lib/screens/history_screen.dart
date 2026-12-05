import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/hold_record.dart';
import '../services/feedback/feedback_stats.dart';
import '../services/feedback/form_report_store.dart';
import '../services/feedback/hold_record_store.dart';
import '../services/user/user_repository.dart';
import '../theme/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../viewmodels/history_viewmodel.dart';
import '../widgets/archive_cards.dart';
import '../widgets/archive_match_row.dart';
import 'character_select_screen.dart' show CharacterSelectGridPainter;
import 'hold_report_screen.dart';
import 'result_screen.dart';

/// 운동일지 (P13, draft C), opened from home's 03 / ARCHIVE (named 운동일지
/// there too): two tabs.
///
/// - **전체:** a period (이번 주, 이번 달, 전체 기간) and a scope (전체, 푸시업,
///   스쿼트, 버티기). For battles: the battles, counted reps per battle and
///   best score; 운동량 against the period before; the scores or reps in
///   time; the bests; the most frequent reject reasons. For 버티기: the
///   holds, the time held, the longest hold, 운동량, each hold in time, the
///   poses' bests and the warnings.
/// - **경기:** chips for 전체, an exercise, 온라인 or 아케이드, and the battles
///   and holds by day, loaded page by page as the list scrolls. A row opens
///   its report.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.createViewModel, this.now});

  /// Builds the view model; replaces the default one in tests.
  final HistoryViewModel Function()? createViewModel;

  /// Today, for "오늘" and "어제" and the periods; the clock by default.
  final DateTime Function()? now;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late final HistoryViewModel _viewModel;

  /// The statistics' battles; null without a source, and then the 전체 tab
  /// says the periods are not available.
  late final FeedbackStatsSource? _statsSource;

  @override
  void initState() {
    super.initState();
    _statsSource = switch (context.read<UserRepository>()) {
      final FeedbackStatsSource source => source,
      _ => null,
    };
    _viewModel =
        widget.createViewModel?.call() ??
        HistoryViewModel(
          repository: context.read<UserRepository>(),
          holdRecords: _holdRecords(),
          formReports: _formReports(),
          accountId: Provider.of<AuthViewModel?>(
            context,
            listen: false,
          )?.account?.id,
          // One clock for the periods and the rows' words.
          now: widget.now,
        );
    _viewModel.load();
  }

  /// The battles' form reports kept on the phone, for 운동량 (P13).
  FormReportStore? _formReports() {
    try {
      return context.read<FormReportStore>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// The app's kept holds (P13); none without one, as in tests.
  HoldRecordStore? _holdRecords() {
    try {
      return context.read<HoldRecordStore>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HistoryViewModel>.value(
      value: _viewModel,
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: CustomPaint(
            painter: const CharacterSelectGridPainter(),
            child: SafeArea(
              child: Consumer<HistoryViewModel>(
                builder: (context, vm, _) {
                  final state = vm.state;
                  final source = _statsSource;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Top(),
                      Expanded(
                        child: switch (state.phase) {
                          HistoryPhase.loading => const _PageState(
                            ArchiveLogMessage(busy: true),
                          ),
                          HistoryPhase.failed => _PageState(
                            ArchiveLogMessage(
                              title: '기록을 불러오지 못했어요',
                              detail: state.errorMessage,
                              onRetry: vm.load,
                            ),
                          ),
                          HistoryPhase.empty => const _PageState(
                            ArchiveLogMessage(
                              title: '아직 경기 기록이 없어요',
                              detail: '첫 대결을 마치면 여기에 기록돼요.',
                            ),
                          ),
                          HistoryPhase.ready => TabBarView(
                            children: [
                              _OverviewTab(hasSource: source != null),
                              _MatchesTab(now: _now),
                            ],
                          ),
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The page's sides (the design's 20).
const _side = AppSpacing.s20;

/// A state of the whole page in its card, under the tabs at the page's
/// sides (A18 spec 5: the states the design does not draw).
class _PageState extends StatelessWidget {
  const _PageState(this.message);

  final ArchiveLogMessage message;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(_side, _top, _side, AppSpacing.s24),
    child: message,
  );

  static const _top = 14.0;
}

/// The back button and "03 / ARCHIVE" (as the main menu's row names it),
/// "운동일지" leaning large with a pale "ARCHIVE" behind it, then the
/// 전체 | 경기 tabs in an ink-edged pill, the chosen one lime (A18 spec 5,
/// the header spec 12.2).
class _Top extends StatelessWidget {
  const _Top();

  static const _buttonSize = 44.0;
  static const _arrowSize = 24.0;
  static const _titleGap = 18.0;
  static const _tabsGap = 14.0;
  static const _tabsHeight = 40.0;

  /// The pale "ARCHIVE" (spec 12.2): its right edge 6 past the screen's,
  /// its top 36 under the header's (the design's 64 - 28), leaning about
  /// its middle as the design's skew does, so it shows nearly whole.
  static const _watermarkRight = -6.0 - _side;
  static const _watermarkTop = 36.0;
  static const _lean = -10.0;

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
            child: ExcludeSemantics(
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
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: '뒤로',
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: _arrowSize,
                    ),
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(_buttonSize),
                      minimumSize: const Size.square(_buttonSize),
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.ink,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(
                          Radius.circular(AppRadius.small),
                        ),
                        side: BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text(
                        '03 / ARCHIVE',
                        maxLines: 1,
                        style: text.logPageTag,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: _titleGap),
              Semantics(
                header: true,
                child: ArchiveLean(
                  child: Text('운동일지', maxLines: 1, style: text.logTitle),
                ),
              ),
              const SizedBox(height: _tabsGap),
              const _Tabs(height: _tabsHeight),
            ],
          ),
        ],
      ),
    );
  }
}

/// 전체 | 경기 as two segments, the chosen one lime; it drives the screen's
/// tab controller.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.height});

  final double height;

  static const _labels = ['전체', '경기'];

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => ArchiveSegments<int>(
        values: const [0, 1],
        labelOf: (i) => _labels[i],
        selected: controller.index,
        onSelected: controller.animateTo,
        height: height,
        style: Theme.of(context).textTheme.logTab,
        chosenFill: AppColors.accent,
        chosenText: AppColors.ink,
        tabs: true,
      ),
    );
  }
}

/// The design's gaps: 22 over a section's title, 10 under it.
const _sectionSpace = 22.0;
const _sectionGap = SizedBox(height: _sectionSpace);
const _titleGap = SizedBox(height: archiveTitleGap);

/// The 전체 tab: the period and the scope (전체, 푸시업, 스쿼트, 버티기), then
/// what they hold. 전체 sums every exercise and the holds; an exercise shows
/// its battles; 버티기 only what fits a hold (no score, reps or lifted
/// weight).
class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.hasSource});

  final bool hasSource;

  /// Over the periods (the design's 12) and between the chips' tap room
  /// and the summary (its 14).
  static const _top = 12.0;

  /// The design's 8 from the periods to the chips' pill, less the chips'
  /// tap room over it.
  static const _chipsGap =
      8.0 - (ArchiveChips.tapHeight - ArchiveChips.pillHeight) / 2;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HistoryViewModel>();
    final state = vm.state;
    final hold = state.scope == ArchiveScope.hold;
    return ListView(
      padding: const EdgeInsets.fromLTRB(_side, _top, _side, AppSpacing.s24),
      children: [
        ArchivePeriodPicker(value: state.period, onChanged: vm.setPeriod),
        const SizedBox(height: _chipsGap),
        ArchiveScopeChips(selected: state.scope, onSelected: vm.setScope),
        const SizedBox(height: AppSpacing.s8),
        ...hold ? _holds(vm) : _battles(vm),
      ],
    );
  }

  /// 버티기: the holds' summary, their calories, each hold in time, the bests
  /// and the warnings.
  List<Widget> _holds(HistoryViewModel vm) {
    final holds = vm.holdSummary;
    if (holds == null) {
      return const [
        ArchiveLogNote('버티기 기록이 아직 없어요. 아케이드의 버티기 스테이지를 하면 여기에 모여요.'),
      ];
    }
    final period = vm.state.period;
    // The same order as an exercise's: the summary, the volume, each play
    // in time, the bests and what went wrong most (user, 2026-11-26).
    return [
      ArchiveHoldFigures(holds: holds),
      if (vm.volume case final volume?) ...[
        _sectionGap,
        ArchiveVolumeSection(volume: volume, period: period, holdsOnly: true),
      ],
      _sectionGap,
      ArchiveHoldChart(holds: holds.points),
      _sectionGap,
      const ArchiveLogTitle('개인 최고'),
      _titleGap,
      ArchiveBests(holds: holds.bests),
      _sectionGap,
      const ArchiveLogTitle('자주 받은 경고'),
      _titleGap,
      ArchiveHoldWarnings(warnings: holds.warnings),
    ];
  }

  /// 전체 or one exercise: the summary, the volume, the scores in time, the
  /// bests and the reject reasons.
  List<Widget> _battles(HistoryViewModel vm) {
    final state = vm.state;
    final growth = vm.growth;
    if (growth == null) {
      return [
        if (state.statsFailed)
          ArchiveStatsRetry(onRetry: vm.load)
        else if (!hasSource)
          const ArchiveLogNote('기간별 기록은 서버에 연결되어 있을 때 볼 수 있어요.')
        else
          const ArchiveLogCard(
            padding: EdgeInsets.all(AppSpacing.s16),
            child: Center(child: CircularProgressIndicator()),
          ),
      ];
    }
    return [
      ArchiveSummary(growth: growth, holds: vm.summaryHolds),
      if (vm.volume case final volume?) ...[
        _sectionGap,
        ArchiveVolumeSection(volume: volume, period: state.period),
      ],
      _sectionGap,
      ArchiveScoreChart(points: growth.points),
      _sectionGap,
      const ArchiveLogTitle('개인 최고'),
      _titleGap,
      ArchiveBests(bests: vm.scopeBests, holds: vm.scopeHoldBests),
      _sectionGap,
      const ArchiveLogTitle('자주 나온 자세 문제'),
      _titleGap,
      ArchiveIssues(issues: growth.issues),
    ];
  }
}

/// The 경기 tab: the chips, then the battles by day, then a footer that
/// loads the next page as soon as the list builds it.
class _MatchesTab extends StatelessWidget {
  const _MatchesTab({required this.now});

  final DateTime Function() now;

  static const _top =
      12.0 - (ArchiveChips.tapHeight - ArchiveChips.pillHeight) / 2;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HistoryViewModel>();
    final state = vm.state;
    final days = state.days;
    final showFooter =
        state.hasMore || state.loadingMore || state.loadMoreFailed;
    final today = now();
    // The chips, the days (or a note when the chip leaves none), the footer.
    final count =
        1 +
        (days.isEmpty && !showFooter ? 1 : days.length) +
        (showFooter ? 1 : 0);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(_side, _top, _side, AppSpacing.s24),
      itemCount: count,
      itemBuilder: (context, index) {
        if (index == 0) {
          return ArchiveChips<ArchiveFilter>(
            values: ArchiveFilter.values,
            labelOf: (f) => f.label,
            selected: state.filter,
            onSelected: vm.setFilter,
          );
        }
        final at = index - 1;
        if (days.isEmpty && !showFooter && at == 0) {
          return const Padding(
            padding: EdgeInsets.only(top: AppSpacing.s8),
            child: ArchiveLogNote('이 조건에 맞는 기록이 없어요.'),
          );
        }
        if (at < days.length) {
          return _Day(day: days[at], now: today, state: state);
        }
        if (state.loadMoreFailed) {
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s12),
            child: ArchiveLogMessage(
              title: '더 불러오지 못했어요',
              onRetry: vm.loadMore,
            ),
          );
        }
        if (state.loadingMore) return const _FooterSpinner();
        return _LoadMoreTrigger(onBuilt: vm.loadMore);
      },
    );
  }
}

/// One day: its head, then its battles and holds as cards 6 apart.
class _Day extends StatelessWidget {
  const _Day({required this.day, required this.now, required this.state});

  final ArchiveDay day;
  final DateTime now;
  final HistoryState state;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArchiveDayHeader(
          date: day.date,
          count: day.entries.length,
          now: now,
          unit: day.holds.isEmpty ? '경기' : '기록',
        ),
        for (final (index, entry) in day.entries.indexed) ...[
          if (index > 0) const SizedBox(height: _gap),
          switch (entry) {
            ArchiveMatchEntry(:final match) => ArchiveMatchRow(
              match: match,
              bestGain: state.bestGainOf(match),
              onTap: reportTap(context, match),
            ),
            ArchiveHoldEntry(:final hold) => ArchiveHoldRow(
              hold: hold,
              onTap: () => _openHold(context, hold),
            ),
          },
        ],
      ],
    );
  }
}

/// A played hold's report on top (P13).
void _openHold(BuildContext context, HoldRecord hold) => Navigator.push<void>(
  context,
  MaterialPageRoute(
    builder: (_) => HoldReportScreen(
      record: hold,
      store: context.read<HistoryViewModel>().holdRecords,
      accountId: context.read<HistoryViewModel>().accountId,
    ),
  ),
);

class _FooterSpinner extends StatelessWidget {
  const _FooterSpinner();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(AppSpacing.s16),
    child: Center(child: CircularProgressIndicator()),
  );
}

/// A footer spinner that asks for the next page once it is built.
class _LoadMoreTrigger extends StatefulWidget {
  const _LoadMoreTrigger({required this.onBuilt});

  final VoidCallback onBuilt;

  @override
  State<_LoadMoreTrigger> createState() => _LoadMoreTriggerState();
}

class _LoadMoreTriggerState extends State<_LoadMoreTrigger> {
  @override
  void initState() {
    super.initState();
    // Not during build: loading changes the state this list is built from.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onBuilt();
    });
  }

  @override
  Widget build(BuildContext context) => const _FooterSpinner();
}
