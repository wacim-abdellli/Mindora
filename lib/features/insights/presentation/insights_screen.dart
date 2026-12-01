import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/lab_theme.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/widgets/mind_badge.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_card.dart';
import '../../../core/widgets/mind_nav_bar.dart';
import '../../../core/widgets/mind_page_container.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mind_segmented.dart';
import '../../../core/widgets/mind_sheet.dart';
import '../../../core/widgets/mood_face.dart';
import '../../../core/widgets/smooth_spline_chart.dart';
import 'widgets/mood_aura_poster_sheet.dart';
import '../../investigation/controllers/investigation_providers.dart';
import '../../mind_trace/controllers/mind_trace_controller.dart';
import '../../mind_trace/domain/adaptive_tracking_engine.dart';
import '../../mind_trace/domain/affect_taxonomy.dart';
import '../../mind_trace/domain/daily_context_tags.dart';
import '../../mind_trace/domain/mind_trace_model.dart';
import '../../profile/controllers/profile_controller.dart';
import '../../profile/domain/clinical_condition_catalog.dart';
import '../../progress/data/progress_analytics_service.dart';
import '../../progress/domain/progress_analytics_model.dart';
import '../../track/presentation/widgets/track_mood_utils.dart';
import '../data/pattern_awareness_service.dart';
import '../domain/discovery_milestones_model.dart';
import '../domain/forensic_loop_model.dart';
import '../domain/pattern_divergence_model.dart';
import '../domain/personal_baseline_model.dart';
import 'widgets/discovery_milestones_card.dart';
import 'widgets/forensic_loop_map_card.dart';
import 'widgets/observed_stabilizers_card.dart';

/// Insights destination: Turns self-observation into personal understanding.
/// Matches Phone 4 in the master reference with mood trends spline, pattern cards,
/// botanical encouragement, and clinical baseline analytics.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  static const _rangeLabels = ['1W', '1M', '3M', '6M'];
  String _selectedRange = '1M';
  int? _selectedPointIndex;
  bool _showMoreDetails = false;

  Widget _buildMoodDistributionStrip({
    required MindTokens tokens,
    required AppStrings strings,
    required List<MindTraceModel> sourceTraces,
  }) {
    var steadier = 0;
    var tense = 0;
    var heavy = 0;
    for (final t in sourceTraces) {
      switch (AppMood.fromKey(t.overallMood)) {
        case AppMood.good:
        case AppMood.calm:
          steadier++;
        case AppMood.anxious:
        case AppMood.restless:
          tense++;
        case AppMood.frustrated:
        case AppMood.heavy:
          heavy++;
      }
    }
    final total = steadier + tense + heavy;
    if (total == 0) return const SizedBox.shrink();

    Widget legendItem(Color color, String label, int count) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            '$label ($count)',
            style: LabTheme.textStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: tokens.ink2,
            ),
          ),
        ],
      );
    }

    return Column(
      key: const ValueKey('insights-mood-distribution-bar'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.moodBalanceTitle,
          style: LabTheme.textStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                if (steadier > 0)
                  Expanded(
                    flex: steadier,
                    child: ColoredBox(color: MindTokens.moodCalm),
                  ),
                if (tense > 0)
                  Expanded(
                    flex: tense,
                    child: ColoredBox(color: MindTokens.moodAnxious),
                  ),
                if (heavy > 0)
                  Expanded(
                    flex: heavy,
                    child: ColoredBox(color: MindTokens.moodFrustrated),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            if (steadier > 0)
              legendItem(
                MindTokens.moodCalm,
                strings.moodBandSteadierLabel,
                steadier,
              ),
            if (tense > 0)
              legendItem(
                MindTokens.moodAnxious,
                strings.moodBandTenseLabel,
                tense,
              ),
            if (heavy > 0)
              legendItem(
                MindTokens.moodFrustrated,
                strings.moodBandHeavyLabel,
                heavy,
              ),
          ],
        ),
      ],
    );
  }

  List<MindTraceModel> _filterTracesByRange(List<MindTraceModel> traces) {
    final now = DateTime.now();
    final Duration window;
    switch (_selectedRange) {
      case '1W':
        window = const Duration(days: 7);
        break;
      case '3M':
        window = const Duration(days: 90);
        break;
      case '6M':
        window = const Duration(days: 180);
        break;
      case '1M':
      default:
        window = const Duration(days: 30);
        break;
    }
    final cutoff = now.subtract(window);
    return traces.where((t) => !t.date.isBefore(cutoff)).toList();
  }

  void _showRangeOverviewSheet(
    BuildContext context,
    List<MindTraceModel> filteredTraces,
    MindTokens tokens,
    AppStrings strings,
  ) {
    showMindSheet<void>(
      context: context,
      title: strings.calendarTitle,
      showCloseButton: true,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MindBadge(label: _selectedRange),
          ),
          const SizedBox(height: 10),
          Text(
            strings.daysThisWeekCount(filteredTraces.length),
            style: TextStyle(fontSize: 14, color: tokens.ink2),
          ),
          const SizedBox(height: 16),
          MindButton(
            text: strings.progressTabCalendar,
            isFullWidth: true,
            leadingIcon: CupertinoIcons.calendar,
            onPressed: () {
              Navigator.of(ctx).pop();
              context.go(AppRouter.track);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final baseline = ref.watch(personalBaselineProvider);
    final divergences = ref.watch(patternDivergencesProvider);
    final weeklySummary = ref.watch(weeklySummaryProvider);
    final cases = ref.watch(savedCasesProvider).value ?? [];
    final allTraces = ref.watch(mindTraceControllerProvider).value ?? [];
    final traces = _filterTracesByRange(allTraces);
    final analytics = ref.watch(progressAnalyticsProvider);
    final profile = ref.watch(profileControllerProvider).value;
    final activeTracks = ClinicalConditionCatalog.resolveTracks(profile);
    final conditionMarkers = AdaptiveTrackingEngine.summarizeConditionMarkers(
      allTraces,
      activeTracks,
      strings,
    );
    final nonDefaultTracks = activeTracks
        .where((t) => t != ClinicalTrack.generalWellness)
        .toList(growable: false);
    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 6));
    final thisWeekTraces = allTraces
        .where((t) => !t.date.isBefore(weekStart))
        .toList()
      ..sort((a, b) => b.effectiveTimestamp.compareTo(a.effectiveTimestamp));
    final thisWeekDistinctDays = {
      for (final t in thisWeekTraces) t.dateKey,
    }.length;
    final weekPreviewTraces = thisWeekTraces.isNotEmpty
        ? thisWeekTraces.take(7).toList()
        : allTraces.take(7).toList();

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: MindNavBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleWidget: Text(
          strings.navPatterns,
          style: LabTheme.textStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: tokens.ink,
          ),
        ),
        actions: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Icon(CupertinoIcons.calendar, size: 20, color: tokens.ink),
            tooltip: strings.calendarTitle,
            onPressed: () {
              HapticFeedback.lightImpact();
              _showRangeOverviewSheet(context, traces, tokens, strings);
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: MindPageContainer(
          maxWidth: 780,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // === TOP FOLD (3 Plain Human Cards, <= 38 words) ===
            // Card 1: Your week in one glance + MoodFaces (or gentle empty prompt)
            MindCard(
              variant: MindCardVariant.tint,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.yourWeekHeader,
                    style: LabTheme.textStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (allTraces.isEmpty) ...[
                    Text(
                      strings.baselineNeedsMoreData,
                      style: LabTheme.textStyle(
                        fontSize: 15,
                        height: 1.45,
                        color: tokens.ink2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    MindButton(
                      text: strings.navToday,
                      isFullWidth: true,
                      onPressed: () =>
                          GoRouter.maybeOf(context)?.go(AppRouter.home),
                    ),
                  ] else ...[
                    Text(
                      allTraces.length < 3
                          ? strings.baselineNeedsMoreData
                          : strings.daysThisWeekCount(thisWeekDistinctDays),
                      style: LabTheme.textStyle(
                        fontSize: 15,
                        height: 1.45,
                        color: tokens.ink2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in weekPreviewTraces)
                          MoodFace(
                            mood: AppMood.fromKey(t.overallMood),
                            size: 36,
                            semanticLabel: strings.plainMoodLabel(
                              t.overallMood,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildMoodDistributionStrip(
                      tokens: tokens,
                      strings: strings,
                      sourceTraces: traces.isNotEmpty ? traces : allTraces,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 2: What helps you feel better (Observed Stabilizers)
            if (baseline.recoveryLedger.hasEvidence) ...[
              ObservedStabilizersCard(
                ledger: baseline.recoveryLedger,
                strings: strings,
              ),
              const SizedBox(height: 14),
            ],

            // Card 3: Your Mood Colors Poster (Vivid Sunrise / Twilight Keepsake)
            if (allTraces.isNotEmpty) ...[
              MindCard(
                onTap: () {
                  HapticFeedback.selectionClick();
                  MoodAuraPosterSheet.show(
                    context,
                    traces: allTraces,
                    summary: DiscoveryMilestonesService.compute(
                      traces: allTraces,
                      ledger: baseline.recoveryLedger,
                      strings: strings,
                    ),
                  );
                },
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    MoodFace(
                      mood: AppMood.fromKey(allTraces.first.overallMood),
                      size: 46,
                      isSelected: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.moodColorsPosterTitle,
                            style: LabTheme.textStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.moodColorsPosterSub,
                            style: LabTheme.textStyle(
                              fontSize: 13.5,
                              color: tokens.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? CupertinoIcons.chevron_back
                          : CupertinoIcons.chevron_forward,
                      size: 16,
                      color: tokens.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Progressive Disclosure Toggle -> Deep Charts & Condition Details
            MindButton(
              key: const ValueKey<String>('patterns-more-details-btn'),
              text: _showMoreDetails
                  ? strings.hideDetailsBtn
                  : strings.seeMoreDetailsBtn,
              trailingIcon: _showMoreDetails
                  ? CupertinoIcons.chevron_up
                  : CupertinoIcons.chevron_down,
              variant: MindButtonVariant.soft,
              isFullWidth: true,
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _showMoreDetails = !_showMoreDetails);
              },
            ),
            const SizedBox(height: 16),

            if (_showMoreDetails) ...[
              if (nonDefaultTracks.isNotEmpty ||
                  conditionMarkers.isNotEmpty) ...[
                MindCard(
                  key: const ValueKey('insights-condition-tracks-card'),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.clinicalTracksSectionTitle,
                        style: LabTheme.textStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: tokens.ink,
                        ),
                      ),
                      if (nonDefaultTracks.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final track in nonDefaultTracks)
                              MindBadge(
                                label: track.localizedTitle(strings),
                                backgroundColor: tokens.cardTint,
                                textColor: tokens.ink,
                              ),
                          ],
                        ),
                      ],
                      if (conditionMarkers.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        for (final line in conditionMarkers)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• $line',
                              style: LabTheme.textStyle(
                                fontSize: 13.5,
                                color: tokens.ink2,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              // 1. Time Horizon Filter + Quick Self-Care Tools Shortcut
              MindSegmented(
                index: _rangeLabels
                    .indexOf(_selectedRange)
                    .clamp(0, _rangeLabels.length - 1),
                labels: _rangeLabels,
                onChanged: (idx) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedRange = _rangeLabels[idx];
                    _selectedPointIndex = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              _buildLiveCadenceAndToolsRow(
                context: context,
                tokens: tokens,
                traces: allTraces,
                strings: strings,
              ),
              const SizedBox(height: 18),

              // 2. Mood Trends Section
              Text(
                strings.moodTrendsHeader,
                style: TextStyle(
                  color: tokens.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: strings.isArabic ? 0.0 : -0.2,
                ),
              ),
              const SizedBox(height: 10),
              _buildMoodTrendsCard(context, tokens, traces, strings),
              const SizedBox(height: 18),

              // 2b. Affect Spectrum & Diurnal Rhythm
              if (baseline.emotionFrequencyMap.isNotEmpty ||
                  baseline.diurnalIntensityAverages.length >= 2 ||
                  baseline.multiEntryDaysCount > 0) ...[
                _buildAffectSpectrumAndDiurnalCard(
                  tokens,
                  baseline,
                  strings,
                ),
                const SizedBox(height: 18),
              ],

              // 2c. Daily Routine & Context Correlations
              if (baseline.contextTagCorrelations.isNotEmpty) ...[
                _buildDailyContextCorrelationsCard(
                  tokens,
                  baseline,
                  strings,
                ),
                const SizedBox(height: 18),
              ],

              // 2e. How a tough moment unfolds (Observed Loop)
              Builder(
                builder: (context) {
                  final loop = ForensicLoopLink.synthesize(
                    baseline: baseline,
                    cases: cases,
                    strings: strings,
                    excludePrivateCases: false,
                    includeSomatic: true,
                  );
                  if (!loop.hasSufficientSignal) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    children: [
                      ForensicLoopMapCard(
                        loop: loop,
                        strings: strings,
                      ),
                      const SizedBox(height: 18),
                    ],
                  );
                },
              ),

              // 2f. Non-Punitive Discovery Milestones
              if (allTraces.isNotEmpty) ...[
                DiscoveryMilestonesCard(
                  traces: allTraces,
                  summary: DiscoveryMilestonesService.compute(
                    traces: allTraces,
                    ledger: baseline.recoveryLedger,
                    strings: strings,
                  ),
                  strings: strings,
                ),
                const SizedBox(height: 18),
              ],

              // 3. Your Patterns Section
              _buildYourPatternsSection(
                context,
                tokens,
                analytics,
                baseline,
                allTraces,
                strings,
              ),
              const SizedBox(height: 18),

              // 4. Context & Mood Links
              if (traces.any((t) =>
                  (t.situation?.trim().isNotEmpty ?? false) ||
                  (t.behavioralResponse?.trim().isNotEmpty ?? false))) ...[
                _buildContextMoodLinksCard(context, traces, tokens, strings),
                const SizedBox(height: 18),
              ],

              // 5. Your Usual Rhythm Card
              _buildBaselineCard(context, baseline, tokens, strings),
              const SizedBox(height: 18),

              // 6. Pattern Awareness Divergences
              if (divergences.isNotEmpty) ...[
                Text(
                  strings.patternAwarenessTitle,
                  style: LabTheme.textStyle(
                    color: tokens.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                ...divergences.map(
                  (d) => _buildDivergenceCard(context, d, tokens, strings),
                ),
                const SizedBox(height: 18),
              ],

              // 7. Weekly Summary
              _buildWeeklyTherapistSummaryCard(
                context,
                weeklySummary,
                tokens,
                strings,
              ),
              const SizedBox(height: 18),
            ],

            // 8. Detailed Analytics Deep-Dive Button (Preserved Core)
            MindCard(
              padding: const EdgeInsets.all(16),
              onTap: () => context.go(AppRouter.track),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tokens.cardTint,
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                    ),
                    child: Icon(CupertinoIcons.chart_bar, size: 20, color: tokens.ink),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.fullProgressTrendsTitle,
                          style: TextStyle(
                            color: tokens.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.fullProgressTrendsSub,
                          style: TextStyle(color: tokens.ink2, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? CupertinoIcons.chevron_back
                        : CupertinoIcons.chevron_forward,
                    size: 15,
                    color: tokens.ink3,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 32),
        ],
        ),
      ),
    ),
  );
}

  Widget _buildLiveCadenceAndToolsRow({
    required BuildContext context,
    required MindTokens tokens,
    required List<MindTraceModel> traces,
    required AppStrings strings,
  }) {
    final now = DateTime.now();
    final loggedDateKeys = traces.map((t) => t.dateKey).toSet();
    final recentSevenDays = List<bool>.generate(7, (idx) {
      final d = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: 6 - idx));
      final key =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return loggedDateKeys.contains(key);
    });
    final weekLoggedCount = recentSevenDays.where((b) => b).length;
    final sorted = [...traces]..sort((a, b) => b.date.compareTo(a.date));
    final latestTrace = sorted.isNotEmpty ? sorted.first : null;
    final statusColor = latestTrace != null
        ? trackMoodOptionFor(latestTrace.overallMood).color
        : tokens.m1;

    return Row(
      children: [
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              border: Border.all(color: tokens.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$weekLoggedCount/7d',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < recentSevenDays.length; i++)
                      Container(
                        width: 7,
                        height: recentSevenDays[i] ? 16 : 8,
                        margin: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: recentSevenDays[i]
                              ? tokens.ink
                              : tokens.line,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        MindPressable(
          semanticLabel: strings.navObservatory,
          onPressed: () => context.push('/observatory'),
          borderRadius: BorderRadius.circular(tokens.buttonRadius),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.cardTint,
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              border: Border.all(
                color: tokens.ink.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.sparkles,
                  size: 16,
                  color: tokens.ink,
                ),
                const SizedBox(width: 7),
                Text(
                  strings.navObservatory,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMoodTrendsCard(
    BuildContext context,
    MindTokens tokens,
    List<MindTraceModel> traces,
    AppStrings strings,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final distinctDays = traces.map((t) => t.dateKey).toSet().length;
    if (distinctDays < 2) {
      final sortedSingle = [...traces]
        ..sort((a, b) => b.date.compareTo(a.date));
      final latest = sortedSingle.isNotEmpty ? sortedSingle.first : null;
      final pointColor = latest != null
          ? trackMoodOptionFor(latest.overallMood).color
          : tokens.m1;
      final normalizedY =
          latest != null ? ((latest.moodIntensity - 1) / 9.0).clamp(0.1, 0.9) : 0.5;

      return MindCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: pointColor.withValues(alpha: isDark ? 0.14 : 0.12),
                    border: Border.all(
                      color: pointColor.withValues(alpha: 0.42),
                    ),
                  ),
                  child: Icon(
                    CupertinoIcons.waveform_path_ecg,
                    size: 18,
                    color: latest != null
                        ? tokens.moodForegroundByKey(latest.overallMood)
                        : tokens.accentInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.calibratingChartTitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        strings.calibratingChartSub,
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.ink2,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MindBadge(
                  label: '$distinctDays/2d',
                  backgroundColor: pointColor.withValues(alpha: 0.12),
                  textColor: pointColor,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 62,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.surface2,
                borderRadius: BorderRadius.circular(tokens.chipRadius),
                border: Border.all(color: tokens.line),
              ),
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _CalibrationPreviewPainter(
                    hasPoint: latest != null,
                    normalizedY: normalizedY,
                    pointColor: pointColor,
                    gridColor: tokens.line,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final sortedTraces = [...traces]..sort((a, b) => a.date.compareTo(b.date));
    final recentTraces = sortedTraces.length > 14
        ? sortedTraces.sublist(sortedTraces.length - 14)
        : sortedTraces;
    final chartValues = recentTraces
        .map((t) => ((t.moodIntensity - 1) / 9.0).clamp(0.05, 0.95))
        .toList();
    final chartPointColors = recentTraces
        .map((t) => MindTokens.moodColor(AppMood.fromKey(t.overallMood)))
        .toList();
    final activeIdx = (_selectedPointIndex != null &&
            _selectedPointIndex! >= 0 &&
            _selectedPointIndex! < recentTraces.length)
        ? _selectedPointIndex!
        : recentTraces.length - 1;
    final selectedTrace = recentTraces[activeIdx];
    final activeLabel =
        '${strings.shortMonthName(selectedTrace.date.month)} ${selectedTrace.date.day} · ${selectedTrace.moodIntensity}/10';
    final activeNote = (selectedTrace.journalText?.trim().isNotEmpty ?? false)
        ? selectedTrace.journalText!.trim()
        : ((selectedTrace.situation?.trim().isNotEmpty ?? false)
            ? selectedTrace.situation!.trim()
            : '');
    final moodTitle = trackMoodLabel(selectedTrace.overallMood, strings);

    return MindCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 132,
                child: Padding(
                  padding: const EdgeInsets.only(top: 24, bottom: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        strings.chartHighLabel,
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink3,
                        ),
                      ),
                      Text(
                        strings.chartMidLabel,
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink3,
                        ),
                      ),
                      Text(
                        strings.chartLowLabel,
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SmoothSplineChart(
                  values: chartValues,
                  height: 132,
                  activePointIndex: activeIdx,
                  activePointLabel: activeLabel,
                  lineColor: tokens.m1,
                  pointColors: chartPointColors,
                  showDots: true,
                  onPointSelected: (idx) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedPointIndex = idx);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.surface2,
              borderRadius: BorderRadius.circular(tokens.chipRadius),
              border: Border.all(color: tokens.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: MindTokens.moodColor(AppMood.fromKey(selectedTrace.overallMood)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${strings.shortMonthName(selectedTrace.date.month)} ${selectedTrace.date.day} · $moodTitle (${selectedTrace.moodIntensity}/10)'
                    '${activeNote.isNotEmpty ? ' — "$activeNote"' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAffectSpectrumAndDiurnalCard(
    MindTokens tokens,
    PersonalBaseline baseline,
    AppStrings strings,
  ) {
    final feelingEntries = baseline.emotionFrequencyMap.entries.take(6).toList();
    final diurnal = baseline.diurnalIntensityAverages;
    String bucketLabel(DayTimeBucket b) => switch (b) {
      DayTimeBucket.morning => strings.morningBucketLabel,
      DayTimeBucket.afternoon => strings.afternoonBucketLabel,
      DayTimeBucket.evening => strings.eveningBucketLabel,
      DayTimeBucket.night => strings.nightBucketLabel,
    };

    return MindCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.affectSpectrumSectionTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ),
              if (baseline.averageIntraDaySwing != null &&
                  baseline.multiEntryDaysCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surface2,
                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                    border: Border.all(color: tokens.line),
                  ),
                  child: Text(
                    '±${baseline.averageIntraDaySwing!.toStringAsFixed(1)}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (feelingEntries.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              strings.recurringFeelingsLabel,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.ink2,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in feelingEntries)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface2,
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                      border: Border.all(color: tokens.line),
                    ),
                    child: Text(
                      '${AffectTaxonomy.localizedLabel(entry.key, strings)} · ${entry.value}',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (diurnal.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              strings.diurnalRhythmLabel,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.ink2,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final bucket in DayTimeBucket.values)
                  if (diurnal.containsKey(bucket))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: tokens.line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            bucketLabel(bucket),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.ink2,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${diurnal[bucket]!.toStringAsFixed(1)}/10',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyContextCorrelationsCard(
    MindTokens tokens,
    PersonalBaseline baseline,
    AppStrings strings,
  ) {
    final items = baseline.contextTagCorrelations.take(6).toList();
    return MindCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.dailyContextSectionTitle,
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            strings.dailyContextCorrelationSub,
            style: TextStyle(fontSize: 12, color: tokens.ink3),
          ),
          const SizedBox(height: 12),
          ...items.map((c) {
            final tag = DailyContextTags.byKey(c.tagKey);
            final metrics = <String>[
              '${c.occurrences}x',
              if (c.avgMoodIntensity != null)
                '${strings.metricMoodLabel}: ${c.avgMoodIntensity!.toStringAsFixed(1)}/10',
              if (c.avgSleepHours != null)
                '${strings.metricSleepLabel}: ${c.avgSleepHours!.toStringAsFixed(1)}h',
            ];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: tokens.surface2,
                  borderRadius: BorderRadius.circular(tokens.chipRadius),
                  border: Border.all(color: tokens.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          tag?.icon ?? CupertinoIcons.tag,
                          size: 16,
                          color: tokens.ink,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            DailyContextTags.localizedLabel(c.tagKey, strings),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: tokens.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 24),
                      child: Text(
                        metrics.join(' · '),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink2,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildYourPatternsSection(
    BuildContext context,
    MindTokens tokens,
    ProgressAnalyticsModel analytics,
    PersonalBaseline baseline,
    List<MindTraceModel> allTraces,
    AppStrings strings,
  ) {
    final insights = analytics.insights;
    final weekCutoff = DateTime.now().subtract(const Duration(days: 7));
    final recentWeek = allTraces
        .where((t) => !t.date.isBefore(weekCutoff))
        .toList();

    final weekSleeps = recentWeek
        .where((t) => t.sleepHours != null)
        .map((t) => t.sleepHours!)
        .toList();
    final avgWeekSleep = weekSleeps.isEmpty
        ? null
        : weekSleeps.reduce((a, b) => a + b) / weekSleeps.length;
    final avgWeekMood = recentWeek.isEmpty
        ? null
        : recentWeek.map((t) => t.moodIntensity).reduce((a, b) => a + b) /
            recentWeek.length;

    String? mostCommonMood;
    if (recentWeek.isNotEmpty) {
      final counts = <String, int>{};
      for (final t in recentWeek) {
        final m = t.overallMood.trim();
        if (m.isNotEmpty) {
          counts[m] = (counts[m] ?? 0) + 1;
        }
      }
      if (counts.isNotEmpty) {
        mostCommonMood = counts.entries
            .reduce((a, b) => a.value >= b.value ? a : b)
            .key;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                strings.yourPatternsHeader,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tokens.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: strings.isArabic ? 0.0 : -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            MindPressable(
              semanticLabel: strings.viewAllArrowLabel,
              onPressed: () => context.go(AppRouter.track),
              borderRadius: BorderRadius.circular(tokens.chipRadius),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.viewAllArrowLabel,
                        style: TextStyle(
                          color: tokens.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? CupertinoIcons.arrow_left
                            : CupertinoIcons.arrow_right,
                        size: 15,
                        color: tokens.ink,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (baseline.hasSufficientData && recentWeek.isNotEmpty) ...[
          MindCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (avgWeekSleep != null && baseline.averageSleepHours != null)
                  _buildDeltaComparisonRow(
                    tokens: tokens,
                    icon: CupertinoIcons.moon,
                    label: strings.baselineSleepComparisonTitle,
                    value: ProgressAnalyticsCalculator.describeDeltaVsBaseline(
                      recentAverage: avgWeekSleep,
                      baselineAverage: baseline.averageSleepHours!,
                      unit: 'h',
                      strings: strings,
                    ),
                  ),
                if (avgWeekMood != null &&
                    baseline.averageMoodIntensity != null) ...[
                  if (avgWeekSleep != null &&
                      baseline.averageSleepHours != null)
                    Divider(height: 18, thickness: 0.5, color: tokens.line),
                  _buildDeltaComparisonRow(
                    tokens: tokens,
                    icon: CupertinoIcons.speedometer,
                    label: strings.baselineMoodComparisonTitle,
                    value: ProgressAnalyticsCalculator.describeDeltaVsBaseline(
                      recentAverage: avgWeekMood,
                      baselineAverage: baseline.averageMoodIntensity!,
                      unit: '/10',
                      strings: strings,
                    ),
                  ),
                ],
                if (mostCommonMood != null) ...[
                  Divider(height: 18, thickness: 0.5, color: tokens.line),
                  _buildDeltaComparisonRow(
                    tokens: tokens,
                    icon: CupertinoIcons.tag,
                    label: strings.mostCommonThisWeekLabel,
                    value: trackMoodLabel(mostCommonMood, strings),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (insights.isEmpty)
          MindCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tokens.selectedTint,
                    border: Border.all(
                      color: tokens.m1.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    CupertinoIcons.sparkles,
                    size: 18,
                    color: tokens.accentInk,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    strings.isArabic
                        ? 'الأنماط قيد المعايرة: مع استمرارك في تسجيل الملاحظات اليومية، ستظهر هنا روابط دقيقة بين النوم والمزاج.'
                        : (strings.isFrench
                            ? 'Calibration en cours : à mesure que vous notez vos observations, les liens entre sommeil, humeur et stress apparaîtront ici.'
                            : 'Patterns calibrating: As you log observations over time, correlations between sleep, mood, and stress will appear here.'),
                    style: TextStyle(fontSize: 12, color: tokens.ink2, height: 1.4),
                  ),
                ),
              ],
            ),
          )
        else
          ...insights.take(3).map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MindCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => context.go(AppRouter.track),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.cardTint,
                      ),
                      child: Icon(
                        item.icon,
                        size: 19,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: TextStyle(
                              color: tokens.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.description,
                            style: TextStyle(
                              color: tokens.ink2,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? CupertinoIcons.chevron_back
                          : CupertinoIcons.chevron_forward,
                      size: 15,
                      color: tokens.ink3,
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildDeltaComparisonRow({
    required MindTokens tokens,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: tokens.ink),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContextMoodLinksCard(
    BuildContext context,
    List<MindTraceModel> traces,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final triggerStats = <String, List<int>>{};
    final helpedStats = <String, int>{};

    for (final t in traces) {
      if (t.situation != null && t.situation!.isNotEmpty) {
        for (final raw in t.situation!.split(',')) {
          final tag = raw.trim();
          if (tag.isEmpty) continue;
          triggerStats.putIfAbsent(tag, () => []).add(t.moodIntensity);
        }
      }
      if (t.behavioralResponse != null && t.behavioralResponse!.isNotEmpty) {
        for (final raw in t.behavioralResponse!.split(',')) {
          final tag = raw.trim();
          if (tag.isEmpty) continue;
          helpedStats[tag] = (helpedStats[tag] ?? 0) + 1;
        }
      }
    }

    final topTriggers = triggerStats.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final topHelpers = helpedStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return MindCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.circle_grid_hex, size: 17, color: tokens.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.triggerMoodCorrelationsTitle,
                  style: TextStyle(
                    color: tokens.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              MindBadge(label: _selectedRange),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            strings.triggerMoodCorrelationsSub,
            style: TextStyle(fontSize: 12.5, color: tokens.ink2, height: 1.35),
          ),
          if (topTriggers.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: topTriggers.take(4).map((e) {
                final avg = (e.value.reduce((a, b) => a + b) / e.value.length).toStringAsFixed(1);
                return MindBadge(
                  label: '${e.key} • $avg/10 (${e.value.length}x)',
                  backgroundColor: tokens.surface2,
                );
              }).toList(),
            ),
          ],
          if (topHelpers.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: topHelpers.take(3).map((e) {
                return MindBadge(
                  icon: CupertinoIcons.sparkles,
                  label: '${e.key} (${e.value}x)',
                  backgroundColor: tokens.cardTint,
                  textColor: tokens.ink,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBaselineCard(
    BuildContext context,
    PersonalBaseline baseline,
    MindTokens tokens,
    AppStrings strings,
  ) {
    return MindCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(CupertinoIcons.chart_bar_alt_fill, size: 16, color: tokens.ink),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        strings.personalBaselineTitle,
                        style: TextStyle(
                          color: tokens.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: MindBadge(
                  label: baseline.localizedStatusLabel(strings),
                  backgroundColor: baseline.hasEstablishedBaseline
                      ? tokens.cardTint
                      : tokens.surface2,
                  textColor: baseline.hasEstablishedBaseline
                      ? tokens.ink
                      : (baseline.hasSufficientData ? tokens.ink : tokens.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!baseline.hasSufficientData) ...[
            Row(
              children: [
                for (int step = 0; step < 3; step++) ...[
                  if (step > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: step < baseline.totalRecordedDays
                            ? tokens.ink
                            : tokens.line,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              strings.baselineNeedsMoreData,
              style: TextStyle(color: tokens.ink2, fontSize: 12.5),
            ),
          ] else ...[
            Text(
              strings.rollingNormalSubtitle,
              style: TextStyle(color: tokens.ink2, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _buildStatColumn(
                  strings.typicalSleepLabel,
                  baseline.averageSleepHours != null ? '${baseline.averageSleepHours}h' : '—',
                  tokens,
                ),
                const SizedBox(width: 8),
                _buildStatColumn(
                  strings.typicalEnergyLabel,
                  baseline.averageEnergyLevel != null ? '${baseline.averageEnergyLevel}/10' : '—',
                  tokens,
                ),
                const SizedBox(width: 8),
                _buildStatColumn(
                  strings.moodIntensityShortLabel,
                  baseline.averageMoodIntensity != null ? '${baseline.averageMoodIntensity}/10' : '—',
                  tokens,
                ),
              ],
            ),
            if (baseline.commonEmotions.isNotEmpty) ...[
              Divider(height: 24, thickness: 0.5, color: tokens.line),
              Text(
                '${strings.frequentEmotionsLabel}: ${baseline.commonEmotions.map((e) => trackMoodLabel(e, strings)).join(', ')}',
                style: TextStyle(color: tokens.ink3, fontSize: 12.0, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, MindTokens tokens) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.surface2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.ink3,
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: tokens.ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivergenceCard(
    BuildContext context,
    PatternDivergence d,
    MindTokens tokens,
    AppStrings strings,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MindCard(
        borderColor: tokens.ink,
        backgroundColor: tokens.cardTint.withValues(alpha: 0.35),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(CupertinoIcons.slider_horizontal_3, size: 16, color: tokens.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    d.title,
                    style: TextStyle(
                      color: tokens.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                MindBadge(label: d.timeWindow),
              ],
            ),
            const SizedBox(height: 10),
            ...d.contributingObservations.map((obs) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: tokens.ink, fontSize: 13)),
                      Expanded(
                        child: Text(
                          obs,
                          style: TextStyle(color: tokens.ink, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.chipRadius),
                border: Border.all(color: tokens.line, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.userCheckInQuestion,
                    style: TextStyle(color: tokens.ink, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.supportPlanPrompt,
                    style: TextStyle(color: tokens.ink2, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              d.uncertaintyStatement,
              style: TextStyle(
                color: tokens.ink3,
                fontSize: 12.0,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyTherapistSummaryCard(
    BuildContext context,
    WeeklySummaryReport report,
    MindTokens tokens,
    AppStrings strings,
  ) {
    return MindCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.weeklySummaryTitle,
                  style: TextStyle(
                    color: tokens.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(child: MindBadge(label: report.weekRange)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            report.whatChangedSummary,
            style: TextStyle(color: tokens.ink, fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 8),
          Text(
            report.sleepTrend,
            style: TextStyle(color: tokens.ink2, fontSize: 12.5),
          ),
          if (report.topSymptoms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${strings.recordedSymptomsPrefix}: ${report.topSymptoms.join(', ')}',
              style: TextStyle(color: tokens.ink3, fontSize: 12.0),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            strings.suggestedTherapyLabel,
            style: TextStyle(
              color: tokens.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          ...report.suggestedTherapyTopics.map((topic) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('— ', style: TextStyle(color: tokens.ink, fontSize: 12)),
                    Expanded(
                      child: Text(
                        topic,
                        style: TextStyle(color: tokens.ink, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _CalibrationPreviewPainter extends CustomPainter {
  const _CalibrationPreviewPainter({
    required this.hasPoint,
    required this.normalizedY,
    required this.pointColor,
    required this.gridColor,
  });

  final bool hasPoint;
  final double normalizedY;
  final Color pointColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final midPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0;

    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      midPaint,
    );

    if (!hasPoint) return;

    final px = size.width * 0.22;
    final py = size.height * (1.0 - normalizedY);

    final dashPaint = Paint()
      ..color = pointColor.withValues(alpha: 0.38)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const segments = 9;
    final dxStep = (size.width * 0.65) / segments;
    for (int i = 0; i < segments; i += 2) {
      canvas.drawLine(
        Offset(px + i * dxStep, py),
        Offset(px + (i + 1) * dxStep, py),
        dashPaint,
      );
    }

    canvas.drawCircle(
      Offset(px, py),
      9,
      Paint()..color = pointColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      Offset(px, py),
      4.5,
      Paint()..color = pointColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CalibrationPreviewPainter oldDelegate) {
    return hasPoint != oldDelegate.hasPoint ||
        normalizedY != oldDelegate.normalizedY ||
        pointColor != oldDelegate.pointColor ||
        gridColor != oldDelegate.gridColor;
  }
}
