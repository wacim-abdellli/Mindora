import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/lab_theme.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/widgets/mind_badge.dart';
import '../../../core/widgets/mind_card.dart';
import '../../../core/widgets/mind_empty_state.dart';
import '../../../core/widgets/mind_page_container.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mind_spinner.dart';
import '../../../core/widgets/mind_switch.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/domain/auth_user.dart';
import '../../clinician/controllers/clinician_providers.dart';
import '../../clinician/domain/post_visit_focus_model.dart';
import '../controllers/profile_controller.dart';
import '../domain/clinical_condition_catalog.dart';
import '../domain/communication_preferences_catalog.dart';
import '../domain/diagnostic_status.dart';
import '../domain/psychological_profile_model.dart';
import 'widgets/edit_about_me_sheet.dart';
import 'widgets/edit_communication_sheet.dart';
import 'widgets/edit_experiences_sheet.dart';
import 'widgets/edit_goals_sheet.dart';
import 'widgets/edit_personal_context_sheet.dart';
import 'widgets/edit_symptoms_sheet.dart';
import 'widgets/privacy_management_sheet.dart';

/// The interactive Psychological Profile Screen.
///
/// Fully satisfies Build Session 03:
/// - 7 Core Sections:
///   1. About Me (Preferred name, age range, language, bio)
///   2. Psychological Experiences (7 categorized clusters + diagnostic status)
///   3. Symptoms & Difficulties (Emotional, thought, behavioral, other + free text)
///   4. Personal Goals (13+ goals + custom goal)
///   5. Personal Context (Unjudged history & what you want companion to understand)
///   6. Communication Preferences (Tone, length, distress preference, disliked approaches)
///   7. Privacy & AI Personalization (Granular consent, local vault isolation, clear/delete)
/// - Vercel Luxury Dark & Master Burgundy aesthetic
/// - Zero emojis
/// - Progressive disclosure with section editors
class PsychologicalProfileView extends ConsumerWidget {
  const PsychologicalProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileControllerProvider);
    final authUser = ref.watch(authControllerProvider).user;
    final activeFocusPlan = ref.watch(postVisitFocusControllerProvider).value;
    final isClinicAccount = authUser?.isClinicAccount == true;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    final surfaceColor = tokens.surface;
    final borderColor = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return profileAsync.when(
      loading: () => const Center(child: MindSpinner(radius: 12)),
      error: (err, _) => MindErrorState(
        title: strings.myPsychologicalProfileTitle,
        message: '$err',
        onRetry: () => ref.invalidate(profileControllerProvider),
        retryLabel: strings.tryAgainBtn,
      ),
      data: (profile) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: MindPageContainer(
            maxWidth: 680,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Minimal Privacy Header Row (Zero Giant Intro Box)
              _buildIntroHeader(
                context,
                tokens,
                strings,
                isClinicAccount: isClinicAccount,
              ),

              if (isClinicAccount && authUser != null) ...[
                const SizedBox(height: 14),
                _buildCareFromMyDoctorCard(
                  context: context,
                  tokens: tokens,
                  strings: strings,
                  authUser: authUser,
                  profile: profile,
                  focusPlan: activeFocusPlan,
                ),
              ],

              const SizedBox(height: 14),

              // Unified Hairline-Divided Story & Preferences Group
              MindCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildProfileRow(
                      context: context,
                      tokens: tokens,
                      strings: strings,
                      title: strings.sectionAboutMe,
                      icon: CupertinoIcons.person,
                      onTap: () => EditAboutMeSheet.show(context, profile),
                      summary: _buildAboutMeSummary(
                        context,
                        profile,
                        isDark,
                        textPrimary,
                        textSecondary,
                        strings,
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: MindTokens.hairline,
                      indent: 62,
                      color: tokens.line,
                    ),
                    _buildProfileRow(
                      context: context,
                      tokens: tokens,
                      strings: strings,
                      title: strings.conditionsSectionTitle,
                      icon: CupertinoIcons.lightbulb,
                      onTap: () => EditExperiencesSheet.show(context, profile),
                      summary: _buildExperiencesSummary(
                        context,
                        profile,
                        isDark,
                        borderColor,
                        textPrimary,
                        textSecondary,
                        strings,
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: MindTokens.hairline,
                      indent: 62,
                      color: tokens.line,
                    ),
                    _buildProfileRow(
                      context: context,
                      tokens: tokens,
                      strings: strings,
                      title: strings.sectionSymptoms,
                      icon: CupertinoIcons.square_grid_2x2,
                      onTap: () => EditSymptomsSheet.show(context, profile),
                      summary: _buildSymptomsSummary(
                        context,
                        profile,
                        isDark,
                        borderColor,
                        textPrimary,
                        textSecondary,
                        strings,
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: MindTokens.hairline,
                      indent: 62,
                      color: tokens.line,
                    ),
                    _buildProfileRow(
                      context: context,
                      tokens: tokens,
                      strings: strings,
                      title: strings.sectionGoals,
                      icon: CupertinoIcons.compass,
                      onTap: () => EditGoalsSheet.show(context, profile),
                      summary: _buildGoalsSummary(
                        context,
                        profile,
                        isDark,
                        borderColor,
                        textPrimary,
                        textSecondary,
                        strings,
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: MindTokens.hairline,
                      indent: 62,
                      color: tokens.line,
                    ),
                    _buildProfileRow(
                      context: context,
                      tokens: tokens,
                      strings: strings,
                      title: strings.optionalDetailsTitle,
                      icon: CupertinoIcons.doc_text,
                      onTap: () =>
                          EditPersonalContextSheet.show(context, profile),
                      summary: _buildContextSummary(
                        profile,
                        isDark,
                        textPrimary,
                        textSecondary,
                        strings,
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: MindTokens.hairline,
                      indent: 62,
                      color: tokens.line,
                    ),
                    _buildProfileRow(
                      context: context,
                      tokens: tokens,
                      strings: strings,
                      title: strings.sectionCommunication,
                      icon: CupertinoIcons.slider_horizontal_3,
                      onTap: () =>
                          EditCommunicationSheet.show(context, profile),
                      summary: _buildCommunicationSummary(
                        context,
                        profile,
                        strings,
                        isDark,
                        borderColor,
                        textPrimary,
                        textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Section 7: Privacy and AI Personalization
              _buildPrivacyCard(
                context,
                ref,
                profile,
                isDark,
                strings,
                surfaceColor,
                borderColor,
                textPrimary,
                textSecondary,
              ),

              const SizedBox(height: 28),
            ],
          ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // READ-ONLY CLINIC CONNECTION CARD ("CARE FROM MY DOCTOR")
  // ===========================================================================
  Widget _buildCareFromMyDoctorCard({
    required BuildContext context,
    required MindTokens tokens,
    required AppStrings strings,
    required AuthUser authUser,
    required PsychologicalProfileModel profile,
    required PostVisitFocusPlan? focusPlan,
  }) {
    final activeTracks = ClinicalConditionCatalog.resolveTracks(profile)
        .where((t) => t != ClinicalTrack.generalWellness)
        .toList();
    final hasActivePlan = focusPlan != null && !focusPlan.isDismissed;

    return Container(
      key: const ValueKey('profile-clinic-connection-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardTint,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    CupertinoIcons.heart_circle,
                    size: 16,
                    color: tokens.ink,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    strings.careFromMyDoctorTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(tokens.chipRadius),
                  border: Border.all(color: tokens.line),
                ),
                child: Text(
                  strings.managedByDoctorBadge,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if ((authUser.doctorName ?? '').trim().isNotEmpty)
            Text(
              authUser.doctorName!.trim(),
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: tokens.ink,
              ),
            ),
          if ((authUser.clinicName ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              authUser.clinicName!.trim(),
              style: TextStyle(fontSize: 12.5, color: tokens.ink2),
            ),
          ],
          if (activeTracks.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final track in activeTracks)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.line),
                    ),
                    child: Text(
                      track.localizedTitle(strings),
                      style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (hasActivePlan && focusPlan.observationCue.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              focusPlan.observationCue.trim(),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: tokens.ink2,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ===========================================================================
  // MINIMAL PRIVACY HEADER
  // ===========================================================================
  Widget _buildIntroHeader(
    BuildContext context,
    MindTokens tokens,
    AppStrings strings, {
    bool isClinicAccount = false,
  }) {
    return Row(
      children: [
        Icon(CupertinoIcons.lock_shield, size: 15, color: tokens.ink2),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            strings.onboardingPrivacyPromise,
            style: LabTheme.textStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: tokens.ink2,
              isArabic: strings.isArabic,
            ),
          ),
        ),
        const SizedBox(width: 8),
        MindBadge(
          label: isClinicAccount
              ? strings.connectedToClinicBadge
              : strings.privacyBadgeTitle,
          backgroundColor: tokens.cardTint,
          borderColor: tokens.line,
          textColor: tokens.ink,
        ),
      ],
    );
  }

  // ===========================================================================
  // HAIRLINE SECTION ROW
  // ===========================================================================
  Widget _buildProfileRow({
    required BuildContext context,
    required MindTokens tokens,
    required AppStrings strings,
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    required Widget summary,
  }) {
    return MindPressable(
      onPressed: onTap,
      semanticLabel: title,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tokens.surface2,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: tokens.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: LabTheme.textStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                        isArabic: strings.isArabic,
                      ),
                    ),
                    const SizedBox(height: 3),
                    summary,
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                CupertinoIcons.forward,
                size: 15,
                color: tokens.ink3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // SECTION 1 SUMMARY: ABOUT ME
  // ===========================================================================
  Widget _buildAboutMeSummary(
    BuildContext context,
    PsychologicalProfileModel profile,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    AppStrings strings,
  ) {
    if (!profile.hasAboutMe) {
      return Text(
        strings.isArabic
            ? 'ما زلت ما زدتش اسمك أو نبذة قصيرة.'
            : (strings.isFrench
                  ? 'Pas encore rempli · touchez pour ajouter.'
                  : 'Not set yet · tap to add.'),
        style: TextStyle(fontSize: 12.5, color: textSecondary),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (profile.preferredName.isNotEmpty) ...[
              Text(
                profile.preferredName,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (profile.ageRange.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: context.tokens.surface2,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  strings.ageRangeDisplayName(profile.ageRange),
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              ),
          ],
        ),
        if (profile.personalIntroduction.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '“${profile.personalIntroduction}”',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LabTheme.textStyle(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              color: textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // SECTION 2 SUMMARY: EXPERIENCES (CONDITIONS & EXPERIENCES)
  // ===========================================================================
  Widget _buildExperiencesSummary(
    BuildContext context,
    PsychologicalProfileModel profile,
    bool isDark,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    AppStrings strings,
  ) {
    if (!profile.hasExperiences) {
      return Text(
        strings.isArabic
            ? 'لا توجد اختيارات حالياً · انقر لاختيار المجالات التي تهمّك.'
            : (strings.isFrench
                  ? 'Aucune sélection pour l’instant · touchez pour choisir.'
                  : 'None selected yet · tap to choose focus areas.'),
        style: TextStyle(fontSize: 12.5, color: textSecondary),
      );
    }

    final chips = <Widget>[];
    final seenLabels = <String>{};

    for (final entry in profile.conditions) {
      final label = strings.conditionName(entry.condition);
      seenLabels.add(label.toLowerCase());
      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: context.tokens.surface2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.tokens.line),
          ),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.tokens.ink,
                  ),
                ),
                if (entry.status != DiagnosticStatus.preferNotToSay) ...[
                  TextSpan(
                    text: ' • ${strings.statusName(entry.status)}',
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                      color: context.tokens.ink2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    for (final condId in profile.selectedConditionIds) {
      final item = ClinicalConditionCatalog.byId(condId);
      final label = item != null
          ? item.localized(strings)
          : condId.replaceAll('_', ' ').trim();
      if (label.isEmpty || !seenLabels.add(label.toLowerCase())) continue;
      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: context.tokens.surface2,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.tokens.line),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: context.tokens.ink,
            ),
          ),
        ),
      );
    }

    for (final trackId in profile.selectedTrackIds) {
      final track = ClinicalTrack.tryParse(trackId);
      if (track == null || track == ClinicalTrack.generalWellness) continue;
      final label = track.localizedTitle(strings);
      if (!seenLabels.add(label.toLowerCase())) continue;
      chips.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: context.tokens.cardTint,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.tokens.line),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: context.tokens.ink,
            ),
          ),
        ),
      );
    }

    if (chips.isEmpty) {
      return Text(
        strings.isArabic
            ? 'لا توجد اختيارات حالياً · انقر لاختيار المجالات التي تهمّك.'
            : (strings.isFrench
                  ? 'Aucune sélection pour l’instant · touchez pour choisir.'
                  : 'None selected yet · tap to choose focus areas.'),
        style: TextStyle(fontSize: 12.5, color: textSecondary),
      );
    }

    return Wrap(spacing: 6, runSpacing: 6, children: chips);
  }

  // ===========================================================================
  // SECTION 3 SUMMARY: SYMPTOMS & DIFFICULTIES
  // ===========================================================================
  Widget _buildSymptomsSummary(
    BuildContext context,
    PsychologicalProfileModel profile,
    bool isDark,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    AppStrings strings,
  ) {
    if (!profile.hasSymptoms) {
      return Text(
        strings.isArabic
            ? 'لا توجد اختيارات حالياً · انقر للإضافة.'
            : (strings.isFrench
                  ? 'Pas encore rempli · touchez pour ajouter.'
                  : 'Not set yet · tap to add.'),
        style: TextStyle(fontSize: 12.5, color: textSecondary),
      );
    }

    final symptomsList = profile.selectedSymptoms.isNotEmpty
        ? profile.selectedSymptoms
        : (profile.symptomsAndExperiences.isNotEmpty
              ? profile.symptomsAndExperiences.split(', ')
              : <String>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (symptomsList.isNotEmpty)
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: symptomsList.take(6).map((sym) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.tokens.surface2,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  sym,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              );
            }).toList(),
          ),
        if (profile.symptomNotes.isNotEmpty ||
            profile.currentDifficulties.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            '“${profile.symptomNotes.isNotEmpty ? profile.symptomNotes : profile.currentDifficulties}”',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LabTheme.textStyle(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
              color: textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // SECTION 4 SUMMARY: GOALS
  // ===========================================================================
  Widget _buildGoalsSummary(
    BuildContext context,
    PsychologicalProfileModel profile,
    bool isDark,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
    AppStrings strings,
  ) {
    if (!profile.hasGoals) {
      return Text(
        strings.isArabic
            ? 'ما زلت ما خترتش أهداف · انقر للإضافة.'
            : (strings.isFrench
                  ? 'Pas encore rempli · touchez pour ajouter.'
                  : 'Not set yet · tap to add.'),
        style: TextStyle(fontSize: 12.5, color: textSecondary),
      );
    }

    final goalsList = profile.selectedGoals.isNotEmpty
        ? profile.selectedGoals
        : (profile.personalGoals.isNotEmpty
              ? profile.personalGoals.split(', ')
              : <String>[]);

    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: goalsList.take(5).map((goal) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: context.tokens.surface2,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            strings.localizedOnboardingGoal(goal),
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
        );
      }).toList(),
    );
  }

  // ===========================================================================
  // SECTION 5 SUMMARY: PERSONAL CONTEXT
  // ===========================================================================
  Widget _buildContextSummary(
    PsychologicalProfileModel profile,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    AppStrings strings,
  ) {
    final contextText = profile.personalContext.isNotEmpty
        ? profile.personalContext
        : profile.notesForAiCompanion;

    if (contextText.isEmpty) {
      return Text(
        strings.isArabic
            ? 'لا توجد ملاحظات بعد · انقر إذا كنت تودّ إضافة ملاحظة.'
            : (strings.isFrench
                  ? 'Rien d’ajouté pour l’instant · touchez pour écrire.'
                  : 'Not set yet · tap to share if helpful.'),
        style: TextStyle(fontSize: 12.5, color: textSecondary),
      );
    }

    return Text(
      '“$contextText”',
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: LabTheme.textStyle(
        fontSize: 12.5,
        fontStyle: FontStyle.italic,
        height: 1.35,
        color: textPrimary,
      ),
    );
  }

  // ===========================================================================
  // SECTION 6 SUMMARY: COMMUNICATION PREFERENCES
  // ===========================================================================
  Widget _buildCommunicationSummary(
    BuildContext context,
    PsychologicalProfileModel profile,
    AppStrings strings,
    bool isDark,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    final toneLabel = _resolvePrefLabel(
      profile.communicationTone,
      CommunicationPreferencesCatalog.tones,
      strings,
    );
    final lengthLabel = _resolvePrefLabel(
      profile.responseLength,
      CommunicationPreferencesCatalog.responseLengths,
      strings,
    );

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: context.tokens.surface2,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            toneLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: context.tokens.surface2,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Text(
            lengthLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  String _resolvePrefLabel(
    String rawKey,
    List<PrefChoiceItem> catalog,
    AppStrings strings,
  ) {
    for (final item in catalog) {
      if (item.key == rawKey) return item.localized(strings);
    }
    return rawKey.replaceAll('_', ' ');
  }

  // ===========================================================================
  // SECTION 7: PRIVACY & AI PERSONALIZATION
  // ===========================================================================
  Widget _buildPrivacyCard(
    BuildContext context,
    WidgetRef ref,
    PsychologicalProfileModel profile,
    bool isDark,
    AppStrings strings,
    Color surfaceColor,
    Color borderColor,
    Color textPrimary,
    Color textSecondary,
  ) {
    final tokens = context.tokens;
    return MindCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: tokens.surface2,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    CupertinoIcons.sparkles,
                    size: 18,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    strings.shareWithAiToggle,
                    style: LabTheme.textStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                      isArabic: strings.isArabic,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                MindSwitch(
                  value: profile.shareWithAiCompanion,
                  semanticLabel: strings.shareWithAiToggle,
                  onChanged: (val) {
                    HapticFeedback.lightImpact();
                    ref
                        .read(profileControllerProvider.notifier)
                        .setAiPersonalization(val);
                  },
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            thickness: MindTokens.hairline,
            indent: 62,
            color: tokens.line,
          ),
          MindPressable(
            onPressed: () => PrivacyManagementSheet.show(context, profile),
            semanticLabel: strings.sectionPrivacy,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: tokens.surface2,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        CupertinoIcons.shield,
                        size: 18,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        strings.sectionPrivacy,
                        style: LabTheme.textStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                          isArabic: strings.isArabic,
                        ),
                      ),
                    ),
                    Icon(
                      CupertinoIcons.forward,
                      size: 15,
                      color: tokens.ink3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
