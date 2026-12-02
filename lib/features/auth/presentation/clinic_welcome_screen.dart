import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_controller.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/lab_theme.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/safety/support_button.dart';
import '../../../core/widgets/ambient_scaffold.dart';
import '../../../core/widgets/mind_badge.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_inset_group.dart';
import '../../../core/widgets/mind_page_container.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mind_toast.dart';
import '../../../core/widgets/mood_face.dart';
import '../../clinic_sync/controllers/clinic_sync_providers.dart';
import '../../clinic_sync/domain/clinic_account_models.dart';
import '../controllers/auth_controller.dart';

/// One-time transparency & welcome screen shown after a patient logs into a
/// doctor-provisioned clinic account for the first time.
class ClinicWelcomeScreen extends ConsumerStatefulWidget {
  const ClinicWelcomeScreen({super.key});

  @override
  ConsumerState<ClinicWelcomeScreen> createState() =>
      _ClinicWelcomeScreenState();
}

class _ClinicWelcomeScreenState extends ConsumerState<ClinicWelcomeScreen> {
  bool _showChangePin = false;
  bool _isSavingPin = false;
  bool _pinUpdated = false;
  bool _isCompleting = false;
  bool _obscureCurrentPin = true;
  bool _obscureNewPin = true;
  bool _obscureConfirmPin = true;
  String? _pinError;

  final GlobalKey<FormState> _pinFormKey = GlobalKey<FormState>();
  final TextEditingController _currentPinCtrl = TextEditingController();
  final TextEditingController _newPinCtrl = TextEditingController();
  final TextEditingController _confirmPinCtrl = TextEditingController();

  @override
  void dispose() {
    _currentPinCtrl.dispose();
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _updatePin(AppStrings strings, {required bool isQrSession}) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    final cur = _currentPinCtrl.text.trim();
    final next = _newPinCtrl.text.trim();
    final confirm = _confirmPinCtrl.text.trim();
    if (next.length < 4) {
      setState(() => _pinError = strings.authPinTooShortError);
      return;
    }
    if (confirm != next) {
      setState(() => _pinError = strings.pinsDoNotMatchError);
      return;
    }

    setState(() {
      _isSavingPin = true;
      _pinError = null;
    });
    try {
      await ref.read(clinicAuthRepositoryProvider).changePatientPin(
            patientId: user.id,
            currentPin: isQrSession ? '' : cur,
            newPin: next,
            skipCurrentPinCheck: isQrSession,
          );
      if (mounted) {
        setState(() {
          _pinUpdated = true;
          _showChangePin = false;
          _isSavingPin = false;
        });
        showMindToast(context, strings.pinChangedToast);
      }
    } on ClinicAuthException catch (e) {
      if (mounted) {
        setState(() {
          _pinError = strings.localizedClinicAuthError(e.code);
          _isSavingPin = false;
        });
      }
    }
  }

  Future<void> _continueToHome() async {
    if (_isCompleting) return;
    HapticFeedback.mediumImpact();
    setState(() => _isCompleting = true);
    await ref.read(authControllerProvider.notifier).acceptClinicWelcome();
    if (mounted) {
      GoRouter.maybeOf(context)?.go(AppRouter.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final isQrSession = authState.signedInViaQr;
    final patientName = user?.codename ?? '';
    final doctorName = user?.doctorName ??
        (strings.isArabic
            ? 'طبيبك'
            : (strings.isFrench ? 'votre médecin' : 'your doctor'));

    return AmbientScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          physics: const BouncingScrollPhysics(),
          child: MindPageContainer(
            maxWidth: 460,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // Unified minimalist utility top row
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mindora',
                      style: LabTheme.textStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: tokens.ink,
                        isArabic: strings.isArabic,
                      ),
                    ),
                  ),
                  MindBadge(
                    key: const ValueKey<String>('clinic-welcome-lang-btn'),
                    icon: CupertinoIcons.globe,
                    label: AppLanguage.fromCode(strings.languageCode).shortCode,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final next = switch (strings.languageCode) {
                        'en' => AppLanguage.french,
                        'fr' => AppLanguage.arabic,
                        _ => AppLanguage.english,
                      };
                      ref
                          .read(localeControllerProvider.notifier)
                          .setLanguage(next);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Center(
                child: MoodFace(
                  mood: AppMood.good,
                  size: 56,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                strings.clinicWelcomeTitle(patientName),
                textAlign: TextAlign.center,
                style: LabTheme.textStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.55,
                  color: tokens.ink,
                  isArabic: strings.isArabic,
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: MindBadge(
                  icon: CupertinoIcons.heart_circle,
                  label: strings.clinicWelcomeConnectedTo(doctorName),
                  backgroundColor: tokens.primarySoft,
                  borderColor: tokens.primary.withValues(alpha: 0.25),
                  textColor: tokens.ink,
                ),
              ),
              const SizedBox(height: 20),

              // Unified iOS Inset Group: Doctor Sync transparency + Safety notice
              MindInsetGroup(
                dividerIndent: 52,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.lock_shield,
                          size: 22,
                          color: tokens.primary,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.clinicWelcomeAutoSyncTitle,
                                style: LabTheme.textStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                strings.clinicWelcomeAutoSyncBody(doctorName),
                                style: LabTheme.textStyle(
                                  fontSize: 14.5,
                                  height: 1.45,
                                  color: tokens.ink2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.shield_lefthalf_fill,
                          size: 22,
                          color: tokens.safety,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.clinicWelcomeNotEmergencyTitle,
                                style: LabTheme.textStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                strings.clinicWelcomeNotEmergencyBody,
                                style: LabTheme.textStyle(
                                  fontSize: 14,
                                  height: 1.45,
                                  color: tokens.ink2,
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
              const SizedBox(height: 14),

              // Optional PIN personalization (clean iOS inset disclosure)
              if (!_pinUpdated)
                MindInsetGroup(
                  dividerIndent: 48,
                  children: [
                    MindPressable(
                      semanticLabel: strings.setOwnPinOptionalBtn,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _showChangePin = !_showChangePin);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.number,
                              size: 20,
                              color: tokens.ink2,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                strings.setOwnPinOptionalBtn,
                                style: LabTheme.textStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.ink,
                                  isArabic: strings.isArabic,
                                ),
                              ),
                            ),
                            Icon(
                              _showChangePin
                                  ? CupertinoIcons.chevron_up
                                  : CupertinoIcons.chevron_down,
                              size: 16,
                              color: tokens.ink2,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showChangePin)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                        child: Form(
                          key: _pinFormKey,
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!isQrSession) ...[
                                  TextFormField(
                                    key: const ValueKey<String>(
                                      'welcome-current-pin-field',
                                    ),
                                    controller: _currentPinCtrl,
                                    obscureText: _obscureCurrentPin,
                                    keyboardType: TextInputType.visiblePassword,
                                    autofillHints: const [AutofillHints.password],
                                    textDirection: TextDirection.ltr,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      labelText: strings.currentPinLabel,
                                      suffixIcon: IconButton(
                                        tooltip: strings.toggleVisibilityTooltip,
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        icon: Icon(
                                          _obscureCurrentPin
                                              ? CupertinoIcons.eye
                                              : CupertinoIcons.eye_slash,
                                          size: 20,
                                          color: tokens.ink2,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscureCurrentPin =
                                              !_obscureCurrentPin,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                TextFormField(
                                  key: const ValueKey<String>(
                                    'welcome-new-pin-field',
                                  ),
                                  controller: _newPinCtrl,
                                  obscureText: _obscureNewPin,
                                  keyboardType: TextInputType.visiblePassword,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
                                  textDirection: TextDirection.ltr,
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: strings.newPinLabel,
                                    suffixIcon: IconButton(
                                      tooltip: strings.toggleVisibilityTooltip,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      icon: Icon(
                                        _obscureNewPin
                                            ? CupertinoIcons.eye
                                            : CupertinoIcons.eye_slash,
                                        size: 20,
                                        color: tokens.ink2,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscureNewPin = !_obscureNewPin,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextFormField(
                                  key: const ValueKey<String>(
                                    'welcome-confirm-pin-field',
                                  ),
                                  controller: _confirmPinCtrl,
                                  obscureText: _obscureConfirmPin,
                                  keyboardType: TextInputType.visiblePassword,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
                                  textDirection: TextDirection.ltr,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _updatePin(
                                    strings,
                                    isQrSession: isQrSession,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: strings.confirmNewPinLabel,
                                    suffixIcon: IconButton(
                                      tooltip: strings.toggleVisibilityTooltip,
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      icon: Icon(
                                        _obscureConfirmPin
                                            ? CupertinoIcons.eye
                                            : CupertinoIcons.eye_slash,
                                        size: 20,
                                        color: tokens.ink2,
                                      ),
                                      onPressed: () => setState(
                                        () => _obscureConfirmPin =
                                            !_obscureConfirmPin,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_pinError != null) ...[
                                  const SizedBox(height: 8),
                                  Semantics(
                                    container: true,
                                    liveRegion: true,
                                    child: Text(
                                      _pinError!,
                                      style: LabTheme.textStyle(
                                        fontSize: 13,
                                        color: tokens.safety,
                                        fontWeight: FontWeight.w600,
                                        isArabic:
                                            Directionality.of(context) ==
                                            TextDirection.rtl,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                MindButton(
                                  key: const ValueKey<String>(
                                    'welcome-save-pin-btn',
                                  ),
                                  text: strings.saveNewPinBtn,
                                  variant: MindButtonVariant.secondary,
                                  isFullWidth: true,
                                  isLoading: _isSavingPin,
                                  onPressed: () => _updatePin(
                                    strings,
                                    isQrSession: isQrSession,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

              const SizedBox(height: 20),
              MindButton(
                key: const ValueKey<String>('clinic-welcome-start-btn'),
                text: strings.enterAppBtn,
                trailingIcon: Directionality.of(context) == TextDirection.rtl
                    ? CupertinoIcons.arrow_left
                    : CupertinoIcons.arrow_right,
                isFullWidth: true,
                isLoading: _isCompleting,
                onPressed: _continueToHome,
              ),
              const SizedBox(height: 16),
              const Center(child: EmergencyHelpLink()),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
