import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/lab_theme.dart';
import '../../../../app/theme/mind_motion.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_badge.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_pressable.dart';
import '../../../../core/widgets/mind_strength_picker.dart';
import '../../../../core/widgets/mood_face.dart';
import '../../../mind_trace/domain/adaptive_tracking_engine.dart';
import '../../../mind_trace/domain/check_in_micro_mirror.dart';
import '../../../mind_trace/domain/mind_trace_model.dart';
import '../../../onboarding/domain/app_personalization_engine.dart';
import '../../../profile/domain/psychological_profile_model.dart';

/// Unified "One Job" Apple iOS daily check-in wizard for `Today` ([HomeScreen]).
///
/// Combines mood check-in + Illness x Care-Intensity adaptive metrics into one
/// calm step-by-step routine (1 question at a time, >= 56dp targets, zero
/// mandatory typing, pause/skip/edit anytime without guilt).
class DailyRoutineCard extends StatefulWidget {
  const DailyRoutineCard({
    super.key,
    required this.tokens,
    required this.strings,
    required this.isDark,
    required this.plan,
    required this.profile,
    required this.todayTrace,
    required this.traces,
    required this.todayTraces,
    required this.isClinicAccount,
    required this.loggedDaysThisWeek,
    required this.todayNoteController,
    required this.onSaveMood,
    required this.onUpdateTrace,
    this.onBreatheTap,
    this.onTalkAboutIt,
    this.overrideHour,
    this.largeTargets = false,
  });

  final MindTokens tokens;
  final AppStrings strings;
  final bool isDark;
  final AppPersonalizationPlan plan;
  final PsychologicalProfileModel? profile;
  final MindTraceModel? todayTrace;
  final List<MindTraceModel> traces;
  final List<MindTraceModel> todayTraces;
  final bool isClinicAccount;
  final int loggedDaysThisWeek;
  final TextEditingController todayNoteController;
  final Future<void> Function(
    String moodKey,
    int intensity, {
    bool createNew,
    String? note,
    bool isPrivate,
  })
  onSaveMood;
  final Future<void> Function(
    MindTraceModel Function(MindTraceModel? existing) updater,
  )
  onUpdateTrace;
  final VoidCallback? onBreatheTap;
  final ValueChanged<MindTraceModel>? onTalkAboutIt;
  final int? overrideHour;
  final bool largeTargets;

  @override
  State<DailyRoutineCard> createState() => _DailyRoutineCardState();
}

class _DailyRoutineCardState extends State<DailyRoutineCard> {
  bool _inWizard = false;
  bool _creatingNewMoment = false;
  bool _editingMoodOnly = false;
  int _stepIndex = 0; // 0 = Mood step, 1..N = Adaptive metric steps
  AppMood? _pickedMood;
  bool _showNoteInput = false;
  bool _keepPrivate = false;

  @override
  void initState() {
    super.initState();
    final trace = widget.todayTrace;
    _inWizard = trace == null || !trace.hasExplicitMood;
    _stepIndex = 0;
  }

  @override
  void didUpdateWidget(covariant DailyRoutineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldHasMood = oldWidget.todayTrace?.hasExplicitMood == true;
    final newHasMood = widget.todayTrace?.hasExplicitMood == true;
    if (oldHasMood && !newHasMood) {
      // Rolled over cleanly to a new day or cleared today's trace.
      _inWizard = true;
      _creatingNewMoment = false;
      _editingMoodOnly = false;
      _stepIndex = 0;
      _pickedMood = null;
      _showNoteInput = false;
      _keepPrivate = false;
    } else if (!oldHasMood &&
        newHasMood &&
        !_creatingNewMoment &&
        !_editingMoodOnly &&
        _pickedMood == null &&
        _stepIndex == 0) {
      // Async trace hydrated an existing explicit-mood log for today -> show summary.
      _inWizard = false;
      _stepIndex = 0;
    }
  }

  int get _effectiveHour => widget.overrideHour ?? DateTime.now().hour;
  bool get _isMorning => _effectiveHour >= 5 && _effectiveHour < 12;
  bool get _isAfternoon => _effectiveHour >= 12 && _effectiveHour < 18;

  String _pulseTitle(AppStrings strings) {
    if (_isMorning) return strings.morningPulseTitle;
    if (_isAfternoon) return strings.afternoonPulseTitle;
    return strings.eveningPulseTitle;
  }

  List<AdaptiveMetricSpec> _resolveSpecs() {
    if (widget.plan.isMinimalExplorationMode) {
      return const [];
    }
    return AdaptiveTrackingEngine.buildDailyRitual(
      profile: widget.profile,
      plan: widget.plan,
      todayTrace: widget.todayTrace,
      hour: _effectiveHour,
    );
  }

  MindTraceModel _baseOrNew(MindTraceModel? existing) {
    if (existing != null) return existing;
    final now = DateTime.now();
    return MindTraceModel(
      id: 'trace_${now.millisecondsSinceEpoch}',
      userId: widget.profile?.userId ?? 'local_user',
      date: now,
      overallMood: MindTraceModel.unrecordedMoodKey,
      moodIntensity: 0,
      selectedEmotions: const [],
      routineSlot: _isMorning ? 'morning' : 'evening',
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _handleStrengthTap(
    int intensity,
    List<AdaptiveMetricSpec> specs,
  ) async {
    final mood = _pickedMood ?? AppMood.calm;
    final noteText = widget.todayNoteController.text.trim();
    HapticFeedback.mediumImpact();

    final wasNewMoment = _creatingNewMoment;
    final wasMoodOnlyEdit = _editingMoodOnly;
    final wasPrivate = _keepPrivate;
    widget.todayNoteController.clear();

    if (wasNewMoment || wasMoodOnlyEdit || specs.isEmpty) {
      setState(() {
        _inWizard = false;
        _creatingNewMoment = false;
        _editingMoodOnly = false;
        _stepIndex = 0;
        _pickedMood = null;
        _showNoteInput = false;
        _keepPrivate = false;
      });
    } else {
      final firstUnanswered = specs.indexWhere(
        (s) => !AdaptiveTrackingEngine.isMetricCompleted(s.kind, widget.todayTrace),
      );
      if (firstUnanswered == -1) {
        setState(() {
          _inWizard = false;
          _stepIndex = 0;
          _pickedMood = null;
          _showNoteInput = false;
          _keepPrivate = false;
        });
      } else {
        setState(() {
          _inWizard = true;
          _stepIndex = firstUnanswered + 1;
          _pickedMood = null;
          _showNoteInput = false;
          _keepPrivate = false;
        });
      }
    }

    await widget.onSaveMood(
      mood.key,
      intensity,
      createNew: wasNewMoment,
      note: noteText.isEmpty ? null : noteText,
      isPrivate: wasPrivate,
    );
  }

  Future<void> _handleMetricOptionTap(
    AdaptiveMetricSpec spec,
    AdaptiveMetricOption opt,
    List<AdaptiveMetricSpec> specs,
  ) async {
    HapticFeedback.selectionClick();
    final nextStep = _stepIndex + 1;
    final hasNext = nextStep <= specs.length;

    setState(() {
      if (hasNext) {
        _stepIndex = nextStep;
      } else {
        _inWizard = false;
        _stepIndex = 0;
      }
    });

    await widget.onUpdateTrace(
      (existing) => AdaptiveTrackingEngine.applySelection(
        _baseOrNew(existing),
        spec.kind,
        opt,
        strings: widget.strings,
      ),
    );
  }

  void _advanceOrFinish(List<AdaptiveMetricSpec> specs) {
    HapticFeedback.selectionClick();
    if (_stepIndex < specs.length) {
      setState(() => _stepIndex += 1);
    } else {
      setState(() {
        _inWizard = false;
        _stepIndex = 0;
      });
    }
  }

  void _goBack(List<AdaptiveMetricSpec> specs) {
    HapticFeedback.selectionClick();
    if (_stepIndex > 0) {
      setState(() => _stepIndex -= 1);
    } else if (widget.todayTrace != null && widget.todayTrace!.hasExplicitMood) {
      setState(() {
        _inWizard = false;
        _creatingNewMoment = false;
        _editingMoodOnly = false;
        _pickedMood = null;
      });
    }
  }

  void _openQuestionsWizard(List<AdaptiveMetricSpec> specs) {
    if (specs.isEmpty) return;
    HapticFeedback.selectionClick();
    final firstOpen = specs.indexWhere(
      (s) => !AdaptiveTrackingEngine.isMetricCompleted(s.kind, widget.todayTrace),
    );
    setState(() {
      _inWizard = true;
      _creatingNewMoment = false;
      _editingMoodOnly = false;
      _stepIndex = firstOpen == -1 ? 1 : (firstOpen + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final strings = widget.strings;
    final specs = _resolveSpecs();
    final trace = widget.todayTrace;
    final hasMood = trace != null && trace.hasExplicitMood;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final showWizard = _inWizard || !hasMood;
    final activeFloodMood = !showWizard && hasMood
        ? AppMood.fromKey(trace.overallMood)
        : _pickedMood;

    final floodColor = activeFloodMood != null
        ? tokens.tint(
            MindTokens.moodColor(activeFloodMood),
            tokens.isDark ? 0.16 : 0.14,
          )
        : tokens.surface;

    final safeStep = _stepIndex.clamp(0, specs.length);

    return AnimatedContainer(
      key: const ValueKey<String>('home-daily-routine-card'),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: floodColor,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: activeFloodMood != null
              ? MindTokens.moodColor(activeFloodMood).withValues(alpha: 0.45)
              : tokens.line,
          width: 1.2,
        ),
        boxShadow: tokens.shadows,
      ),
      padding: EdgeInsets.all(widget.largeTargets ? 20 : 18),
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : MindMotion.standard,
        switchInCurve: MindMotion.iosCurve,
        switchOutCurve: MindMotion.iosCurve,
        child: showWizard
            ? _buildWizardBody(
                context: context,
                tokens: tokens,
                strings: strings,
                specs: specs,
                stepIndex: safeStep,
                hasExistingMood: hasMood,
              )
            : _buildDoneSummary(
                context: context,
                tokens: tokens,
                strings: strings,
                specs: specs,
                todayTrace: trace,
              ),
      ),
    );
  }

  Widget _buildWizardBody({
    required BuildContext context,
    required MindTokens tokens,
    required AppStrings strings,
    required List<AdaptiveMetricSpec> specs,
    required int stepIndex,
    required bool hasExistingMood,
  }) {
    final totalSteps = 1 + specs.length;
    final currentStepDisplay = (stepIndex + 1).clamp(1, totalSteps);

    return Column(
      key: ValueKey<String>('routine-wizard-step-$stepIndex'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (totalSteps > 1) ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isMorning
                        ? CupertinoIcons.sun_haze
                        : (_isAfternoon
                              ? CupertinoIcons.sun_max
                              : CupertinoIcons.moon_stars),
                    size: 16,
                    color: tokens.ink2,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _pulseTitle(strings),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LabTheme.textStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink2,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                strings.routineStepProgress(currentStepDisplay, totalSteps),
                style: LabTheme.textStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink2,
                ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(totalSteps, (i) {
              final active = i <= stepIndex;
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsetsDirectional.only(
                    end: i == totalSteps - 1 ? 0 : 5,
                  ),
                  decoration: BoxDecoration(
                    color: active ? tokens.primary : tokens.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
        ],
        if (stepIndex == 0 || specs.isEmpty)
          _buildMoodStep(
            context: context,
            tokens: tokens,
            strings: strings,
            specs: specs,
            canCancelToSummary: hasExistingMood,
          )
        else
          _buildMetricStep(
            context: context,
            tokens: tokens,
            strings: strings,
            spec: specs[stepIndex - 1],
            specs: specs,
          ),
      ],
    );
  }

  Widget _buildMoodStep({
    required BuildContext context,
    required MindTokens tokens,
    required AppStrings strings,
    required List<AdaptiveMetricSpec> specs,
    required bool canCancelToSummary,
  }) {
    final textScale = MediaQuery.textScalerOf(context).scale(16.0) / 16.0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.howAreYouRightNow,
                style: LabTheme.textStyle(
                  fontSize: widget.largeTargets ? 24 : 22,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: tokens.ink,
                ),
              ),
            ),
            if (canCancelToSummary)
              TextButton(
                onPressed: () => setState(() {
                  _inWizard = false;
                  _creatingNewMoment = false;
                  _editingMoodOnly = false;
                  _pickedMood = null;
                }),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  strings.cancelActionLabel,
                  style: LabTheme.textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink2,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = (constraints.maxWidth < 318 || textScale > 1.25 || widget.largeTargets)
                ? 2
                : 3;
            final tileWidth = (constraints.maxWidth - (cols - 1) * 10) / cols;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final mood in AppMood.values)
                  SizedBox(
                    width: tileWidth,
                    child: MoodFaceTile(
                      key: ValueKey<String>('today-mood-${mood.key}'),
                      mood: mood,
                      label: strings.plainMoodLabel(mood.key),
                      isSelected: _pickedMood == mood,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _pickedMood = mood);
                      },
                    ),
                  ),
              ],
            );
          },
        ),
        AnimatedSize(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: _pickedMood == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        strings.howStrongQuestion,
                        style: LabTheme.textStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      MindStrengthPicker(
                        selectedIntensity: null,
                        aLittleLabel: strings.strengthALittle,
                        mediumLabel: strings.strengthMedium,
                        aLotLabel: strings.strengthALot,
                        accentColor: MindTokens.moodColor(_pickedMood!),
                        onSelected: (intensity) =>
                            _handleStrengthTap(intensity, specs),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          MindBadge(
                            key: const ValueKey<String>(
                              'today-add-note-toggle',
                            ),
                            icon: CupertinoIcons.pencil,
                            label: strings.addOptionalNoteChip,
                            isSelected: _showNoteInput,
                            onTap: () => setState(
                              () => _showNoteInput = !_showNoteInput,
                            ),
                          ),
                          if (widget.isClinicAccount)
                            MindBadge(
                              key: const ValueKey<String>(
                                'today-keep-private-toggle',
                              ),
                              icon: _keepPrivate
                                  ? CupertinoIcons.lock_fill
                                  : CupertinoIcons.lock_open,
                              label: strings.keepJustForMeLabel,
                              isSelected: _keepPrivate,
                              onTap: () =>
                                  setState(() => _keepPrivate = !_keepPrivate),
                            ),
                        ],
                      ),
                      if (_showNoteInput) ...[
                        const SizedBox(height: 10),
                        TextField(
                          key: const ValueKey<String>('today-quick-note-field'),
                          controller: widget.todayNoteController,
                          maxLines: 2,
                          style: TextStyle(fontSize: 14, color: tokens.ink),
                          decoration: InputDecoration(
                            hintText: strings.quickNoteInputHint,
                            hintStyle: TextStyle(
                              fontSize: 13.5,
                              color: tokens.ink3,
                            ),
                            filled: true,
                            fillColor: tokens.surface,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                tokens.inputRadius,
                              ),
                              borderSide: BorderSide(color: tokens.line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                tokens.inputRadius,
                              ),
                              borderSide: BorderSide(color: tokens.line),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
        if (specs.isNotEmpty) ...[
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              key: const ValueKey<String>('routine-jump-to-questions-btn'),
              onPressed: () => setState(() => _stepIndex = 1),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      strings.routineReviewStepsBtn,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LabTheme.textStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink2,
                        isArabic: strings.isArabic,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    CupertinoIcons.forward,
                    size: 13,
                    color: tokens.ink2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMetricStep({
    required BuildContext context,
    required MindTokens tokens,
    required AppStrings strings,
    required AdaptiveMetricSpec spec,
    required List<AdaptiveMetricSpec> specs,
  }) {
    final trace = widget.todayTrace;
    final optionMinHeight = widget.largeTargets ? 64.0 : 56.0;
    final isLastStep = _stepIndex >= specs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          spec.localizedTitle(strings),
          style: LabTheme.textStyle(
            fontSize: widget.largeTargets ? 22 : 19,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: tokens.ink,
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < spec.options.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildFullWidthOptionTile(
            spec: spec,
            opt: spec.options[i],
            selected: AdaptiveTrackingEngine.isOptionSelected(
              spec.kind,
              spec.options[i],
              trace,
            ),
            minHeight: optionMinHeight,
            tokens: tokens,
            strings: strings,
            onTap: () => _handleMetricOptionTap(spec, spec.options[i], specs),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton.icon(
              key: const ValueKey<String>('routine-back-btn'),
              onPressed: () => _goBack(specs),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: Icon(
                strings.isArabic
                    ? CupertinoIcons.chevron_forward
                    : CupertinoIcons.chevron_back,
                size: 16,
                color: tokens.ink2,
              ),
              label: Text(
                strings.routineBackBtn,
                style: LabTheme.textStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink2,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey<String>('routine-skip-btn'),
              onPressed: () => _advanceOrFinish(specs),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                isLastStep
                    ? strings.routineFinishNowBtn
                    : strings.routineSkipStepBtn,
                style: LabTheme.textStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tokens.primary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFullWidthOptionTile({
    required AdaptiveMetricSpec spec,
    required AdaptiveMetricOption opt,
    required bool selected,
    required double minHeight,
    required MindTokens tokens,
    required AppStrings strings,
    required VoidCallback onTap,
  }) {
    final label = opt.localized(strings);
    final fg = selected ? tokens.onPrimary : tokens.ink;

    return MindPressable(
      key: ValueKey<String>(opt.widgetKey),
      selected: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      onPressed: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? tokens.primary : tokens.surface2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? tokens.primary : tokens.lineStrong,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            _MetricOptionLeading(
              spec: spec,
              opt: opt,
              selected: selected,
              tokens: tokens,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: LabTheme.textStyle(
                  fontSize: widget.largeTargets ? 17.0 : 15.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 8),
              Icon(
                CupertinoIcons.check_mark_circled_solid,
                size: 18,
                color: tokens.onPrimary,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDoneSummary({
    required BuildContext context,
    required MindTokens tokens,
    required AppStrings strings,
    required List<AdaptiveMetricSpec> specs,
    required MindTraceModel todayTrace,
  }) {
    final mood = AppMood.fromKey(todayTrace.overallMood);
    final moodLabel = strings.plainMoodLabel(todayTrace.overallMood);
    final strengthLabel = strings.strengthWordForIntensity(
      todayTrace.moodIntensity,
    );
    final ts = todayTrace.effectiveTimestamp;
    final timeStr =
        '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}';

    final mirror = CheckInMicroMirror.build(
      latestToday: todayTrace,
      todayTraces: widget.todayTraces.isEmpty
          ? [todayTrace]
          : widget.todayTraces,
      allTraces: widget.traces,
      strings: strings,
    );

    final answeredLabels = <String>[];
    for (final spec in specs) {
      for (final opt in spec.options) {
        if (AdaptiveTrackingEngine.isOptionSelected(
          spec.kind,
          opt,
          todayTrace,
        )) {
          answeredLabels.add(
            '${spec.localizedClinicianLabel(strings)}: ${opt.localized(strings)}',
          );
          break;
        }
      }
    }

    final completedCount = specs
        .where(
          (s) => AdaptiveTrackingEngine.isMetricCompleted(s.kind, todayTrace),
        )
        .length;
    final hasPendingMetrics = specs.isNotEmpty && completedCount < specs.length;
    final textScale = MediaQuery.textScalerOf(context).scale(16.0) / 16.0;

    return Column(
      key: const ValueKey<String>('routine-done-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            MoodFace(
              mood: mood,
              size: 56,
              isSelected: true,
              semanticLabel: moodLabel,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.youFeelTodayTitle(moodLabel),
                    style: LabTheme.textStyle(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$strengthLabel · $timeStr',
                    style: LabTheme.textStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (answeredLabels.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: answeredLabels
                .map(
                  (label) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: tokens.line,
                        width: MindTokens.hairline,
                      ),
                    ),
                    child: Text(
                      label,
                      style: LabTheme.textStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ],
        if (hasPendingMetrics) ...[
          const SizedBox(height: 12),
          MindButton(
            key: const ValueKey<String>('routine-open-questions-btn'),
            text:
                '${strings.routineReviewStepsBtn} ($completedCount/${specs.length})',
            leadingIcon: _isMorning
                ? CupertinoIcons.sun_haze
                : CupertinoIcons.moon_stars,
            variant: MindButtonVariant.soft,
            isFullWidth: true,
            onPressed: () => _openQuestionsWizard(specs),
          ),
        ],
        if (mirror.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            mirror,
            style: LabTheme.textStyle(
              fontSize: 13.0,
              height: 1.4,
              color: tokens.ink2,
              isArabic: strings.isArabic,
            ),
          ),
        ],
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final stack = constraints.maxWidth < 300 || textScale > 1.35;
            final breatheBtn = MindButton(
              text: strings.breatheQuickBtn,
              leadingIcon: CupertinoIcons.wind,
              variant: MindButtonVariant.secondary,
              isFullWidth: true,
              onPressed: widget.onBreatheTap,
            );
            final talkBtn = MindButton(
              text: strings.talkItOutBtn,
              leadingIcon: CupertinoIcons.chat_bubble,
              variant: MindButtonVariant.primary,
              isFullWidth: true,
              onPressed: widget.onTalkAboutIt != null
                  ? () => widget.onTalkAboutIt!(todayTrace)
                  : null,
            );
            if (stack) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  breatheBtn,
                  const SizedBox(height: 10),
                  talkBtn,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: breatheBtn),
                const SizedBox(width: 10),
                Expanded(child: talkBtn),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton(
              key: const ValueKey<String>('routine-edit-mood-btn'),
              onPressed: () => setState(() {
                _inWizard = true;
                _creatingNewMoment = false;
                _editingMoodOnly = true;
                _stepIndex = 0;
                _pickedMood = mood;
              }),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                strings.changeMoodLink,
                style: LabTheme.textStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink2,
                ),
              ),
            ),
            if (specs.isNotEmpty && !hasPendingMetrics)
              TextButton(
                key: const ValueKey<String>('routine-edit-questions-btn'),
                onPressed: () => setState(() {
                  _inWizard = true;
                  _creatingNewMoment = false;
                  _editingMoodOnly = false;
                  _stepIndex = 1;
                }),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  strings.routineReviewStepsBtn,
                  style: LabTheme.textStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink2,
                  ),
                ),
              ),
            TextButton(
              key: const ValueKey<String>('routine-add-moment-btn'),
              onPressed: () => setState(() {
                _inWizard = true;
                _creatingNewMoment = true;
                _editingMoodOnly = false;
                _stepIndex = 0;
                _pickedMood = null;
              }),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                strings.logNewMomentLink,
                style: LabTheme.textStyle(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w700,
                  color: tokens.primary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetricOptionLeading extends StatelessWidget {
  const _MetricOptionLeading({
    required this.spec,
    required this.opt,
    required this.selected,
    required this.tokens,
  });

  final AdaptiveMetricSpec spec;
  final AdaptiveMetricOption opt;
  final bool selected;
  final MindTokens tokens;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? tokens.onPrimary : tokens.ink2;
    switch (spec.style) {
      case AdaptiveMetricVisualStyle.sleepArc:
        return Icon(CupertinoIcons.moon, size: 18, color: fg);
      case AdaptiveMetricVisualStyle.energyBattery:
        final bars = opt.level1to4.clamp(1, 4);
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 1; i <= 4; i++) ...[
              if (i > 1) const SizedBox(width: 2),
              Container(
                width: 3,
                height: 5.0 + (i * 2.5),
                decoration: BoxDecoration(
                  color: i <= bars
                      ? (selected ? tokens.onPrimary : tokens.primary)
                      : tokens.lineStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        );
      case AdaptiveMetricVisualStyle.bubbleMeter:
        final lvl = opt.level1to4.clamp(1, 4);
        final fill = selected
            ? tokens.onPrimary
            : (lvl <= 1
                  ? MindTokens.moodCalm
                  : (lvl == 2
                        ? MindTokens.moodGood
                        : (lvl == 3
                              ? MindTokens.moodRestless
                              : MindTokens.moodFrustrated)));
        return Container(
          width: 8.0 + (lvl * 2.0),
          height: 8.0 + (lvl * 2.0),
          decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
        );
      case AdaptiveMetricVisualStyle.pillRow:
        final icon = switch (opt.key) {
          'walk' => CupertinoIcons.arrow_right_circle,
          'talked' => CupertinoIcons.chat_bubble_2,
          'heavy_work' => CupertinoIcons.briefcase,
          'rest' => CupertinoIcons.sparkles,
          'yes' => CupertinoIcons.check_mark_circled,
          'not_yet' => CupertinoIcons.clock,
          'not_scheduled' => CupertinoIcons.minus_circle,
          'partly' => CupertinoIcons.hourglass,
          'no' => CupertinoIcons.shuffle,
          'passed' => CupertinoIcons.wind,
          'paused' => CupertinoIcons.pause_circle,
          'acted' => CupertinoIcons.refresh,
          'none' => CupertinoIcons.checkmark_shield,
          'one' => CupertinoIcons.waveform,
          'multiple' => CupertinoIcons.exclamationmark_triangle,
          _ => CupertinoIcons.circle,
        };
        return Icon(icon, size: 18, color: fg);
    }
  }
}
