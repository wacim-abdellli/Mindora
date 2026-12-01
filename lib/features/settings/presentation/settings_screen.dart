import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/config/app_edition.dart';
import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_controller.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/display_comfort_controller.dart';
import '../../../app/theme/lab_theme.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../core/notifications/gentle_reminder_service.dart';
import '../../../core/safety/support_button.dart';
import '../../../core/security/app_lock_provider.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/security/secure_key_manager.dart';
import '../../../core/widgets/botanical_emblem.dart';
import '../../../core/widgets/mind_badge.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_card.dart';
import '../../../core/widgets/mind_dialog.dart';
import '../../../core/widgets/mind_inset_group.dart';
import '../../../core/widgets/mind_nav_bar.dart';
import '../../../core/widgets/mind_page_container.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mind_segmented.dart';
import '../../../core/widgets/mind_switch.dart';
import '../../../core/widgets/mind_toast.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../backup/data/unified_backup_service.dart';
import '../../clinic_sync/controllers/clinic_sync_providers.dart';
import '../../clinic_sync/domain/clinic_account_models.dart';
import '../../clinician/presentation/clinician_shell_screen.dart';
import '../../investigation/controllers/investigation_providers.dart';
import '../../journal/controllers/journal_memory_controller.dart';
import '../../journey/controllers/journey_controller.dart';
import '../../mind_trace/controllers/mind_trace_controller.dart';
import '../../observatory/controllers/observatory_controllers.dart';
import '../../observatory/data/local_symptom_repository.dart';
import '../../observatory/presentation/inner_observatory_screen.dart';
import '../../onboarding/domain/app_personalization_engine.dart';
import '../../profile/controllers/profile_controller.dart';
import '../../profile/presentation/psychological_profile_screen.dart';

/// Me & Preferences Screen.
///
/// Minimalist, age-inclusive 3-card settings layout:
/// 1. Look & reading (Theme swatches, Language, Reading Comfort, Larger Text)
/// 2. About me & reminders (Preferred name, Care focus, Symptoms, Reminders)
/// 3. Privacy & account (App lock, PIN, Privacy guarantees, Emergency help, Log out, Delete data)
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const String _prefGentleNotif = 'mf_gentle_notifications';
  static const String _prefNotifFreq = 'mf_notification_freq';

  bool _gentleNotifications = false;
  String _notificationFrequency = 'daily';

  @override
  void initState() {
    super.initState();
    _loadPersistedSettings();
  }

  Future<void> _loadPersistedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _gentleNotifications = prefs.getBool(_prefGentleNotif) ?? false;
        _notificationFrequency = prefs.getString(_prefNotifFreq) ?? 'daily';
      });
    }
  }

  Future<void> _setGentleNotifications(bool val) async {
    HapticFeedback.lightImpact();
    final strings = ref.read(appStringsProvider);
    if (val) {
      final approved = await GentleReminderService.showPrePermissionSheet(
        context,
        strings,
      );
      if (!approved || !mounted) return;
    }
    final scheduled = await ref.read(gentleReminderServiceProvider).syncSchedule(
          enabled: val,
          frequency: _notificationFrequency,
          strings: strings,
        );
    final effectiveEnabled = val && scheduled;
    if (mounted) {
      setState(() => _gentleNotifications = effectiveEnabled);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefGentleNotif, effectiveEnabled);
    if (val && !scheduled && mounted) {
      showMindToast(context, strings.reminderPermissionDeniedToast);
    }
  }

  Future<void> _setNotificationFrequency(String freq) async {
    HapticFeedback.selectionClick();
    setState(() => _notificationFrequency = freq);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefNotifFreq, freq);
    if (_gentleNotifications) {
      await ref.read(gentleReminderServiceProvider).syncSchedule(
            enabled: true,
            frequency: freq,
            strings: ref.read(appStringsProvider),
          );
    }
  }

  Future<void> _showEditPreferredNameDialog(
    BuildContext context,
    AppStrings strings,
    MindTokens tokens,
    String currentName,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _EditPreferredNameDialog(
        strings: strings,
        tokens: tokens,
        initialName: currentName,
      ),
    );
    if (result != null && mounted) {
      await ref
          .read(profileControllerProvider.notifier)
          .updateAboutMe(preferredName: result);
    }
  }

  void _startDoubleConfirmReset(AppStrings strings, MindTokens tokens) {
    HapticFeedback.heavyImpact();
    showDialog<void>(
      context: context,
      builder: (step1Ctx) => MindDialog(
        title: strings.resetConfirmStep1Title,
        body: strings.resetConfirmStep1Body,
        icon: CupertinoIcons.exclamationmark_triangle,
        destructive: true,
        cancelLabel: strings.keepMyDataBtn,
        confirmLabel: strings.continueBtn,
        onCancel: () => Navigator.of(step1Ctx).pop(),
        onConfirm: () {
          Navigator.of(step1Ctx).pop();
          _showFinalResetDialog(strings, tokens);
        },
      ),
    );
  }

  void _showFinalResetDialog(AppStrings strings, MindTokens tokens) {
    showDialog<void>(
      context: context,
      builder: (step2Ctx) => MindDialog(
        title: strings.resetConfirmStep2Title,
        body: strings.resetConfirmStep2Body,
        icon: CupertinoIcons.trash,
        destructive: true,
        cancelLabel: strings.keepMyDataBtn,
        confirmLabel: strings.deleteEverythingForeverBtn,
        onCancel: () => Navigator.of(step2Ctx).pop(),
        onConfirm: () async {
          Navigator.of(step2Ctx).pop();
          await _performFullLocalReset();
          if (mounted) {
            showMindToast(context, strings.allDataWipedSnackbar);
          }
        },
      ),
    );
  }

  Future<void> _performFullLocalReset() async {
    await ref.read(caseRepositoryProvider).deleteAllCases();
    ref.invalidate(savedCasesProvider);
    ref.invalidate(activeCaseControllerProvider);
    await ref.read(mindTraceControllerProvider.notifier).clearAllTraces();
    await ref.read(journalMemoryControllerProvider.notifier).clearAll();
    await ref.read(profileControllerProvider.notifier).clearProfile();
    await ref.read(journeyControllerProvider.notifier).resetJourney();
    await ref.read(symptomRepositoryProvider).clearAllData();
    ref.invalidate(symptomReportsControllerProvider);
    ref.invalidate(symptomListControllerProvider);
    await ref.read(authControllerProvider.notifier).deleteAccount();
    await ref.read(appLockProvider.notifier).toggleBiometrics(false);
    await ref.read(gentleReminderServiceProvider).cancelReminders();
    // Do NOT wipe the shared master key here: doing so would orphan encrypted
    // clinic_directory_v1 & clinician_workspace_v1 partitions on shared devices.
    await ref.read(secureKeyManagerProvider).clearGeminiApiKey();
    await ref.read(secureKeyManagerProvider).clearGroqApiKey();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('mf_settings_ai_history');
    await prefs.remove(_prefGentleNotif);
    await prefs.remove(_prefNotifFreq);
    await prefs.remove(BiometricSecurityService.prefKeyBiometric);
    await prefs.remove('mind_forensics_clinical_export_history_v1');
    await prefs.remove(UnifiedBackupService.prefLastBackupTime);
    await prefs.remove(UnifiedBackupService.prefLastBackupJson);
    await prefs.remove(UnifiedBackupService.prefLastBackupCount);
    await prefs.remove(kDisplayComfortPrefKey);
    await prefs.remove(kTextScaleTierPrefKey);
    await prefs.remove(kSimpleModePrefKey);
    ref.invalidate(aiConfigProvider);
    ref.invalidate(displayComfortProvider);
    ref.invalidate(textScaleTierProvider);
    ref.invalidate(simpleModeProvider);

    if (mounted) {
      setState(() {
        _gentleNotifications = false;
        _notificationFrequency = 'daily';
      });
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(AppRouter.auth);
      }
    }
  }

  void _showPrivacyDialog(
    BuildContext context,
    AppStrings strings,
    MindTokens tokens,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => MindDialog(
        title: strings.privacyPrinciplesTitle,
        body: strings.privacyPrinciplesBody,
        icon: CupertinoIcons.checkmark_shield,
        confirmLabel: strings.closeBtn,
        onConfirm: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  Future<void> _confirmLogOut(
    BuildContext context,
    AppStrings strings,
    MindTokens tokens,
  ) async {
    final confirmed = await showMindConfirmDialog(
      context,
      title: strings.logOutConfirmTitle,
      body: strings.logOutConfirmBody,
      confirmLabel: strings.logOutBtn,
      cancelLabel: strings.cancelBtn,
      icon: CupertinoIcons.square_arrow_right,
    );
    if (!confirmed || !mounted) return;
    await ref.read(authControllerProvider.notifier).signOut();
    if (!context.mounted) return;
    GoRouter.maybeOf(context)?.go(AppRouter.auth);
  }

  Future<void> _showChangePinDialog(
    BuildContext context,
    AppStrings strings,
    MindTokens tokens,
  ) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _ChangePinDialog(
        patientId: user.id,
        strings: strings,
        tokens: tokens,
      ),
    );
    if (changed == true && mounted) {
      showMindToast(this.context, strings.pinChangedToast);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final currentThemeMode = ref.watch(themeControllerProvider);
    final currentLocale = ref.watch(localeControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final authState = ref.watch(authControllerProvider);
    final appLock = ref.watch(appLockProvider);
    final profileAsync = ref.watch(profileControllerProvider);
    final profile = profileAsync.value;

    final preferredName = profile?.preferredName.trim() ?? '';
    final authUser = authState.user;
    final isClinicConnected = authUser?.isClinicAccount == true;
    final isCloudLinked = authUser != null && !authUser.isAnonymous;

    final themeIndex = currentThemeMode == ThemeMode.light
        ? 0
        : (currentThemeMode == ThemeMode.dark ? 1 : 2);
    final langIndex = currentLocale.languageCode == 'ar'
        ? 2
        : (currentLocale.languageCode == 'fr' ? 1 : 0);
    final comfortMode = ref.watch(displayComfortProvider);

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: MindNavBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleWidget: Text(
          strings.navMe,
          style: LabTheme.textStyle(
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: -0.4,
            color: tokens.ink,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
        child: MindPageContainer(
          maxWidth: 680,
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Warm Personal Header Card
            MindCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.primarySoft,
                      border: Border.all(
                        color: tokens.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const BotanicalEmblem(size: 36),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preferredName.isNotEmpty
                              ? preferredName
                              : strings.meSpaceDefaultTitle,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          strings.profileSubtitle,
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.ink2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        MindBadge(
                          label: isClinicConnected
                              ? strings.connectedToDoctorBadge(
                                  authUser!.doctorName ?? 'Mindora',
                                )
                              : (isCloudLinked
                                    ? strings.vaultStatusCloud
                                    : strings.vaultStatusAnonymous),
                          icon: isClinicConnected || isCloudLinked
                              ? CupertinoIcons.checkmark_seal
                              : CupertinoIcons.device_phone_portrait,
                          backgroundColor: isClinicConnected || isCloudLinked
                              ? tokens.primarySoft
                              : tokens.surface2,
                          textColor: tokens.ink,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (AppEditionConfig.isClinicianApp &&
                (kDebugMode || profile?.userRole == 'clinician')) ...[
              const SizedBox(height: 14),
              MindButton(
                text: strings.openDoctorWorkspaceBtn,
                leadingIcon: CupertinoIcons.heart_circle,
                variant: MindButtonVariant.primary,
                isFullWidth: true,
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('mf_clinician_demo_preview', false);
                  if (!context.mounted) return;
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    router.go(AppRouter.clinician);
                  } else {
                    Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => const ClinicianShellScreen(),
                      ),
                    );
                  }
                },
              ),
            ],

            const SizedBox(height: 22),

            // Card 1: Look & reading
            _sectionLabel(strings.lookAndReadingSection, tokens),
            MindCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.themeModeTitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildThemeSwatchStrip(
                          tokens: tokens,
                          strings: strings,
                          themeIndex: themeIndex,
                        ),
                        const SizedBox(height: 10),
                        MindSegmented(
                          index: themeIndex,
                          labels: [
                            strings.themeSunriseLabel,
                            strings.themeNightLabel,
                            strings.themeAutoLabel,
                          ],
                          onChanged: (idx) {
                            HapticFeedback.selectionClick();
                            final mode = idx == 0
                                ? ThemeMode.light
                                : (idx == 1
                                      ? ThemeMode.dark
                                      : ThemeMode.system);
                            ref
                                .read(themeControllerProvider.notifier)
                                .setTheme(mode);
                          },
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildSwitchRow(
                    tokens: tokens,
                    icon: CupertinoIcons.textformat_size,
                    title: strings.comfortModeTitle,
                    subtitle: strings.comfortModeSub,
                    value: comfortMode,
                    onChanged: (val) => ref
                        .read(displayComfortProvider.notifier)
                        .setComfortMode(val),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.textSizeLabel,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Builder(
                          builder: (context) {
                            final currentTier = ref.watch(textScaleTierProvider);
                            final items = <(TextScaleTier tier, String label)>[
                              (TextScaleTier.normal, strings.normalTextLabel),
                              (TextScaleTier.large, strings.largerTextLabel),
                              (
                                TextScaleTier.extraLarge,
                                strings.biggestTextLabel,
                              ),
                            ];
                            return Row(
                              key: const ValueKey('settings-text-size-segmented'),
                              children: [
                                for (var i = 0; i < items.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  Expanded(
                                    child: Semantics(
                                      button: true,
                                      selected: currentTier == items[i].$1,
                                      label: items[i].$2,
                                      child: MindPressable(
                                        key: ValueKey(
                                          'settings-text-tier-${items[i].$1.name}',
                                        ),
                                        onPressed: () {
                                          HapticFeedback.selectionClick();
                                          ref
                                              .read(textScaleTierProvider.notifier)
                                              .setTier(items[i].$1);
                                        },
                                        borderRadius: BorderRadius.circular(
                                          tokens.buttonRadius,
                                        ),
                                        child: Container(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 10,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: currentTier == items[i].$1
                                                ? tokens.primary
                                                : tokens.surface2,
                                            borderRadius: BorderRadius.circular(
                                              tokens.buttonRadius,
                                            ),
                                            border: Border.all(
                                              color: currentTier == items[i].$1
                                                  ? tokens.primary
                                                  : tokens.line,
                                            ),
                                          ),
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              items[i].$2,
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 13.0,
                                                fontWeight:
                                                    currentTier == items[i].$1
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: currentTier == items[i].$1
                                                    ? tokens.onPrimary
                                                    : tokens.ink,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  Builder(
                    builder: (context) {
                      final simpleMode = ref.watch(simpleModeProvider);
                      final plan = ref.watch(appPersonalizationPlanProvider);
                      return Column(
                        children: [
                          if (plan.recommendSimpleMode && !simpleMode)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
                              child: Container(
                                key: const ValueKey(
                                  'settings-simple-mode-suggestion',
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.cardTint,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: tokens.line),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        strings.simpleModeSuggestionLabel,
                                        style: TextStyle(
                                          fontSize: 13.0,
                                          fontWeight: FontWeight.w600,
                                          color: tokens.ink,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    MindButton(
                                      text: strings.turnOnSimpleModeBtn,
                                      variant: MindButtonVariant.soft,
                                      onPressed: () {
                                        ref
                                            .read(simpleModeProvider.notifier)
                                            .setSimpleMode(true);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          _buildSwitchRow(
                            tokens: tokens,
                            switchKey: const ValueKey(
                              'settings-simple-mode-switch',
                            ),
                            icon: CupertinoIcons.rectangle_3_offgrid,
                            title: strings.simpleModeForPatientLabel,
                            subtitle: strings.simpleModeForPatientHint,
                            value: simpleMode,
                            onChanged: (val) => ref
                                .read(simpleModeProvider.notifier)
                                .setSimpleMode(val),
                          ),
                        ],
                      );
                    },
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.languageTitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        MindSegmented(
                          index: langIndex,
                          labels: const ['EN', 'FR', 'عربي'],
                          onChanged: (idx) {
                            HapticFeedback.selectionClick();
                            final lang = idx == 2
                                ? AppLanguage.arabic
                                : (idx == 1
                                      ? AppLanguage.french
                                      : AppLanguage.english);
                            ref
                                .read(localeControllerProvider.notifier)
                                .setLanguage(lang);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Card 2: About me & reminders
            _sectionLabel(strings.aboutMeAndRemindersSection, tokens),
            MindCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildNavRow(
                    tokens: tokens,
                    icon: CupertinoIcons.person_crop_circle,
                    title: strings.preferredNameLabel,
                    trailingText: preferredName.isNotEmpty
                        ? preferredName
                        : strings.notSetLabel,
                    onTap: () => _showEditPreferredNameDialog(
                      context,
                      strings,
                      tokens,
                      preferredName,
                    ),
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildNavRow(
                    tokens: tokens,
                    icon: CupertinoIcons.book,
                    title: strings.myStoryAndGoalsLabel,
                    subtitle: strings.myAccountSub,
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => const PsychologicalProfileScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildNavRow(
                    tokens: tokens,
                    icon: CupertinoIcons.sparkles,
                    title: strings.toolboxAndBodyNotesLabel,
                    subtitle: strings.calmToolsHeader,
                    onTap: () => Navigator.of(context).push(
                      CupertinoPageRoute(
                        builder: (_) => const InnerObservatoryScreen(),
                      ),
                    ),
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildSwitchRow(
                    tokens: tokens,
                    icon: CupertinoIcons.bell,
                    title: strings.reminderPermissionTitle,
                    subtitle: strings.reminderPermissionBody,
                    value: _gentleNotifications,
                    onChanged: _setGentleNotifications,
                  ),
                  if (_gentleNotifications)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.reminderFrequencyLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _notifFreqChip(
                                'daily',
                                strings.everyDayChip,
                                tokens,
                              ),
                              _notifFreqChip(
                                'alternate',
                                strings.everyTwoDaysChip,
                                tokens,
                              ),
                              _notifFreqChip(
                                'weekly',
                                strings.weeklyChip,
                                tokens,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.surface2,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: tokens.line),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.bell_fill,
                                  size: 16,
                                  color: tokens.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${strings.reminderSamplePrefix} "${strings.gentleReminderBodies.first}"',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontStyle: FontStyle.italic,
                                      color: tokens.ink2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Card 3: Minimalist Privacy, Safety & Account
            _sectionLabel(strings.privacyAccountSection, tokens),
            MindCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSwitchRow(
                    tokens: tokens,
                    icon: CupertinoIcons.lock_shield,
                    title: strings.biometricLockTitle,
                    subtitle: strings.biometricLockDesc,
                    value: appLock.isEnabled,
                    onChanged: (val) async {
                      final success = await ref
                          .read(appLockProvider.notifier)
                          .toggleBiometrics(val);
                      if (!success && val && context.mounted) {
                        showMindToast(
                          context,
                          strings.biometricNotAvailableSnackbar,
                        );
                      }
                    },
                  ),
                  if (isClinicConnected) ...[
                    Divider(
                      height: MindTokens.hairline,
                      thickness: MindTokens.hairline,
                      indent: 56,
                      color: tokens.line,
                    ),
                    _buildNavRow(
                      tokens: tokens,
                      icon: CupertinoIcons.number,
                      title: strings.changePinBtn,
                      onTap: () => _showChangePinDialog(context, strings, tokens),
                    ),
                  ],
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildNavRow(
                    tokens: tokens,
                    icon: CupertinoIcons.checkmark_shield,
                    title: strings.privacyPrinciplesTitle,
                    onTap: () => _showPrivacyDialog(context, strings, tokens),
                  ),
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildNavRow(
                    tokens: tokens,
                    icon: CupertinoIcons.shield_lefthalf_fill,
                    iconColor: tokens.safety,
                    title: strings.supportCrisisRowTitle,
                    onTap: () => SupportModalSheet.show(context),
                  ),
                  if (authUser?.isAnonymous != true) ...[
                    Divider(
                      height: MindTokens.hairline,
                      thickness: MindTokens.hairline,
                      indent: 56,
                      color: tokens.line,
                    ),
                    _buildNavRow(
                      tokens: tokens,
                      icon: CupertinoIcons.square_arrow_right,
                      title: strings.logOutBtn,
                      onTap: () => _confirmLogOut(context, strings, tokens),
                    ),
                  ],
                  Divider(
                    height: MindTokens.hairline,
                    thickness: MindTokens.hairline,
                    indent: 56,
                    color: tokens.line,
                  ),
                  _buildNavRow(
                    tokens: tokens,
                    icon: CupertinoIcons.trash,
                    iconColor: tokens.safety,
                    title: strings.wipeDataTitle,
                    titleColor: tokens.safety,
                    subtitle: strings.wipeDataDesc,
                    onTap: () => _startDoubleConfirmReset(strings, tokens),
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavRow({
    required MindTokens tokens,
    required IconData icon,
    required String title,
    String? subtitle,
    String? trailingText,
    Color? iconColor,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    final stackTrailingBadge = trailingText != null &&
        trailingText.isNotEmpty &&
        subtitle != null &&
        subtitle.isNotEmpty &&
        trailingText.length > 14;

    return MindPressable(
      semanticLabel: title,
      onPressed: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: (iconColor ?? tokens.ink).withValues(
                  alpha: tokens.isDark ? 0.14 : 0.08,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 17, color: iconColor ?? tokens.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: titleColor ?? tokens.ink,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: tokens.ink2,
                        height: 1.35,
                      ),
                    ),
                  ],
                  if (stackTrailingBadge) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.cardTint,
                        borderRadius: BorderRadius.circular(tokens.chipRadius),
                        border: Border.all(
                          color: tokens.ink.withValues(alpha: 0.32),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          trailingText,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!stackTrailingBadge &&
                trailingText != null &&
                trailingText.isNotEmpty) ...[
              const SizedBox(width: 10),
              Flexible(
                fit: FlexFit.loose,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surface2,
                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                    border: Border.all(color: tokens.line),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      trailingText,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            Icon(
              CupertinoIcons.forward,
              size: 16,
              color: tokens.ink3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeSwatchStrip({
    required MindTokens tokens,
    required AppStrings strings,
    required int themeIndex,
  }) {
    Widget buildCard({
      required int idx,
      required String semanticLabel,
      required ThemeMode targetMode,
      required Widget preview,
    }) {
      final selected = themeIndex == idx;
      return Expanded(
        child: MindPressable(
          semanticLabel: semanticLabel,
          selected: selected,
          onPressed: () {
            HapticFeedback.selectionClick();
            ref.read(themeControllerProvider.notifier).setTheme(targetMode);
          },
          borderRadius: BorderRadius.circular(tokens.iconButtonRadius),
          child: Container(
            height: 54,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tokens.iconButtonRadius),
              border: Border.all(
                color: selected ? tokens.ink : tokens.line,
                width: selected ? 1.8 : 1.0,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(tokens.iconButtonRadius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  preview,
                  if (selected)
                    PositionedDirectional(
                      top: 7,
                      end: 7,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.ink,
                          border: Border.all(color: tokens.bg, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget buildMiniFrame({
      required Color bg,
      required Color card,
      required Color border,
      required Color bar,
      required Color subBar,
    }) {
      return ColoredBox(
        color: bg,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: border, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 24,
                  height: 5,
                  decoration: BoxDecoration(
                    color: bar,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: subBar,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        buildCard(
          idx: 0,
          semanticLabel: strings.themeDaylight,
          targetMode: ThemeMode.light,
          preview: buildMiniFrame(
            bg: MindTokens.light.bg,
            card: MindTokens.light.surface,
            border: MindTokens.light.line,
            bar: MindTokens.light.ink,
            subBar: MindTokens.light.ink2.withValues(alpha: 0.35),
          ),
        ),
        const SizedBox(width: 8),
        buildCard(
          idx: 1,
          semanticLabel: strings.themeNight,
          targetMode: ThemeMode.dark,
          preview: buildMiniFrame(
            bg: MindTokens.dark.bg,
            card: MindTokens.dark.surface,
            border: MindTokens.dark.line,
            bar: MindTokens.dark.ink,
            subBar: MindTokens.dark.ink2.withValues(alpha: 0.4),
          ),
        ),
        const SizedBox(width: 8),
        buildCard(
          idx: 2,
          semanticLabel: strings.themeSystem,
          targetMode: ThemeMode.system,
          preview: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ColoredBox(
                  color: MindTokens.light.bg,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: MindTokens.light.surface,
                        borderRadius: const BorderRadiusDirectional.horizontal(
                          start: Radius.circular(6),
                        ),
                        border: Border.all(
                          color: MindTokens.light.line,
                          width: 0.8,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: MindTokens.light.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ColoredBox(
                  color: MindTokens.dark.bg,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      width: 14,
                      height: 24,
                      decoration: BoxDecoration(
                        color: MindTokens.dark.surface,
                        borderRadius: const BorderRadiusDirectional.horizontal(
                          end: Radius.circular(6),
                        ),
                        border: Border.all(
                          color: MindTokens.dark.line,
                          width: 0.8,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: MindTokens.dark.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchRow({
    required MindTokens tokens,
    Key? switchKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tokens.ink.withValues(alpha: tokens.isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 17, color: tokens.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: tokens.ink2,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MindSwitch(
            key: switchKey,
            value: value,
            semanticLabel: title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _notifFreqChip(
    String freq,
    String label,
    MindTokens tokens,
  ) {
    final isSelected = _notificationFrequency == freq;
    return MindPressable(
      semanticLabel: label,
      selected: isSelected,
      onPressed: () => _setNotificationFrequency(freq),
      borderRadius: BorderRadius.circular(tokens.chipRadius),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? tokens.cardTint : tokens.surface2,
          borderRadius: BorderRadius.circular(tokens.chipRadius),
          border: Border.all(
            color: isSelected ? tokens.ink : tokens.line,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(CupertinoIcons.checkmark, size: 15, color: tokens.ink),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? tokens.ink : tokens.ink2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String title, MindTokens tokens) {
    return MindSectionHeader(
      title: title,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 8, 8),
    );
  }
}

class _EditPreferredNameDialog extends StatefulWidget {
  const _EditPreferredNameDialog({
    required this.strings,
    required this.tokens,
    required this.initialName,
  });

  final AppStrings strings;
  final MindTokens tokens;
  final String initialName;

  @override
  State<_EditPreferredNameDialog> createState() =>
      _EditPreferredNameDialogState();
}

class _EditPreferredNameDialogState extends State<_EditPreferredNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final tokens = widget.tokens;
    return MindDialog(
      title: strings.preferredNameLabel,
      icon: CupertinoIcons.person,
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: TextStyle(color: tokens.ink, fontSize: 14.5),
        decoration: InputDecoration(
          hintText: strings.editPreferredNameHint,
        ),
      ),
      cancelLabel: strings.cancelBtn,
      confirmLabel: strings.saveChangesBtn,
      onCancel: () => Navigator.of(context).pop(),
      onConfirm: () => Navigator.of(context).pop(_controller.text.trim()),
    );
  }
}

class _ChangePinDialog extends ConsumerStatefulWidget {
  const _ChangePinDialog({
    required this.patientId,
    required this.strings,
    required this.tokens,
  });

  final String patientId;
  final AppStrings strings;
  final MindTokens tokens;

  @override
  ConsumerState<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<_ChangePinDialog> {
  final TextEditingController _currentCtrl = TextEditingController();
  final TextEditingController _newCtrl = TextEditingController();
  String? _errorMsg;
  bool _saving = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final tokens = widget.tokens;
    return MindDialog(
      title: strings.changePinBtn,
      icon: CupertinoIcons.number,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _currentCtrl,
            obscureText: _obscureCurrent,
            keyboardType: TextInputType.number,
            style: TextStyle(color: tokens.ink, fontSize: 14.5),
            decoration: InputDecoration(
              labelText: strings.currentPinLabel,
              suffixIcon: IconButton(
                tooltip: strings.toggleVisibilityTooltip,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  _obscureCurrent
                      ? CupertinoIcons.eye
                      : CupertinoIcons.eye_slash,
                  size: 18,
                  color: tokens.ink2,
                ),
                onPressed: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _newCtrl,
            obscureText: _obscureNew,
            keyboardType: TextInputType.number,
            style: TextStyle(color: tokens.ink, fontSize: 14.5),
            decoration: InputDecoration(
              labelText: strings.newPinLabel,
              suffixIcon: IconButton(
                tooltip: strings.toggleVisibilityTooltip,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  _obscureNew
                      ? CupertinoIcons.eye
                      : CupertinoIcons.eye_slash,
                  size: 18,
                  color: tokens.ink2,
                ),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMsg!,
              style: TextStyle(
                color: tokens.safety,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
      cancelLabel: strings.cancelBtn,
      confirmLabel: strings.saveNewPinBtn,
      onCancel: _saving ? null : () => Navigator.of(context).pop(false),
      onConfirm: _saving
          ? null
          : () async {
              final next = _newCtrl.text.trim();
              if (next.length < 4) {
                setState(() => _errorMsg = strings.pinFieldHint);
                return;
              }
              setState(() {
                _saving = true;
                _errorMsg = null;
              });
              try {
                await ref
                    .read(clinicAuthRepositoryProvider)
                    .changePatientPin(
                      patientId: widget.patientId,
                      currentPin: _currentCtrl.text.trim(),
                      newPin: next,
                    );
                if (context.mounted) {
                  Navigator.of(context).pop(true);
                }
              } on ClinicAuthException catch (e) {
                if (mounted) {
                  setState(() {
                    _saving = false;
                    _errorMsg = e.message;
                  });
                }
              }
            },
    );
  }
}
