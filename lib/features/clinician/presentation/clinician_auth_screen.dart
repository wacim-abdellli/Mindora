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
import '../../../core/security/app_lock_provider.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/widgets/mind_badge.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_inset_group.dart';
import '../../../core/widgets/mind_spinner.dart';
import '../data/clinician_auth_service.dart';

/// Clinic PIN & optional Biometric gate for the Mindora Doctor Edition.
///
/// Ensures psychiatric records in `main_clinician.dart` are never exposed on
/// cold boot without explicit clinician unlock.
class ClinicianAuthScreen extends ConsumerStatefulWidget {
  const ClinicianAuthScreen({super.key});

  @override
  ConsumerState<ClinicianAuthScreen> createState() =>
      _ClinicianAuthScreenState();
}

class _ClinicianAuthScreenState extends ConsumerState<ClinicianAuthScreen> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  bool _loadingConfig = true;
  bool _isSetupMode = false;
  bool _submitting = false;
  bool _obscurePin = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _checkPinStatus();
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _checkPinStatus() async {
    final hasPin = await ref.read(clinicianAuthServiceProvider).isPinConfigured();
    if (!mounted) return;
    setState(() {
      _isSetupMode = !hasPin;
      _loadingConfig = false;
    });
  }

  Future<void> _submit(AppStrings strings) async {
    final pin = _pinController.text.trim();
    if (pin.length < 4) {
      setState(() => _errorText = strings.clinicianPinTooShortError);
      return;
    }

    if (_isSetupMode) {
      final confirm = _confirmPinController.text.trim();
      if (pin != confirm) {
        setState(() => _errorText = strings.clinicianPinMismatchError);
        return;
      }
      setState(() {
        _submitting = true;
        _errorText = null;
      });
      try {
        await ref.read(clinicianAuthServiceProvider).setupPin(pin);
        HapticFeedback.mediumImpact();
        if (mounted) {
          GoRouter.maybeOf(context)?.go(AppRouter.clinician);
        }
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final ok = await ref.read(clinicianAuthServiceProvider).verifyAndUnlock(
            pin,
          );
      if (!mounted) return;
      if (ok) {
        HapticFeedback.mediumImpact();
        GoRouter.maybeOf(context)?.go(AppRouter.clinician);
      } else {
        HapticFeedback.heavyImpact();
        setState(() => _errorText = strings.clinicianInvalidPinError);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _tryBiometricUnlock(AppStrings strings) async {
    final ok = await ref.read(clinicianAuthServiceProvider).unlockWithBiometrics(
          BiometricSecurityService(),
          localizedReason: strings.clinicianBiometricReason,
        );
    if (!mounted) return;
    if (ok) {
      HapticFeedback.mediumImpact();
      GoRouter.maybeOf(context)?.go(AppRouter.clinician);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final appLock = ref.watch(appLockProvider);
    final langCode = strings.languageCode;
    final currentLang = AppLanguage.fromCode(langCode);

    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Mindora',
                          style: LabTheme.textStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: tokens.ink,
                            isArabic: strings.isArabic,
                          ),
                        ),
                        const SizedBox(width: 8),
                        MindBadge(label: strings.doctorEditionBadge),
                      ],
                    ),
                  ),
                  MindBadge(
                    key: const ValueKey<String>('clinician-auth-lang-cycle-btn'),
                    icon: CupertinoIcons.globe,
                    label: currentLang.shortCode,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      final next = switch (langCode) {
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
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: _loadingConfig
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(child: MindSpinner(size: 24)),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: tokens.primarySoft,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: tokens.primary.withValues(
                                        alpha: 0.22,
                                      ),
                                      width: MindTokens.hairline,
                                    ),
                                  ),
                                  child: Icon(
                                    CupertinoIcons.lock_shield,
                                    size: 26,
                                    color: tokens.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _isSetupMode
                                    ? strings.clinicianPinSetupTitle
                                    : strings.clinicianAuthTitle,
                                textAlign: TextAlign.center,
                                style: LabTheme.textStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.55,
                                  color: tokens.ink,
                                  isArabic: strings.isArabic,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _isSetupMode
                                    ? strings.clinicianPinSetupSubtitle
                                    : strings.clinicianAuthSubtitle,
                                textAlign: TextAlign.center,
                                style: LabTheme.textStyle(
                                  fontSize: 14.5,
                                  height: 1.4,
                                  color: tokens.ink2,
                                  isArabic: strings.isArabic,
                                ),
                              ),
                              if (_errorText != null) ...[
                                const SizedBox(height: 16),
                                Semantics(
                                  container: true,
                                  liveRegion: true,
                                  child: Container(
                                    key: const ValueKey<String>(
                                      'clinician-auth-error-banner',
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: tokens.safetySoft,
                                      borderRadius: BorderRadius.circular(
                                        tokens.inputRadius,
                                      ),
                                      border: Border.all(
                                        color: tokens.safety.withValues(
                                          alpha: 0.35,
                                        ),
                                        width: MindTokens.hairline,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.exclamationmark_circle,
                                          size: 18,
                                          color: tokens.safety,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _errorText!,
                                            style: LabTheme.textStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: tokens.safety,
                                              isArabic: strings.isArabic,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              Form(
                                child: AutofillGroup(
                                  child: MindInsetGroup(
                                    dividerIndent: 48,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        child: TextFormField(
                                          key: const ValueKey<String>(
                                            'clinician-auth-pin-field',
                                          ),
                                          controller: _pinController,
                                          obscureText: _obscurePin,
                                          textDirection: TextDirection.ltr,
                                          keyboardType: TextInputType.number,
                                          autofillHints: [
                                            _isSetupMode
                                                ? AutofillHints.newPassword
                                                : AutofillHints.password,
                                          ],
                                          textInputAction: _isSetupMode
                                              ? TextInputAction.next
                                              : TextInputAction.done,
                                          onFieldSubmitted: (_) {
                                            if (!_isSetupMode) _submit(strings);
                                          },
                                          style: LabTheme.textStyle(
                                            fontSize: 16,
                                            color: tokens.ink,
                                          ),
                                          decoration: InputDecoration(
                                            filled: false,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            errorBorder: InputBorder.none,
                                            focusedErrorBorder:
                                                InputBorder.none,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 14,
                                                ),
                                            labelText:
                                                strings.clinicianPinFieldLabel,
                                            prefixIcon: Icon(
                                              CupertinoIcons.lock,
                                              size: 19,
                                              color: tokens.ink2,
                                            ),
                                            suffixIcon: IconButton(
                                              tooltip: strings
                                                  .toggleVisibilityTooltip,
                                              constraints: const BoxConstraints(
                                                minWidth: 48,
                                                minHeight: 48,
                                              ),
                                              icon: Icon(
                                                _obscurePin
                                                    ? CupertinoIcons.eye
                                                    : CupertinoIcons.eye_slash,
                                                size: 19,
                                                color: tokens.ink2,
                                              ),
                                              onPressed: () => setState(
                                                () => _obscurePin =
                                                    !_obscurePin,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_isSetupMode)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 2,
                                          ),
                                          child: TextFormField(
                                            key: const ValueKey<String>(
                                              'clinician-auth-confirm-pin-field',
                                            ),
                                            controller: _confirmPinController,
                                            obscureText: _obscurePin,
                                            textDirection: TextDirection.ltr,
                                            keyboardType: TextInputType.number,
                                            autofillHints: const [
                                              AutofillHints.newPassword,
                                            ],
                                            textInputAction:
                                                TextInputAction.done,
                                            onFieldSubmitted: (_) =>
                                                _submit(strings),
                                            style: LabTheme.textStyle(
                                              fontSize: 16,
                                              color: tokens.ink,
                                            ),
                                            decoration: InputDecoration(
                                              filled: false,
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              errorBorder: InputBorder.none,
                                              focusedErrorBorder:
                                                  InputBorder.none,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 14,
                                                  ),
                                              labelText: strings
                                                  .clinicianConfirmPinLabel,
                                              prefixIcon: Icon(
                                                CupertinoIcons.checkmark_shield,
                                                size: 19,
                                                color: tokens.ink2,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              MindButton(
                                key: const ValueKey<String>(
                                  'clinician-auth-submit-btn',
                                ),
                                text: _isSetupMode
                                    ? strings.clinicianCreatePinBtn
                                    : strings.clinicianUnlockBtn,
                                leadingIcon: CupertinoIcons.lock_open,
                                isFullWidth: true,
                                isLoading: _submitting,
                                onPressed: () => _submit(strings),
                              ),
                              if (!_isSetupMode && appLock.isEnabled) ...[
                                const SizedBox(height: 10),
                                MindButton(
                                  text: strings.unlockWithBiometricsBtn,
                                  variant: MindButtonVariant.secondary,
                                  leadingIcon: CupertinoIcons.lock_shield,
                                  isFullWidth: true,
                                  onPressed: () => _tryBiometricUnlock(strings),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
