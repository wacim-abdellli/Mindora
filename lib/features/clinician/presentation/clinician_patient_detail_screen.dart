import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/localization/mind_formatters.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/widgets/mind_badge.dart';
import '../../../core/widgets/mind_banner.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_card.dart';
import '../../../core/widgets/mind_dialog.dart';
import '../../../core/widgets/mind_nav_bar.dart';
import '../../../core/widgets/mind_pill.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mind_segmented.dart';
import '../../../core/widgets/mind_sheet.dart';
import '../../../core/widgets/mind_skeleton.dart';
import '../../../core/widgets/mind_switch.dart';
import '../../../core/widgets/mind_toast.dart';
import '../../clinic_sync/controllers/clinic_sync_providers.dart';
import '../../clinic_sync/domain/clinic_account_models.dart';
import '../../insights/domain/forensic_loop_model.dart';
import '../../insights/domain/personal_baseline_model.dart';
import '../../insights/presentation/widgets/forensic_loop_map_card.dart';
import '../../insights/presentation/widgets/observed_stabilizers_card.dart';
import '../../mind_trace/domain/adaptive_tracking_engine.dart';
import '../../mind_trace/domain/affect_taxonomy.dart';
import '../../mind_trace/domain/daily_context_tags.dart';
import '../../mind_trace/domain/mind_trace_model.dart';
import '../../observatory/domain/default_symptom_library.dart';
import '../../profile/domain/care_intensity_tier.dart';
import '../../profile/domain/clinical_condition_catalog.dart';
import '../../profile/domain/psychological_profile_model.dart';
import '../../track/presentation/widgets/track_mood_utils.dart';
import '../controllers/clinician_providers.dart';
import '../domain/clinician_models.dart';
import '../domain/post_visit_focus_model.dart';
import '../domain/visit_diff_model.dart';
import 'widgets/clinical_brief_preview_sheet.dart';
import 'widgets/clinician_record_editor_sheets.dart';
import 'widgets/clinician_sleep_bar_chart.dart';
import 'widgets/compose_post_visit_focus_sheet.dart';
import 'widgets/create_patient_account_sheet.dart';

final _dossierClinicAccountProvider =
    FutureProvider.autoDispose.family<ClinicPatientAccount?, String>(
      (ref, patientId) =>
          ref.watch(clinicAuthRepositoryProvider).getPatientAccount(patientId),
    );

enum _TimelineWindow { all, days7, days30 }

/// Complete 360° psychiatric patient clinical profile (`Overview`, `Timeline`,
/// `Cases`, `Notes`) with strict provenance separation between:
/// 1. Clinician-documented diagnoses, medications, allergies & clinical history
/// 2. Patient-reported longitudinal tracking & consented profile
/// 3. Non-diagnostic AI-assisted self-reflections
class ClinicianPatientDetailScreen extends ConsumerStatefulWidget {
  const ClinicianPatientDetailScreen({
    super.key,
    required this.patientId,
    this.embedded = false,
    this.autoMarkReviewed = true,
  });

  final String patientId;
  final bool embedded;
  final bool autoMarkReviewed;

  @override
  ConsumerState<ClinicianPatientDetailScreen> createState() =>
      _ClinicianPatientDetailScreenState();
}

class _ClinicianPatientDetailScreenState
    extends ConsumerState<ClinicianPatientDetailScreen> {
  int _segmentIndex = 0;
  _TimelineWindow _timelineWindow = _TimelineWindow.all;
  bool _morePatternsExpanded = false;
  bool? _manageAccessExpanded;
  bool _historyExpanded = false;
  bool _selfProfileExpanded = false;
  bool _consentExpanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoMarkReviewed) {
      _scheduleMarkReviewed();
    }
  }

  @override
  void didUpdateWidget(covariant ClinicianPatientDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.patientId != oldWidget.patientId) {
      _segmentIndex = 0;
      _timelineWindow = _TimelineWindow.all;
      _morePatternsExpanded = false;
      _manageAccessExpanded = null;
      _historyExpanded = false;
      _selfProfileExpanded = false;
      _consentExpanded = false;
      if (widget.autoMarkReviewed) {
        _scheduleMarkReviewed();
      }
    }
  }

  void _scheduleMarkReviewed() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(clinicianRosterProvider.notifier)
            .markReviewed(widget.patientId);
      }
    });
  }

  Future<void> _copyEhrSummary(
    ClinicianPatientRecord record,
    AppStrings strings,
  ) async {
    final summary = ref
        .read(clinicianSyncServiceProvider)
        .generateEhrClinicalNote(record, strings);
    await Clipboard.setData(ClipboardData(text: summary));
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    showMindToast(
      context,
      strings.ehrCopiedSnackbar,
      variant: MindToastVariant.success,
    );
  }

  String _dayBucketLabel(DayTimeBucket bucket, AppStrings strings) {
    return switch (bucket) {
      DayTimeBucket.morning => strings.morningBucketLabel,
      DayTimeBucket.afternoon => strings.afternoonBucketLabel,
      DayTimeBucket.evening => strings.eveningBucketLabel,
      DayTimeBucket.night => strings.nightBucketLabel,
    };
  }

  String _formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  String _symptomTitle(String id, AppStrings strings) {
    for (final entry in DefaultSymptomLibrary.entries) {
      if (entry.id == id) return entry.title(strings);
    }
    return id.replaceAll('sym_', '').replaceAll('_', ' ');
  }

  ({String label, Color bg, Color fg}) _accountStatusBadgeData(
    ClinicAccountStatus status,
    MindTokens tokens,
    AppStrings strings,
  ) {
    return switch (status) {
      ClinicAccountStatus.pendingFirstLogin => (
        label: strings.awaitingFirstLoginBadge,
        bg: tokens.warningSoft,
        fg: tokens.warning,
      ),
      ClinicAccountStatus.paused => (
        label: strings.accountPausedBadge,
        bg: tokens.safetySoft,
        fg: tokens.safety,
      ),
      ClinicAccountStatus.active => (
        label: strings.accountActiveBadge,
        bg: tokens.primarySoft,
        fg: tokens.ink,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final rosterAsync = ref.watch(clinicianRosterProvider);
    final roster = rosterAsync.value ?? const <ClinicianPatientRecord>[];

    ClinicianPatientRecord? record;
    for (final item in roster) {
      if (item.patientId == widget.patientId) {
        record = item;
        break;
      }
    }

    if (rosterAsync.isLoading && record == null) {
      const loader = Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            MindSkeleton.card(height: 88),
            SizedBox(height: 12),
            MindSkeleton.card(height: 160),
          ],
        ),
      );
      if (widget.embedded) {
        return ColoredBox(color: tokens.bg, child: loader);
      }
      return Scaffold(backgroundColor: tokens.bg, body: SafeArea(child: loader));
    }

    if (record == null) {
      final hasLoadError = rosterAsync.hasError;
      final notFoundBody = Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: hasLoadError
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MindBanner(
                      body: strings.genericActionError,
                      tone: MindBannerTone.safety,
                      actionLabel: strings.tryAgainBtn,
                      onAction: () => ref.invalidate(clinicianRosterProvider),
                    ),
                    if (!widget.embedded) ...[
                      const SizedBox(height: 16),
                      MindButton(
                        text: strings.backToPatientsBtn,
                        variant: MindButtonVariant.soft,
                        isFullWidth: true,
                        onPressed: () {
                          final router = GoRouter.maybeOf(context);
                          if (router != null) {
                            router.go(AppRouter.clinician);
                          } else {
                            Navigator.of(context).maybePop();
                          }
                        },
                      ),
                    ],
                  ],
                )
              : MindCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.folder, size: 28, color: tokens.ink2),
                      const SizedBox(height: 12),
                      Text(
                        strings.patientNotFoundTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      if (!widget.embedded) ...[
                        const SizedBox(height: 16),
                        MindButton(
                          text: strings.backToPatientsBtn,
                          isFullWidth: true,
                          onPressed: () {
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              router.go(AppRouter.clinician);
                            } else {
                              Navigator.of(context).maybePop();
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      );

      if (widget.embedded) {
        return ColoredBox(color: tokens.bg, child: notFoundBody);
      }
      return Scaffold(
        backgroundColor: tokens.bg,
        appBar: const MindNavBar(showBottomBorder: false),
        body: notFoundBody,
      );
    }

    final patientRecord = record;
    final account =
        ref.watch(_dossierClinicAccountProvider(patientRecord.patientId)).value;
    final inbox =
        ref.watch(dossierPatientInboxProvider(patientRecord.patientId)).value;

    final dossierContent = Column(
      children: [
        // Pinned Clinical Identity & Alert Header
        _buildPinnedClinicalHeader(
          context: context,
          record: patientRecord,
          account: account,
          activeFocusPlan: inbox?.activeFocusPlan,
          tokens: tokens,
          strings: strings,
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
          child: MindSegmented(
            index: _segmentIndex,
            labels: [
              strings.dossierTabOverview,
              strings.dossierTabTimeline,
              strings.dossierTabCases,
              strings.dossierTabNotes,
            ],
            onChanged: (idx) => setState(() => _segmentIndex = idx),
          ),
        ),

        Expanded(
          child: switch (_segmentIndex) {
            0 => _buildOverviewTab(
              patientRecord,
              inbox?.activeFocusPlan,
              tokens,
              strings,
            ),
            1 => _buildTimelineTab(patientRecord, tokens, strings),
            2 => _buildCasesTab(patientRecord, tokens, strings),
            _ => _buildNotesTab(
              context,
              patientRecord,
              account,
              tokens,
              strings,
            ),
          },
        ),
      ],
    );

    if (widget.embedded) {
      return ColoredBox(color: tokens.bg, child: dossierContent);
    }

    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(child: dossierContent),
    );
  }

  Widget _buildPinnedClinicalHeader({
    required BuildContext context,
    required ClinicianPatientRecord record,
    required ClinicPatientAccount? account,
    required PostVisitFocusPlan? activeFocusPlan,
    required MindTokens tokens,
    required AppStrings strings,
  }) {
    final cr = record.clinicalRecord;
    final statusBadge = account != null
        ? _accountStatusBadgeData(account.status, tokens, strings)
        : null;
    final formattedName = _formatDossierDisplayName(record.displayName);

    final metaParts = <String>[
      if (cr.clinicFileNumber.trim().isNotEmpty) '#${cr.clinicFileNumber.trim()}',
      if (account != null) strings.localizedAgeRange(account.ageRange),
      if (cr.biologicalSex.trim().isNotEmpty) cr.biologicalSex.trim(),
      if (cr.phone.trim().isNotEmpty)
        MindFormatters.ltrIsolate(cr.phone.trim())
      else if (account != null)
        MindFormatters.ltrIsolate(account.loginIdentifier),
      strings.daysWindowLabel(record.latestPacket.consentScope.windowDays),
      strings.momentsLoggedLabel(record.latestPacket.traces.length),
    ];

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        widget.embedded ? 18 : 8,
        widget.embedded ? 12 : 8,
        12,
        6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (!widget.embedded) ...[
                IconButton(
                  tooltip: strings.backToPatientsBtn,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(CupertinoIcons.back, color: tokens.ink),
                  onPressed: () {
                    final nav = Navigator.of(context);
                    if (nav.canPop()) {
                      nav.pop();
                    } else {
                      GoRouter.maybeOf(context)?.go(AppRouter.clinician);
                    }
                  },
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          formattedName,
                          textDirection: RegExp(r'[\u0600-\u06FF]')
                                  .hasMatch(formattedName)
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        if (statusBadge != null)
                          Semantics(
                            label: statusBadge.label,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: account?.status ==
                                        ClinicAccountStatus.active
                                    ? tokens.success
                                    : (account?.status ==
                                              ClinicAccountStatus.paused
                                          ? tokens.safety
                                          : tokens.ink3),
                              ),
                            ),
                          ),
                        if (record.isDemoCase)
                          Text(
                            strings.demoDatasetBadge,
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                              color: tokens.ink3,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.ink2,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: strings.previewClinicalBriefBtn,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(CupertinoIcons.doc_text, color: tokens.ink),
                onPressed: () => ClinicalBriefPreviewSheet.show(
                  context,
                  record: record,
                  activeFocusPlan: activeFocusPlan,
                ),
              ),
              IconButton(
                tooltip: strings.copyEhrSummaryBtn,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(CupertinoIcons.doc_on_clipboard, color: tokens.ink),
                onPressed: () => _copyEhrSummary(record, strings),
              ),
            ],
          ),
          // Urgent Alerts Strip only (Safety Pause, Allergies, Mark Reviewed)
          if (record.hasSafetyPauseAlert ||
              cr.allergies.isNotEmpty ||
              record.hasUnreviewedUpdate)
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: widget.embedded ? 0 : 10,
                top: 6,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (record.hasSafetyPauseAlert)
                    MindBadge(
                      key: const ValueKey<String>('dossier-safety-pause-alert'),
                      icon: CupertinoIcons.exclamationmark_triangle,
                      label: strings.safetyPauseAlertBadge,
                      backgroundColor: tokens.safetySoft,
                      borderColor: tokens.safety,
                      textColor: tokens.safety,
                      onTap: () => setState(() => _segmentIndex = 2),
                    ),
                  if (cr.allergies.isNotEmpty)
                    MindBadge(
                      icon: CupertinoIcons.exclamationmark_circle,
                      label:
                          '${strings.allergiesTitle}: ${cr.allergies.map((a) => a.substance).join(', ')}',
                      backgroundColor: tokens.warningSoft,
                      borderColor: tokens.warning,
                      textColor: tokens.warning,
                      onTap: () => ClinicianAllergySheet.show(
                        context,
                        patientId: record.patientId,
                        currentRecord: cr,
                        existing: cr.allergies.first,
                      ),
                    ),
                  if (record.hasUnreviewedUpdate)
                    MindBadge(
                      key: const ValueKey<String>('dossier-mark-reviewed-btn'),
                      icon: CupertinoIcons.check_mark_circled,
                      label: strings.markReviewedBtn,
                      backgroundColor: tokens.primarySoft,
                      textColor: tokens.ink,
                      onTap: () async {
                        await ref
                            .read(clinicianRosterProvider.notifier)
                            .markReviewed(record.patientId);
                        if (context.mounted) {
                          showMindToast(
                            context,
                            strings.reviewedToast,
                            variant: MindToastVariant.success,
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 0: CLINICAL OVERVIEW (60-SECOND PRE-VISIT SCAN)
  // ---------------------------------------------------------------------------
  Widget _buildOverviewTab(
    ClinicianPatientRecord record,
    PostVisitFocusPlan? activeFocusPlan,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final packet = record.latestPacket;
    final scope = packet.consentScope;
    final baseline = record.baseline;
    final signals = record.clinicianShiftSignals(strings);
    final agenda = packet.preVisitAgenda;
    final days7 = record.last7DaysTelemetry();
    final hasAnySleep7d =
        scope.includeSleepEnergyAnxiety &&
        days7.any((d) => d.sleepHours != null);

    return ListView(
      key: PageStorageKey<String>('dossier_overview_${record.patientId}'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        // 0. Urgent Safety Pause Banner (if triggered in any shared reflection)
        if (record.hasSafetyPauseAlert) ...[
          MindBanner(
            body: strings.safetyPauseAlertBanner,
            tone: MindBannerTone.safety,
            actionLabel: strings.dossierTabCases,
            onAction: () => setState(() => _segmentIndex = 2),
          ),
          const SizedBox(height: 14),
        ],

        // 1. Visual 7-Day Sleep + Telemetry Table + Terse Signals (Scannable in 2 seconds)
        Text(
          strings.recentVsBaselineTitle,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: tokens.ink2,
          ),
        ),
        const SizedBox(height: 8),
        MindCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasAnySleep7d) ...[
                ClinicianSleepBarChart(days: days7, strings: strings),
                Divider(height: 16, color: tokens.line),
              ],
              _buildBaselineDeltaTable(
                tokens: tokens,
                strings: strings,
                recent: record.recentBaseline,
                baseline: baseline,
                includeSomatic: scope.includeSleepEnergyAnxiety,
              ),
              if (signals.isNotEmpty) ...[
                Divider(height: 14, color: tokens.line),
                for (var i = 0; i < signals.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i < signals.length - 1 ? 6 : 0,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.arrow_up_right,
                          size: 14,
                          color: tokens.safety,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${signals[i].title} · ${signals[i].detail}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),

        // 2. Patient Pre-Visit Agenda (including focusPlanFeedback)
        if (scope.includePreVisitAgenda && agenda != null && !agenda.isEmpty) ...[
          const SizedBox(height: 14),
          MindCard(
            variant: MindCardVariant.tint,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.preVisitTopicsLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink2,
                  ),
                ),
                const SizedBox(height: 8),
                if (agenda.selectedTopics.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: agenda.selectedTopics
                        .map(
                          (topic) => MindBadge(
                            label: strings.localizedPreVisitTopic(topic),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                ],
                if (agenda.patientQuestion.trim().isNotEmpty) ...[
                  Text(
                    agenda.patientQuestion.trim(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                      height: 1.35,
                    ),
                  ),
                ],
                if (agenda.whatHelpedRecently.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${strings.preVisitHelpedSubLabel}: ${agenda.whatHelpedRecently.trim()}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.ink2,
                      height: 1.35,
                    ),
                  ),
                ],
                if (agenda.focusPlanFeedback.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  MindBadge(
                    icon: CupertinoIcons.calendar,
                    label:
                        '${strings.focusFeedbackClinicianLabel}: ${agenda.focusPlanFeedback.trim()}',
                    backgroundColor: tokens.surface2,
                    borderColor: tokens.lineStrong,
                    textColor: tokens.ink,
                  ),
                ],
              ],
            ),
          ),
        ],

        if (record.visitDiff != null) ...[
          const SizedBox(height: 14),
          _buildVisitDiffCard(
            tokens,
            strings,
            record.visitDiff!,
            scope,
            hideFocusFeedback:
                scope.includePreVisitAgenda &&
                agenda != null &&
                agenda.focusPlanFeedback.trim().isNotEmpty,
          ),
        ],

        // 3. Active Between-Session Focus Plan (if sent by Doctor)
        if (activeFocusPlan != null &&
            activeFocusPlan.focusItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildActiveFocusPlanCard(
            record: record,
            plan: activeFocusPlan,
            tokens: tokens,
            strings: strings,
          ),
        ],

        // 4. Compact Clinical Record (Diagnoses, Meds, Allergies, History)
        const SizedBox(height: 14),
        _buildClinicianRecordCard(record, tokens, strings),

        // 5. Collapsed Secondary Patterns, Background & Consent Disclosure
        const SizedBox(height: 14),
        MindCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MindPressable(
                key: const ValueKey<String>('dossier-more-patterns-btn'),
                onPressed: () => setState(
                  () => _morePatternsExpanded = !_morePatternsExpanded,
                ),
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.layers,
                          size: 16,
                          color: tokens.ink2,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            strings.patternsBackgroundTitle,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: tokens.ink,
                            ),
                          ),
                        ),
                        Icon(
                          _morePatternsExpanded
                              ? CupertinoIcons.chevron_up
                              : CupertinoIcons.chevron_down,
                          size: 15,
                          color: tokens.ink3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_morePatternsExpanded) ...[
                Divider(height: 1, color: tokens.line),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (scope.includePsychologicalProfile &&
                          packet.profileSnapshot != null) ...[
                        _buildSelfReportedProfileAccordion(
                          packet.profileSnapshot!,
                          tokens,
                          strings,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (scope.includeMoodMetrics)
                        Builder(
                          builder: (context) {
                            final tracks = ClinicalConditionCatalog.resolveTracks(
                              record.latestPacket.profileSnapshot,
                            );
                            final markers =
                                AdaptiveTrackingEngine.summarizeConditionMarkers(
                                  record.latestPacket.traces,
                                  tracks,
                                  strings,
                                );
                            final explicitTracks = tracks
                                .where((t) => t != ClinicalTrack.generalWellness)
                                .toList(growable: false);
                            if (markers.isEmpty && explicitTracks.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                MindCard(
                                  key: const ValueKey(
                                    'clinician-condition-markers-card',
                                  ),
                                  variant: MindCardVariant.flat,
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.doctorDossierConditionMarkersTitle,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: tokens.ink,
                                        ),
                                      ),
                                      if (explicitTracks.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          children: [
                                            for (final t in explicitTracks)
                                              MindBadge(
                                                label: t.localizedTitle(strings),
                                                backgroundColor: tokens.cardTint,
                                                textColor: tokens.ink,
                                              ),
                                          ],
                                        ),
                                      ],
                                      if (markers.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        for (final line in markers)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 4,
                                            ),
                                            child: Text(
                                              '• $line',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: tokens.ink2,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                            );
                          },
                        ),
                      if (baseline.emotionFrequencyMap.isNotEmpty ||
                          baseline.diurnalIntensityAverages.isNotEmpty) ...[
                        MindCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.affectSpectrumSectionTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink,
                                ),
                              ),
                              if (baseline.emotionFrequencyMap.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: baseline.emotionFrequencyMap.entries
                                      .take(6)
                                      .map((e) {
                                        return MindBadge(
                                          label:
                                              '${AffectTaxonomy.localizedLabel(e.key, strings)} (${MindFormatters.times(e.value, strings)})',
                                        );
                                      })
                                      .toList(),
                                ),
                              ],
                              if (baseline.diurnalIntensityAverages.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: DayTimeBucket.values
                                      .where(
                                        (b) => baseline.diurnalIntensityAverages
                                            .containsKey(b),
                                      )
                                      .map(
                                        (b) => MindBadge(
                                          label:
                                              '${_dayBucketLabel(b, strings)}: ${strings.strengthWordForIntensity(baseline.diurnalIntensityAverages[b]!.round())}',
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (scope.includeSleepEnergyAnxiety &&
                          baseline.contextTagCorrelations.isNotEmpty) ...[
                        MindCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.dailyContextSectionTitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink2,
                                ),
                              ),
                              const SizedBox(height: 8),
                              for (var i = 0;
                                  i <
                                      baseline.contextTagCorrelations
                                          .take(6)
                                          .length;
                                  i++) ...[
                                if (i > 0) Divider(height: 1, color: tokens.line),
                                Builder(
                                  builder: (context) {
                                    final c =
                                        baseline.contextTagCorrelations[i];
                                    final tag = DailyContextTags.byKey(c.tagKey);
                                    final metrics = <String>[
                                      MindFormatters.times(
                                        c.occurrences,
                                        strings,
                                      ),
                                      if (c.avgMoodIntensity != null)
                                        strings.strengthWordForIntensity(
                                          c.avgMoodIntensity!.round(),
                                        ),
                                      if (c.avgSleepHours != null)
                                        MindFormatters.hours(
                                          c.avgSleepHours!,
                                          strings,
                                        ),
                                    ];
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 2,
                                            ),
                                            child: Icon(
                                              tag?.icon ?? CupertinoIcons.tag,
                                              size: 15,
                                              color: tokens.ink2,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  DailyContextTags.localizedLabel(
                                                    c.tagKey,
                                                    strings,
                                                  ),
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w600,
                                                    color: tokens.ink,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  metrics.join(' · '),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: tokens.ink2,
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
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (scope.includeMoodMetrics &&
                          baseline.recoveryLedger.hasEvidence) ...[
                        ObservedStabilizersCard(
                          ledger: baseline.recoveryLedger,
                          strings: strings,
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (scope.includeMoodMetrics)
                        Builder(
                          builder: (context) {
                            final loop = ForensicLoopLink.synthesize(
                              baseline: baseline,
                              cases: scope.includeSharedCases
                                  ? packet.sharedCases
                                  : const [],
                              strings: strings,
                              excludePrivateCases: true,
                              includeSomatic: scope.includeSleepEnergyAnxiety,
                            );
                            if (!loop.hasSufficientSignal) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: ForensicLoopMapCard(
                                loop: loop,
                                strings: strings,
                              ),
                            );
                          },
                        ),
                      _buildConsentScopeFooter(scope, tokens, strings),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClinicianRecordCard(
    ClinicianPatientRecord record,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final cr = record.clinicalRecord;

    Widget actionLink({
      required Key key,
      required String label,
      required VoidCallback onTap,
    }) {
      return MindPressable(
        key: key,
        semanticLabel: label,
        onPressed: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              widthFactor: 1.0,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.accentInk,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return MindCard(
      key: const ValueKey<String>('dossier-clinical-record-card'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.clinicalSummaryTitle,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 6),

          // 1. Diagnoses row(s)
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.documentedDiagnosesTitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink2,
                  ),
                ),
              ),
              actionLink(
                key: const ValueKey<String>('dossier-add-dx-btn'),
                label: strings.addDiagnosisBtn,
                onTap: () => ClinicianDiagnosisSheet.show(
                  context,
                  patientId: record.patientId,
                  currentRecord: cr,
                ),
              ),
            ],
          ),
          if (cr.diagnoses.isNotEmpty) ...[
            for (final dx in cr.diagnoses)
              MindPressable(
                semanticLabel:
                    '${dx.displayTitle}, ${dx.certainty.localizedLabel(strings)}',
                onPressed: () => ClinicianDiagnosisSheet.show(
                  context,
                  patientId: record.patientId,
                  currentRecord: cr,
                  existing: dx,
                ),
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dx.displayTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.ink,
                                ),
                              ),
                              Text(
                                '${dx.certainty.localizedLabel(strings)} · ${dx.status.localizedLabel(strings)} · ${MindFormatters.shortDate(dx.documentedAt, strings)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: tokens.ink2,
                                ),
                              ),
                              if (dx.clinicalNotes.trim().isNotEmpty)
                                Text(
                                  dx.clinicalNotes.trim(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.ink2,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          CupertinoIcons.pencil,
                          size: 15,
                          color: tokens.ink3,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],

          Divider(height: 8, color: tokens.line),

          // 2. Medications row(s)
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.currentMedicationsTitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink2,
                  ),
                ),
              ),
              actionLink(
                key: const ValueKey<String>('dossier-add-med-btn'),
                label: strings.addMedicationBtn,
                onTap: () => ClinicianMedicationSheet.show(
                  context,
                  patientId: record.patientId,
                  currentRecord: cr,
                ),
              ),
            ],
          ),
          if (cr.medications.isNotEmpty) ...[
            for (final med in cr.medications)
              MindPressable(
                semanticLabel:
                    '${med.name}, ${med.regimenSummary}, ${med.status.localizedLabel(strings)}',
                onPressed: () => ClinicianMedicationSheet.show(
                  context,
                  patientId: record.patientId,
                  currentRecord: cr,
                  existing: med,
                ),
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                med.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.ink,
                                ),
                              ),
                              if (med.regimenSummary.isNotEmpty)
                                Text(
                                  med.regimenSummary,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.ink2,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        MindBadge(label: med.status.localizedLabel(strings)),
                      ],
                    ),
                  ),
                ),
              ),
          ],

          Divider(height: 8, color: tokens.line),

          // 3. Allergies row
          Row(
            children: [
              Expanded(
                child: Text(
                  cr.noKnownAllergies
                      ? '${strings.allergiesTitle} · ${strings.noKnownAllergiesLabel}'
                      : strings.allergiesTitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink2,
                  ),
                ),
              ),
              actionLink(
                key: const ValueKey<String>('dossier-add-allergy-btn'),
                label: strings.addAllergyBtn,
                onTap: () => ClinicianAllergySheet.show(
                  context,
                  patientId: record.patientId,
                  currentRecord: cr,
                ),
              ),
            ],
          ),
          if (cr.allergies.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: cr.allergies.map((a) {
                return MindBadge(
                  icon: CupertinoIcons.exclamationmark_circle,
                  label:
                      '${a.substance}${a.reaction.trim().isNotEmpty ? ' · ${a.reaction.trim()}' : ''} (${a.severity.localizedLabel(strings)})',
                  backgroundColor: tokens.warningSoft,
                  borderColor: tokens.warning,
                  textColor: tokens.warning,
                  onTap: () => ClinicianAllergySheet.show(
                    context,
                    patientId: record.patientId,
                    currentRecord: cr,
                    existing: a,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
          ],

          Divider(height: 8, color: tokens.line),

          // 4. Expandable Clinical History & Demographics
          MindPressable(
            key: const ValueKey<String>('dossier-history-accordion'),
            semanticLabel: strings.clinicalHistoryAndDetailsTitle,
            expanded: _historyExpanded,
            onPressed: () =>
                setState(() => _historyExpanded = !_historyExpanded),
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.clinicalHistoryAndDetailsTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  Icon(
                    _historyExpanded
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    color: tokens.ink2,
                  ),
                ],
              ),
            ),
          ),
          if (_historyExpanded) ...[
            const SizedBox(height: 6),
            if (cr.psychiatricHistory.trim().isNotEmpty)
              _detailRow(
                strings.psychiatricHistoryField,
                cr.psychiatricHistory.trim(),
                tokens,
              ),
            if (cr.medicalHistory.trim().isNotEmpty)
              _detailRow(
                strings.medicalHistoryField,
                cr.medicalHistory.trim(),
                tokens,
              ),
            if (cr.familyHistory.trim().isNotEmpty)
              _detailRow(
                strings.familyHistoryField,
                cr.familyHistory.trim(),
                tokens,
              ),
            if (cr.safetyObservationNote.trim().isNotEmpty)
              _detailRow(
                strings.safetyProtectiveFactorsField,
                cr.safetyObservationNote.trim(),
                tokens,
              ),
            if (cr.emergencyContactName.trim().isNotEmpty ||
                cr.emergencyContactPhone.trim().isNotEmpty)
              _detailRow(
                strings.emergencyContactNameField,
                [
                  if (cr.emergencyContactName.trim().isNotEmpty)
                    cr.emergencyContactName.trim(),
                  if (cr.emergencyContactPhone.trim().isNotEmpty)
                    MindFormatters.ltrIsolate(cr.emergencyContactPhone.trim()),
                ].join(' · '),
                tokens,
              ),
            if (cr.referralSource.trim().isNotEmpty)
              _detailRow(
                strings.referralSourceField,
                cr.referralSource.trim(),
                tokens,
              ),
            const SizedBox(height: 8),
            MindButton(
              key: const ValueKey<String>('dossier-edit-chart-btn'),
              text: strings.editClinicalDetailsBtn,
              variant: MindButtonVariant.soft,
              leadingIcon: CupertinoIcons.pencil,
              isFullWidth: true,
              onPressed: () => ClinicianHistoryDemographicsSheet.show(
                context,
                patientId: record.patientId,
                currentRecord: cr,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDossierDisplayName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return raw;
    return trimmed
        .split(RegExp(r'\s+'))
        .map((part) {
          if (part.isEmpty) return part;
          final code = part.codeUnitAt(0);
          final first = (code >= 0x61 && code <= 0x7A)
              ? String.fromCharCode(code - 32)
              : part[0];
          return '$first${part.substring(1)}';
        })
        .join(' ');
  }

  Widget _detailRow(String label, String value, MindTokens tokens) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.ink2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 13, color: tokens.ink, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFocusPlanCard({
    required ClinicianPatientRecord record,
    required PostVisitFocusPlan plan,
    required MindTokens tokens,
    required AppStrings strings,
  }) {
    final doneCount = plan.focusItems.where((i) => i.isCompleted).length;
    return MindCard(
      key: const ValueKey<String>('dossier-active-focus-plan-card'),
      variant: MindCardVariant.flat,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.flag, size: 17, color: tokens.accentInk),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.activeFocusPlanDoctorTitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ),
              MindBadge(
                label: '$doneCount/${plan.focusItems.length}',
                backgroundColor: tokens.primarySoft,
                textColor: tokens.ink,
              ),
            ],
          ),
          if (plan.followUpDate != null) ...[
            const SizedBox(height: 4),
            Text(
              '${strings.nextAppointmentTitle}: ${MindFormatters.shortDate(plan.followUpDate!, strings)}',
              style: TextStyle(fontSize: 12, color: tokens.ink2),
            ),
          ],
          const SizedBox(height: 8),
          for (final item in plan.focusItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.isCompleted
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle,
                    size: 16,
                    color: item.isCompleted ? tokens.accentInk : tokens.ink3,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.title,
                      style: TextStyle(fontSize: 13, color: tokens.ink),
                    ),
                  ),
                ],
              ),
            ),
          if (plan.observationCue.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              plan.observationCue.trim(),
              style: TextStyle(fontSize: 12.5, color: tokens.ink2, height: 1.35),
            ),
          ],
          const SizedBox(height: 8),
          MindButton(
            text: strings.updateFocusPlanBtn,
            variant: MindButtonVariant.soft,
            leadingIcon: CupertinoIcons.paperplane,
            isFullWidth: true,
            onPressed: () => ComposePostVisitFocusSheet.show(
              context,
              patientDisplayName: record.displayName,
              patientId: record.patientId,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelfReportedProfileAccordion(
    PsychologicalProfileModel profile,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final hasAny = profile.conditions.isNotEmpty ||
        profile.selectedConditionIds.isNotEmpty ||
        profile.currentTreatment.trim().isNotEmpty ||
        profile.personalTriggers.trim().isNotEmpty ||
        profile.personalGoals.trim().isNotEmpty ||
        profile.selectedGoals.isNotEmpty;
    if (!hasAny) return const SizedBox.shrink();

    return MindCard(
      key: const ValueKey<String>('dossier-self-reported-profile-card'),
      variant: MindCardVariant.flat,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MindPressable(
            semanticLabel: strings.patientSelfReportedProfileTitle,
            expanded: _selfProfileExpanded,
            onPressed: () =>
                setState(() => _selfProfileExpanded = !_selfProfileExpanded),
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.patientSelfReportedProfileTitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.patientSelfReportedBadge,
                          style: TextStyle(fontSize: 12, color: tokens.ink2),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _selfProfileExpanded
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    color: tokens.ink2,
                  ),
                ],
              ),
            ),
          ),
          if (_selfProfileExpanded) ...[
            const SizedBox(height: 8),
            if (profile.conditions.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: profile.conditions.map((c) {
                  return MindBadge(
                    label:
                        '${c.condition.displayName} (${c.status.displayName})',
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
            if (profile.currentTreatment.trim().isNotEmpty)
              _detailRow(
                strings.selfReportedTreatmentLabel,
                profile.currentTreatment.trim(),
                tokens,
              ),
            if (profile.personalTriggers.trim().isNotEmpty)
              _detailRow(
                strings.selfReportedTriggersLabel,
                profile.personalTriggers.trim(),
                tokens,
              ),
            if (profile.personalGoals.trim().isNotEmpty ||
                profile.selectedGoals.isNotEmpty)
              _detailRow(
                strings.selfReportedGoalsLabel,
                [
                  ...profile.selectedGoals.map((g) => g.replaceAll('_', ' ')),
                  if (profile.personalGoals.trim().isNotEmpty)
                    profile.personalGoals.trim(),
                ].join(' · '),
                tokens,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildConsentScopeFooter(
    ClinicalConsentScope scope,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final toggles = <(String, bool)>[
      (strings.metricMoodLabel, scope.includeMoodMetrics),
      (strings.metricSleepLabel, scope.includeSleepEnergyAnxiety),
      (strings.personalNotesLabel, scope.includePersonalNotes),
      (strings.dossierTabCases, scope.includeSharedCases),
      (strings.sectionSymptoms, scope.includeSymptomReports),
      (strings.patientSelfReportedProfileTitle, scope.includePsychologicalProfile),
      (strings.preVisitAgendaHeader, scope.includePreVisitAgenda),
    ];

    return MindCard(
      key: const ValueKey<String>('dossier-consent-scope-footer'),
      variant: MindCardVariant.flat,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MindPressable(
            semanticLabel: strings.consentScopeBannerTitle,
            expanded: _consentExpanded,
            onPressed: () =>
                setState(() => _consentExpanded = !_consentExpanded),
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Icon(CupertinoIcons.checkmark_shield, size: 17, color: tokens.ink2),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${strings.consentScopeBannerTitle} · ${strings.daysWindowLabel(scope.windowDays)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink2,
                      ),
                    ),
                  ),
                  Icon(
                    _consentExpanded
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    color: tokens.ink2,
                  ),
                ],
              ),
            ),
          ),
          if (_consentExpanded) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: toggles.map((item) {
                return MindBadge(
                  icon: item.$2
                      ? CupertinoIcons.check_mark_circled
                      : CupertinoIcons.eye_slash,
                  label:
                      '${item.$1}: ${item.$2 ? strings.consentIncludedLabel : strings.consentWithheldLabel}',
                  backgroundColor:
                      item.$2 ? tokens.primarySoft : tokens.surface2,
                  textColor: item.$2 ? tokens.ink : tokens.ink3,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBaselineDeltaTable({
    required MindTokens tokens,
    required AppStrings strings,
    required PersonalBaseline recent,
    required PersonalBaseline baseline,
    required bool includeSomatic,
  }) {
    String fmtBucket(double? v, {bool isEnergy = false}) {
      if (v == null) return '--';
      final rounded = v.round();
      return isEnergy
          ? strings.energyWordForLevel(rounded)
          : strings.strengthWordForIntensity(rounded);
    }

    String deltaBucket(double? r, double? b) {
      if (r == null || b == null) return '--';
      return strings.qualitativeDeltaLabel(r, b);
    }

    String fmtHours(double? v) =>
        v == null ? '--' : MindFormatters.hours(v, strings);

    String deltaHours(double? r, double? b) {
      if (r == null || b == null) return '--';
      if ((r - b).abs() < 0.05) return '=';
      return MindFormatters.signedDelta(r - b, strings, unit: 'h');
    }

    final hasAnyAnxiety =
        recent.averageAnxietyLevel != null ||
        baseline.averageAnxietyLevel != null;
    final hasAnyEnergy =
        recent.averageEnergyLevel != null ||
        baseline.averageEnergyLevel != null;
    final hasAnySleep =
        recent.averageSleepHours != null ||
        baseline.averageSleepHours != null;

    Widget row(
      String label,
      String recent,
      String base,
      String diff, {
      bool isHeader = false,
    }) {
      final style = TextStyle(
        fontSize: isHeader ? 12.0 : 13,
        fontWeight: isHeader ? FontWeight.w700 : FontWeight.w500,
        color: isHeader ? tokens.ink2 : tokens.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(flex: 3, child: Text(label, style: style)),
            Expanded(
              flex: 2,
              child: Text(recent, textAlign: TextAlign.end, style: style),
            ),
            Expanded(
              flex: 2,
              child: Text(base, textAlign: TextAlign.end, style: style),
            ),
            Expanded(
              flex: 2,
              child: Text(diff, textAlign: TextAlign.end, style: style),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        row(
          strings.metricColumnLabel,
          strings.recent7dColumnLabel,
          strings.baselineColumnLabel,
          strings.deltaColumnLabel,
          isHeader: true,
        ),
        Divider(height: 1, color: tokens.line),
        row(
          strings.metricMoodLabel,
          fmtBucket(recent.averageMoodIntensity),
          fmtBucket(baseline.averageMoodIntensity),
          deltaBucket(recent.averageMoodIntensity, baseline.averageMoodIntensity),
        ),
        if (includeSomatic) ...[
          if (hasAnySleep)
            row(
              strings.metricSleepLabel,
              fmtHours(recent.averageSleepHours),
              fmtHours(baseline.averageSleepHours),
              deltaHours(recent.averageSleepHours, baseline.averageSleepHours),
            ),
          if (hasAnyEnergy)
            row(
              strings.metricEnergyLabel,
              fmtBucket(recent.averageEnergyLevel, isEnergy: true),
              fmtBucket(baseline.averageEnergyLevel, isEnergy: true),
              deltaBucket(recent.averageEnergyLevel, baseline.averageEnergyLevel),
            ),
          if (hasAnyAnxiety)
            row(
              strings.metricAnxietyLabel,
              fmtBucket(recent.averageAnxietyLevel),
              fmtBucket(baseline.averageAnxietyLevel),
              deltaBucket(recent.averageAnxietyLevel, baseline.averageAnxietyLevel),
            ),
        ],
      ],
    );
  }

  Widget _buildVisitDiffCard(
    MindTokens tokens,
    AppStrings strings,
    VisitComparisonDiff diff,
    ClinicalConsentScope scope, {
    bool hideFocusFeedback = false,
  }) {
    String signedHours(double v) =>
        MindFormatters.signedDelta(v, strings, unit: 'h');
    String qualDelta(double v) {
      if (v.abs() < 0.5) return '=';
      return v > 0 ? strings.deltaHigherLabel : strings.deltaLowerLabel;
    }

    final chips = <String>[
      if (diff.moodDelta != null && diff.moodDelta!.abs() >= 0.5)
        '${strings.metricMoodLabel}: ${qualDelta(diff.moodDelta!)}',
      if (scope.includeSleepEnergyAnxiety && diff.sleepDelta != null)
        '${strings.metricSleepLabel}: ${signedHours(diff.sleepDelta!)}',
      if (scope.includeSleepEnergyAnxiety &&
          diff.energyDelta != null &&
          diff.energyDelta!.abs() >= 0.5)
        '${strings.metricEnergyLabel}: ${qualDelta(diff.energyDelta!)}',
      if (scope.includeSleepEnergyAnxiety &&
          diff.anxietyDelta != null &&
          diff.anxietyDelta!.abs() >= 0.5)
        '${strings.metricAnxietyLabel}: ${qualDelta(diff.anxietyDelta!)}',
      if (diff.eveningIntensityDelta != null &&
          diff.eveningIntensityDelta!.abs() >= 0.5)
        '${strings.eveningBucketLabel}: ${qualDelta(diff.eveningIntensityDelta!)}',
    ];

    return MindCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.arrow_right_arrow_left,
                size: 16,
                color: tokens.accentInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.sinceLastVisitTitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink2,
                  ),
                ),
              ),
              MindBadge(label: strings.visitIntervalBadge(diff.daysBetween)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${strings.formatHumanDate(diff.previousGeneratedAt)} ${MindFormatters.rangeArrow(strings)} ${strings.formatHumanDate(diff.currentGeneratedAt)}',
            style: TextStyle(
              fontSize: 12.5,
              color: tokens.ink3,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: chips.map((c) => MindBadge(label: c)).toList(),
            ),
          ],
          if (scope.includeSleepEnergyAnxiety &&
              diff.addedContextTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              '${strings.addedContextsLabel}: '
              '${diff.addedContextTags.map((k) => DailyContextTags.localizedLabel(k, strings)).join(', ')}',
              style: TextStyle(
                fontSize: 12,
                color: tokens.ink2,
                height: 1.35,
              ),
            ),
          ],
          if (scope.includeSleepEnergyAnxiety &&
              diff.reducedContextTags.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${strings.reducedContextsLabel}: '
              '${diff.reducedContextTags.map((k) => DailyContextTags.localizedLabel(k, strings)).join(', ')}',
              style: TextStyle(
                fontSize: 12,
                color: tokens.ink2,
                height: 1.35,
              ),
            ),
          ],
          if (!hideFocusFeedback &&
              scope.includePreVisitAgenda &&
              diff.focusPlanFeedback.isNotEmpty) ...[
            const SizedBox(height: 10),
            MindBadge(
              icon: CupertinoIcons.calendar,
              label:
                  '${strings.focusFeedbackClinicianLabel}: ${diff.focusPlanFeedback}',
              backgroundColor: tokens.surface2,
              borderColor: tokens.lineStrong,
              textColor: tokens.ink,
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 1: INTRA-DAY TRACKING TIMELINE
  // ---------------------------------------------------------------------------
  Widget _buildTimelineTab(
    ClinicianPatientRecord record,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final scope = record.latestPacket.consentScope;
    final allTraces = List<MindTraceModel>.from(record.latestPacket.traces)
      ..sort((a, b) => b.effectiveTimestamp.compareTo(a.effectiveTimestamp));

    final anchor = allTraces.isNotEmpty ? allTraces.first.date : DateTime.now();
    final traces = allTraces.where((t) {
      return switch (_timelineWindow) {
        _TimelineWindow.all => true,
        _TimelineWindow.days7 => anchor.difference(t.date).inDays <= 7,
        _TimelineWindow.days30 => anchor.difference(t.date).inDays <= 30,
      };
    }).toList(growable: false);

    return ListView(
      key: PageStorageKey<String>('dossier_timeline_${record.patientId}'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        if (allTraces.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MindPill(
                label: strings.filterAll,
                isSelected: _timelineWindow == _TimelineWindow.all,
                onTap: () =>
                    setState(() => _timelineWindow = _TimelineWindow.all),
              ),
              MindPill(
                label: MindFormatters.daysShort(7, strings),
                isSelected: _timelineWindow == _TimelineWindow.days7,
                onTap: () =>
                    setState(() => _timelineWindow = _TimelineWindow.days7),
              ),
              MindPill(
                label: MindFormatters.daysShort(30, strings),
                isSelected: _timelineWindow == _TimelineWindow.days30,
                onTap: () =>
                    setState(() => _timelineWindow = _TimelineWindow.days30),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (!scope.includePersonalNotes) ...[
          MindCard(
            variant: MindCardVariant.flat,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(CupertinoIcons.eye_slash, size: 16, color: tokens.ink2),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.notesNotSharedNotice,
                    style: TextStyle(fontSize: 12.5, color: tokens.ink2),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (traces.isEmpty)
          MindCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              strings.noCheckInsLoggedYetLabel,
              style: TextStyle(fontSize: 13, color: tokens.ink2),
            ),
          )
        else ...[
          for (final dayGroup in _groupTracesByDay(traces)) ...[
            Builder(
              builder: (context) {
                double? daySleep;
                for (final item in dayGroup) {
                  if (item.sleepHours != null) {
                    daySleep = item.sleepHours;
                    break;
                  }
                }
                final isShortSleep = daySleep != null && daySleep < 6.0;
                return Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(2, 4, 2, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.formatHumanDate(dayGroup.first.date),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink2,
                          ),
                        ),
                      ),
                      if (scope.includeSleepEnergyAnxiety &&
                          daySleep != null) ...[
                        Icon(
                          CupertinoIcons.moon,
                          size: 13,
                          color: isShortSleep ? tokens.safety : tokens.ink2,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          MindFormatters.hours(daySleep, strings),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isShortSleep ? tokens.safety : tokens.ink2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            MindCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < dayGroup.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: tokens.line),
                    _buildTimelineEntryRow(
                      t: dayGroup[i],
                      scope: scope,
                      tokens: tokens,
                      strings: strings,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ],
    );
  }

  List<List<MindTraceModel>> _groupTracesByDay(List<MindTraceModel> traces) {
    final grouped = <String, List<MindTraceModel>>{};
    for (final t in traces) {
      grouped.putIfAbsent(t.dateKey, () => <MindTraceModel>[]).add(t);
    }
    return grouped.values.toList(growable: false);
  }

  Widget _buildTimelineEntryRow({
    required MindTraceModel t,
    required ClinicalConsentScope scope,
    required MindTokens tokens,
    required AppStrings strings,
  }) {
    final moodOpt = trackMoodOptionFor(t.overallMood);
    final nuanced = t.nuancedEmotions
        .take(3)
        .map((k) => AffectTaxonomy.localizedLabel(k, strings))
        .toList(growable: false);
    final sleepWord = strings.metricSleepLabel;
    final somaticParts = <String>[
      if (t.sleepQuality != null) '$sleepWord ${t.sleepQuality}/5',
      if (t.energyLevel != null)
        '${strings.metricEnergyLabel}: ${strings.energyWordForLevel(t.energyLevel!)}',
      if (t.anxietyLevel != null)
        '${strings.metricAnxietyLabel}: ${strings.strengthWordForIntensity(t.anxietyLevel!)}',
      if (t.physicalTension != null)
        '${strings.physicalTensionLabel}: ${strings.strengthWordForIntensity(t.physicalTension!)}',
    ];
    final contextLabels = t.contextTags
        .map((k) => DailyContextTags.localizedLabel(k, strings))
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: moodOpt.color,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text:
                            '${trackMoodLabel(t.overallMood, strings)} · ${strings.strengthWordForIntensity(t.moodIntensity)}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ),
                      if (nuanced.isNotEmpty)
                        TextSpan(
                          text: ' · ${nuanced.join(', ')}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: tokens.ink2,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${t.formattedTime} · ${_dayBucketLabel(t.timeBucket, strings)}',
                style: TextStyle(
                  fontSize: 12.0,
                  color: tokens.ink3,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (scope.includeSleepEnergyAnxiety && somaticParts.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              somaticParts.join(' · '),
              style: TextStyle(
                fontSize: 12.5,
                color: tokens.ink2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          if (scope.includeSleepEnergyAnxiety && contextLabels.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < contextLabels.length; i++) ...[
                  if (i > 0)
                    Text(
                      '·',
                      style: TextStyle(fontSize: 12.0, color: tokens.ink3),
                    ),
                  Text(
                    contextLabels[i],
                    style: TextStyle(fontSize: 12.0, color: tokens.ink3),
                  ),
                ],
              ],
            ),
          ],
          if (scope.includePersonalNotes) ...[
            if (t.situation != null && t.situation!.trim().isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                t.situation!.trim(),
                style: TextStyle(fontSize: 12.5, color: tokens.ink2),
              ),
            ],
            if (t.behavioralResponse != null &&
                t.behavioralResponse!.trim().isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                t.behavioralResponse!.trim(),
                style: TextStyle(fontSize: 12.5, color: tokens.ink2),
              ),
            ],
            if (t.journalText != null && t.journalText!.trim().isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                t.journalText!.trim(),
                style: TextStyle(
                  fontSize: 13,
                  color: tokens.ink,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 2: PATIENT AI REFLECTIONS & SELF-LOGGED SYMPTOMS (NON-CLINICAL)
  // ---------------------------------------------------------------------------
  Widget _buildCasesTab(
    ClinicianPatientRecord record,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final packet = record.latestPacket;
    final scope = packet.consentScope;
    final cases =
        packet.sharedCases.where((c) => !c.isPrivate).toList(growable: false);

    return ListView(
      key: PageStorageKey<String>('dossier_cases_${record.patientId}'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  CupertinoIcons.lock,
                  size: 14,
                  color: tokens.ink3,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${strings.privateCasesNeverSharedNote} · ${strings.aiReflectionNonDiagnosticBadge}',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: tokens.ink2,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Text(
          strings.sharedCasesTitle,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: tokens.ink2,
          ),
        ),
        const SizedBox(height: 8),

        if (!scope.includeSharedCases)
          MindCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              strings.casesNotSharedNotice,
              style: TextStyle(fontSize: 13, color: tokens.ink2),
            ),
          )
        else if (cases.isEmpty)
          MindCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              strings.noSharedReflectionsLabel,
              style: TextStyle(fontSize: 13, color: tokens.ink2),
            ),
          )
        else
          ...cases.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MindCard(
                borderColor: c.isPausedForSafety ? tokens.safety : null,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (c.isPausedForSafety) ...[
                      MindBadge(
                        icon: CupertinoIcons.exclamationmark_triangle,
                        label: strings.safetyPauseAlertBadge,
                        backgroundColor: tokens.safetySoft,
                        borderColor: tokens.safety,
                        textColor: tokens.safety,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      c.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${MindFormatters.shortDate(c.createdAt, strings)} · ${c.caseNumber}',
                      style: TextStyle(fontSize: 12, color: tokens.ink3),
                    ),
                    if (c.chain != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${strings.triggerShortLabel}: ${c.chain!.trigger}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.ink2,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${strings.thoughtShortLabel}: ${c.chain!.thought} (${strings.localizedLabelName(c.chain!.thoughtLabel)})',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.ink2,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (c.findingsSummary != null &&
                        c.findingsSummary!.trim().isNotEmpty &&
                        c.findingsSummary!.trim() !=
                            (c.userConclusion ?? '').trim()) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          10,
                          2,
                          0,
                          2,
                        ),
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            start: BorderSide(
                              color: tokens.lineStrong,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.aiSummaryBoxLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: tokens.ink2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c.findingsSummary!.trim(),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.ink,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (c.userConclusion != null &&
                        c.userConclusion!.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          10,
                          2,
                          0,
                          2,
                        ),
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            start: BorderSide(
                              color: tokens.accentInk,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.patientTakeawayBoxLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: tokens.accentInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              c.userConclusion!.trim(),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.ink,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

        const SizedBox(height: 16),
        Text(
          strings.sharedSymptomsTitle,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: tokens.ink2,
          ),
        ),
        const SizedBox(height: 8),
        if (!scope.includeSymptomReports)
          MindCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              strings.symptomsExcludedByConsentLabel,
              style: TextStyle(fontSize: 13, color: tokens.ink2),
            ),
          )
        else if (packet.symptomReports.isEmpty)
          MindCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              strings.noSymptomLogsRecordedLabel,
              style: TextStyle(fontSize: 13, color: tokens.ink2),
            ),
          )
        else
          ...packet.symptomReports.map((report) {
            final details = <String>[
              if (report.onset != null && report.onset!.trim().isNotEmpty)
                report.onset!.replaceAll('_', ' '),
              if (report.somaticLocation != null &&
                  report.somaticLocation!.trim().isNotEmpty &&
                  report.somaticLocation != 'none')
                report.somaticLocation!.replaceAll('_', ' '),
              if (report.contextTrigger != null &&
                  report.contextTrigger!.trim().isNotEmpty)
                report.contextTrigger!.replaceAll('_', ' '),
            ];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MindCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _formatDate(report.createdAt),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                            ),
                          ),
                        ),
                        MindBadge(
                          label: strings.strengthWordForIntensity(
                            report.intensity,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: report.symptomIds
                          .map(
                            (id) => MindBadge(label: _symptomTitle(id, strings)),
                          )
                          .toList(),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        details.join(' · '),
                        style: TextStyle(fontSize: 12, color: tokens.ink2),
                      ),
                    ],
                    if (report.copingStrategiesTried.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: report.copingStrategiesTried
                            .map((s) => MindBadge(label: s.replaceAll('_', ' ')))
                            .toList(),
                      ),
                    ],
                    if (report.userAdaptiveAnswer != null &&
                        report.userAdaptiveAnswer!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        report.userAdaptiveAnswer!.trim(),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: tokens.ink,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (report.stabilizingStrategy != null &&
                        report.stabilizingStrategy!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        report.stabilizingStrategy!.trim(),
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.accentInk,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // VIEW 3: CONSULTATIONS, SOAP NOTES & CLINIC ACCESS ADMIN
  // ---------------------------------------------------------------------------
  Widget _buildNotesTab(
    BuildContext context,
    ClinicianPatientRecord record,
    ClinicPatientAccount? account,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final cr = record.clinicalRecord;
    return ListView(
      key: PageStorageKey<String>('dossier_notes_${record.patientId}'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: [
        // 1. Primary Action & Clinical SOAP Notes First
        MindButton(
          text: strings.addClinicianNoteBtn,
          variant: MindButtonVariant.soft,
          leadingIcon: CupertinoIcons.doc_append,
          isFullWidth: true,
          onPressed: () => _openNoteSheet(context, record),
        ),

        const SizedBox(height: 12),
        if (record.clinicianNotes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Center(
              child: Text(
                strings.noClinicianNotesYet,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: tokens.ink3),
              ),
            ),
          )
        else
          MindCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < record.clinicianNotes.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: tokens.line),
                  Builder(
                    builder: (context) {
                      final note = record.clinicianNotes[i];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                MindBadge(
                                  label: note.category.localizedLabel(strings),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    strings.formatHumanDate(note.createdAt),
                                    style: TextStyle(
                                      fontSize: 12.0,
                                      color: tokens.ink3,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  key: ValueKey<String>('edit-note-${note.id}'),
                                  tooltip: strings.editNoteTitle,
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.pencil,
                                    size: 18,
                                    color: tokens.ink2,
                                  ),
                                  onPressed: () => _openNoteSheet(
                                    context,
                                    record,
                                    existing: note,
                                  ),
                                ),
                                IconButton(
                                  key: ValueKey<String>('delete-note-${note.id}'),
                                  tooltip: strings.deleteEntryBtn,
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.trash,
                                    size: 18,
                                    color: tokens.ink2,
                                  ),
                                  onPressed: () => _confirmDeleteNote(
                                    context,
                                    record.patientId,
                                    note,
                                    strings,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: Text(
                                note.content,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: tokens.ink,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),

        const SizedBox(height: 12),
        // 2. Next Follow-Up Row
        MindCard(
          key: const ValueKey<String>('dossier-next-appointment-card'),
          variant: MindCardVariant.flat,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(CupertinoIcons.calendar, size: 19, color: tokens.accentInk),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.nextAppointmentTitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cr.nextAppointmentAt != null
                          ? MindFormatters.shortDate(
                              cr.nextAppointmentAt!,
                              strings,
                            )
                          : strings.noAppointmentScheduledLabel,
                      style: TextStyle(fontSize: 12.5, color: tokens.ink2),
                    ),
                  ],
                ),
              ),
              MindBadge(
                key: const ValueKey<String>('dossier-schedule-appt-btn'),
                icon: CupertinoIcons.calendar_badge_plus,
                label: strings.scheduleFollowUpBtn,
                onTap: () => ClinicianHistoryDemographicsSheet.show(
                  context,
                  patientId: record.patientId,
                  currentRecord: cr,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        MindButton(
          text: strings.sharePostVisitFocusBtn,
          variant: MindButtonVariant.soft,
          leadingIcon: CupertinoIcons.paperplane,
          isFullWidth: true,
          onPressed: () => ComposePostVisitFocusSheet.show(
            context,
            patientDisplayName: record.displayName,
            patientId: record.patientId,
          ),
        ),
        const SizedBox(height: 8),
        MindButton(
          text: strings.ehrSummaryFullBtn,
          variant: MindButtonVariant.secondary,
          leadingIcon: CupertinoIcons.doc_on_clipboard,
          isFullWidth: true,
          onPressed: () => _copyEhrSummary(record, strings),
        ),

        if (account != null) ...[
          const SizedBox(height: 14),
          _buildClinicAccessAdminCard(context, account, tokens, strings),
        ],

        // Individual delete for manually imported offline records (never demo/managed)
        if (!record.isDemoCase && account == null) ...[
          const SizedBox(height: 12),
          MindButton(
            key: const ValueKey<String>('dossier-remove-imported-btn'),
            text: strings.removeImportedPatientBtn,
            variant: MindButtonVariant.danger,
            leadingIcon: CupertinoIcons.trash,
            isFullWidth: true,
            onPressed: () =>
                _confirmRemoveImported(context, record.patientId, strings),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmDeleteNote(
    BuildContext context,
    String patientId,
    ClinicianSessionNote note,
    AppStrings strings,
  ) async {
    final confirmed = await showMindConfirmDialog(
      context,
      title: strings.deleteNoteConfirmTitle,
      body: strings.deleteNoteConfirmBody,
      confirmLabel: strings.deleteEntryBtn,
      cancelLabel: strings.cancelBtn,
      destructive: true,
      icon: CupertinoIcons.trash,
    );
    if (!confirmed || !mounted) return;
    await ref.read(clinicianRosterProvider.notifier).deleteNote(
          patientId,
          note.id,
        );
    if (!context.mounted) return;
    showMindToast(context, strings.noteDeletedToast);
  }

  Future<void> _confirmRemoveImported(
    BuildContext context,
    String patientId,
    AppStrings strings,
  ) async {
    final confirmed = await showMindConfirmDialog(
      context,
      title: strings.removeImportedPatientBtn,
      body: strings.removeImportedPatientConfirm,
      confirmLabel: strings.deleteEntryBtn,
      cancelLabel: strings.cancelBtn,
      destructive: true,
      icon: CupertinoIcons.trash,
    );
    if (!confirmed || !mounted) return;
    await ref
        .read(clinicianRosterProvider.notifier)
        .removeImportedPatient(patientId);
    if (!context.mounted) return;
    if (!widget.embedded) {
      final nav = Navigator.of(context);
      if (nav.canPop()) {
        nav.pop();
      } else {
        GoRouter.maybeOf(context)?.go(AppRouter.clinician);
      }
    }
  }

  Future<void> _openNoteSheet(
    BuildContext context,
    ClinicianPatientRecord record, {
    ClinicianSessionNote? existing,
  }) {
    final strings = ref.read(appStringsProvider);
    return showMindSheet<void>(
      context: context,
      title: existing != null
          ? strings.editNoteTitle
          : strings.addClinicianNoteBtn,
      showCloseButton: true,
      builder: (_) => _AddClinicianNoteSheet(
        patientId: record.patientId,
        existingNote: existing,
      ),
    );
  }

  Widget _buildClinicAccessAdminCard(
    BuildContext context,
    ClinicPatientAccount account,
    MindTokens tokens,
    AppStrings strings,
  ) {
    final isPaused = account.status == ClinicAccountStatus.paused;
    final expanded =
        _manageAccessExpanded ??
        (account.status != ClinicAccountStatus.active);
    final badge = _accountStatusBadgeData(account.status, tokens, strings);
    final langLabel = strings.localizedLanguageName(account.preferredLanguage);

    Widget adminRow({
      required Key key,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      Color? tintColor,
    }) {
      return MindPressable(
        key: key,
        semanticLabel: label,
        onPressed: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 17, color: tintColor ?? tokens.ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: tintColor ?? tokens.ink,
                    ),
                  ),
                ),
                Icon(CupertinoIcons.forward, size: 14, color: tokens.ink3),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: MindCard(
        key: const ValueKey<String>('dossier-clinic-access-card'),
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MindPressable(
              key: const ValueKey<String>('dossier-manage-access-toggle'),
              onPressed: () =>
                  setState(() => _manageAccessExpanded = !expanded),
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.managePatientAccessTitle,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                      MindBadge(
                        label: badge.label,
                        backgroundColor: badge.bg,
                        textColor: badge.fg,
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        expanded
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        size: 15,
                        color: tokens.ink3,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (expanded) ...[
              Divider(height: 1, color: tokens.line),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${MindFormatters.ltrIsolate(account.loginIdentifier)} · '
                      '${strings.localizedAgeRange(account.ageRange)} · $langLabel · '
                      '${account.assignedCareTier.localizedLabel(strings)}',
                      style: TextStyle(fontSize: 12.5, color: tokens.ink2),
                    ),
                    if (account.trackMedicationCheck ||
                        account.simpleModeEnabled) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (account.trackMedicationCheck)
                            MindBadge(
                              label: strings.dailyMedicationCheckLabel,
                              backgroundColor: tokens.surface2,
                              textColor: tokens.ink2,
                            ),
                          if (account.simpleModeEnabled)
                            MindBadge(
                              label: strings.simpleModeForPatientLabel,
                              backgroundColor: tokens.surface2,
                              textColor: tokens.ink2,
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Divider(height: 1, color: tokens.line),
                    adminRow(
                      key: const ValueKey<String>('dossier-reset-pin-qr-btn'),
                      icon: CupertinoIcons.qrcode,
                      label: strings.resetPinAndQrBtn,
                      onTap: () =>
                          _resetPatientPinAndQr(context, account, strings),
                    ),
                    Divider(height: 1, color: tokens.line),
                    adminRow(
                      key: const ValueKey<String>('dossier-pause-resume-btn'),
                      icon: isPaused
                          ? CupertinoIcons.play_circle
                          : CupertinoIcons.pause_circle,
                      label: isPaused
                          ? strings.resumePatientAccessBtn
                          : strings.pausePatientAccessBtn,
                      tintColor: isPaused ? tokens.accentInk : null,
                      onTap: () => _togglePauseResume(account, strings),
                    ),
                    Divider(height: 1, color: tokens.line),
                    adminRow(
                      key: const ValueKey<String>('dossier-edit-tracks-btn'),
                      icon: CupertinoIcons.slider_horizontal_3,
                      label: strings.editCareTracksBtn,
                      onTap: () =>
                          _editAssignedTracks(context, account, tokens, strings),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _resetPatientPinAndQr(
    BuildContext context,
    ClinicPatientAccount account,
    AppStrings strings,
  ) async {
    final confirmed = await showMindConfirmDialog(
      context,
      title: strings.resetPinConfirmTitle,
      body: strings.resetPinConfirmBody,
      confirmLabel: strings.resetPinAndQrBtn,
      cancelLabel: strings.cancelBtn,
      icon: CupertinoIcons.qrcode,
    );
    if (!confirmed || !mounted) return;
    final res = await ref.read(clinicAuthRepositoryProvider).resetPatientAccess(
          doctorId: account.doctorId,
          patientId: account.patientId,
        );
    ref.invalidate(_dossierClinicAccountProvider(account.patientId));
    ref.invalidate(clinicDoctorAccountsProvider);
    ref.invalidate(clinicAuditLogProvider);
    if (context.mounted) {
      await CreatePatientAccountSheet.showAccessHandover(context, result: res);
    }
  }

  Future<void> _togglePauseResume(
    ClinicPatientAccount account,
    AppStrings strings,
  ) async {
    _manageAccessExpanded = true;
    final nextStatus = account.status == ClinicAccountStatus.paused
        ? ClinicAccountStatus.active
        : ClinicAccountStatus.paused;
    await ref.read(clinicAuthRepositoryProvider).setAccountStatus(
          doctorId: account.doctorId,
          patientId: account.patientId,
          status: nextStatus,
        );
    ref.invalidate(_dossierClinicAccountProvider(account.patientId));
    ref.invalidate(clinicDoctorAccountsProvider);
    ref.invalidate(clinicAuditLogProvider);
    ref.invalidate(clinicianRosterProvider);
    if (mounted) {
      showMindToast(
        context,
        nextStatus == ClinicAccountStatus.paused
            ? strings.accountPausedToast
            : strings.accountResumedToast,
      );
    }
  }

  Future<void> _editAssignedTracks(
    BuildContext context,
    ClinicPatientAccount account,
    MindTokens tokens,
    AppStrings strings,
  ) async {
    final selected = Set<String>.from(account.assignedTrackIds);
    var selectedTier = account.assignedCareTier;
    var trackMeds = account.trackMedicationCheck;
    var simpleMode = account.simpleModeEnabled;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => MindDialog(
          title: strings.editCarePlanDialogTitle,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                strings.careLevelLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink2,
                ),
              ),
              const SizedBox(height: 8),
              MindSegmented(
                key: const ValueKey('dossier-edit-care-tier-segmented'),
                index: selectedTier.index,
                labels: [
                  strings.careTierSteadyLabel,
                  strings.careTierWatchfulLabel,
                  strings.careTierCloserCareLabel,
                ],
                onChanged: (idx) => setDialogState(
                  () => selectedTier = CareIntensityTier.values[idx],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                selectedTier.localizedSubtitle(strings),
                style: TextStyle(fontSize: 12.5, color: tokens.ink2),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: tokens.surface2,
                  borderRadius: BorderRadius.circular(tokens.buttonRadius),
                  border: Border.all(
                    color: tokens.line,
                    width: MindTokens.hairline,
                  ),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.dailyMedicationCheckLabel,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          MindSwitch(
                            key: const ValueKey('dossier-edit-med-check-switch'),
                            value: trackMeds,
                            semanticLabel: strings.dailyMedicationCheckLabel,
                            onChanged: (v) =>
                                setDialogState(() => trackMeds = v),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: tokens.line),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.simpleModeForPatientLabel,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          MindSwitch(
                            key: const ValueKey(
                              'dossier-edit-simple-mode-switch',
                            ),
                            value: simpleMode,
                            semanticLabel: strings.simpleModeForPatientLabel,
                            onChanged: (v) =>
                                setDialogState(() => simpleMode = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ClinicalTrack.values.map((track) {
                  final isSelected = selected.contains(track.id);
                  return MindPressable(
                    semanticLabel: track.localizedTitle(strings),
                    selected: isSelected,
                    onPressed: () => setDialogState(() {
                      if (isSelected) {
                        selected.remove(track.id);
                      } else {
                        selected.add(track.id);
                      }
                    }),
                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? tokens.cardTint : tokens.surface2,
                        borderRadius: BorderRadius.circular(tokens.chipRadius),
                        border: Border.all(
                          color: isSelected ? tokens.primary : tokens.line,
                          width: isSelected ? 1.5 : MindTokens.hairline,
                        ),
                      ),
                      child: Text(
                        track.localizedTitle(strings),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: tokens.ink,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          cancelLabel: strings.cancelBtn,
          confirmLabel: strings.saveChangesBtn,
          onCancel: () => Navigator.of(dialogCtx).pop(false),
          onConfirm: () => Navigator.of(dialogCtx).pop(true),
        ),
      ),
    );
    if (saved != true || !mounted) return;
    await ref.read(clinicAuthRepositoryProvider).updateCareSettings(
          doctorId: account.doctorId,
          patientId: account.patientId,
          trackIds: selected.toList(growable: false),
          careTier: selectedTier,
          trackMedicationCheck: trackMeds,
          simpleModeEnabled: simpleMode,
        );
    ref.invalidate(_dossierClinicAccountProvider(account.patientId));
    ref.invalidate(clinicDoctorAccountsProvider);
    ref.invalidate(clinicAuditLogProvider);
    ref.invalidate(clinicianRosterProvider);
    if (context.mounted) {
      showMindToast(
        context,
        strings.saveChangesBtn,
        variant: MindToastVariant.success,
      );
    }
  }
}

class _AddClinicianNoteSheet extends ConsumerStatefulWidget {
  const _AddClinicianNoteSheet({
    required this.patientId,
    this.existingNote,
  });

  final String patientId;
  final ClinicianSessionNote? existingNote;

  @override
  ConsumerState<_AddClinicianNoteSheet> createState() =>
      _AddClinicianNoteSheetState();
}

class _AddClinicianNoteSheetState
    extends ConsumerState<_AddClinicianNoteSheet> {
  late ClinicianNoteCategory _selectedCategory;
  late final TextEditingController _bodyCtrl;
  bool _isSaving = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selectedCategory =
        widget.existingNote?.category ?? ClinicianNoteCategory.assessment;
    _bodyCtrl = TextEditingController(text: widget.existingNote?.content ?? '');
  }

  @override
  void dispose() {
    _bodyCtrl.dispose();
    super.dispose();
  }

  /// Appends a SOAP template cleanly so existing typed notes are never erased.
  void _insertTemplate(String templateBody) {
    final current = _bodyCtrl.text.trim();
    final nextText =
        current.isEmpty ? templateBody : '$current\n\n$templateBody';
    setState(() {
      _validationError = null;
      _bodyCtrl.text = nextText;
      _bodyCtrl.selection = TextSelection.collapsed(offset: nextText.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final isEdit = widget.existingNote != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.clinicianNoteTagLabel,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: tokens.ink2,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ClinicianNoteCategory.values.map((cat) {
            return MindPill(
              label: cat.localizedLabel(strings),
              isSelected: _selectedCategory == cat,
              onTap: () => setState(() => _selectedCategory = cat),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text(
          strings.soapTemplateLabel,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: tokens.ink2,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MindPill(
              key: const ValueKey('soap-template-checkin'),
              label: strings.soapCheckInBtn,
              isSelected: false,
              onTap: () => _insertTemplate(strings.soapTemplateBody('soap')),
            ),
            MindPill(
              key: const ValueKey('soap-template-sleep'),
              label: strings.soapSleepBtn,
              isSelected: false,
              onTap: () => _insertTemplate(strings.soapTemplateBody('sleep')),
            ),
            MindPill(
              key: const ValueKey('soap-template-followup'),
              label: strings.soapFollowUpBtn,
              isSelected: false,
              onTap: () =>
                  _insertTemplate(strings.soapTemplateBody('followup')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _bodyCtrl,
          maxLines: 5,
          onChanged: (_) {
            if (_validationError != null) {
              setState(() => _validationError = null);
            }
          },
          style: TextStyle(fontSize: 13.5, color: tokens.ink),
          decoration: InputDecoration(
            hintText: strings.clinicianNoteBodyHint,
            hintStyle: TextStyle(color: tokens.ink3, fontSize: 13),
            errorText: _validationError,
            filled: true,
            fillColor: tokens.surface2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              borderSide: BorderSide(color: tokens.line),
            ),
          ),
        ),
        const SizedBox(height: 14),
        MindButton(
          text: isEdit ? strings.saveChangesBtn : strings.saveNoteBtn,
          isFullWidth: true,
          isLoading: _isSaving,
          onPressed: () async {
            final text = _bodyCtrl.text.trim();
            if (text.isEmpty) {
              setState(() => _validationError = strings.clinicianNoteBodyHint);
              return;
            }
            setState(() => _isSaving = true);
            final navigator = Navigator.of(context);
            final now = DateTime.now();
            try {
              if (isEdit) {
                await ref
                    .read(clinicianRosterProvider.notifier)
                    .updateNote(
                      widget.patientId,
                      widget.existingNote!.copyWith(
                        category: _selectedCategory,
                        content: text,
                        updatedAt: now,
                      ),
                    );
              } else {
                await ref
                    .read(clinicianRosterProvider.notifier)
                    .addNote(
                      widget.patientId,
                      ClinicianSessionNote(
                        id: 'cn_${now.millisecondsSinceEpoch}',
                        createdAt: now,
                        updatedAt: now,
                        category: _selectedCategory,
                        content: text,
                      ),
                    );
              }
              if (mounted) navigator.pop();
            } finally {
              if (mounted) setState(() => _isSaving = false);
            }
          },
        ),
      ],
    );
  }
}
