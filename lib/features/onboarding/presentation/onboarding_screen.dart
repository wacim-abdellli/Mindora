import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_controller.dart';
import '../../../app/router/app_router.dart';
import '../../../app/theme/lab_theme.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/widgets/ambient_scaffold.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_page_container.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mood_face.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../journey/controllers/journey_controller.dart';
import '../../profile/controllers/profile_controller.dart';

/// Strict minimalist 1-screen welcome entry for Mindora.
///
/// Presents brand identity, short value line, EN / FR / AR language switcher,
/// and direct entry (`Start` -> `/`, `Sign in` -> `/auth`). Theme & accessibility
/// preferences live inside the `Me` tab (`SettingsScreen`).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  bool _isFinishing = false;

  Future<void> _startNow() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    HapticFeedback.mediumImpact();

    try {
      final authCtrl = ref.read(authControllerProvider.notifier);
      await authCtrl.createAnonymousVault();
      await authCtrl.completeOnboarding();

      final currentProfile = await ref.read(profileControllerProvider.future);
      final userId = ref.read(authControllerProvider).user?.id ?? 'local_user';
      final profile = currentProfile.copyWith(
        userId: userId,
        userRole: 'patient',
        onboardingStep: 1,
        updatedAt: DateTime.now(),
      );

      await ref.read(profileControllerProvider.notifier).saveFullProfile(profile);
      await ref.read(journeyControllerProvider.notifier).resetJourney();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('mf_preferred_workspace', 'patient');

      if (mounted) {
        GoRouter.maybeOf(context)?.go(AppRouter.home);
      }
    } finally {
      if (mounted) {
        setState(() => _isFinishing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final activeLocale = ref.watch(localeControllerProvider);

    return AmbientScaffold(
      body: SafeArea(
        child: MindPageContainer(
          maxWidth: 480,
          padding: EdgeInsets.zero,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                key: const ValueKey('onboarding_step_0'),
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 40).clamp(0.0, 2000.0),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(
                            child: MoodFace(
                              mood: AppMood.good,
                              size: 76,
                              isSelected: true,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Mindora',
                            textAlign: TextAlign.center,
                            style: LabTheme.textStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.7,
                              height: 1.15,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            strings.onboardingWelcomeBody,
                            textAlign: TextAlign.center,
                            style: LabTheme.textStyle(
                              fontSize: 16,
                              height: 1.4,
                              color: tokens.ink2,
                              isArabic: strings.isArabic,
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildLanguageSelector(tokens, activeLocale),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.lock_shield,
                                size: 15,
                                color: tokens.ink2,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  strings.onboardingPrivacyPromise,
                                  textAlign: TextAlign.center,
                                  style: LabTheme.textStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: tokens.ink2,
                                    isArabic: strings.isArabic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          MindButton(
                            key: const ValueKey<String>('onboarding-start-btn'),
                            text: strings.onboardingStartBtn,
                            size: MindButtonSize.lg,
                            isFullWidth: true,
                            isLoading: _isFinishing,
                            onPressed: _startNow,
                          ),
                          const SizedBox(height: 10),
                          MindButton(
                            key: const ValueKey<String>('onboarding-sign-in-btn'),
                            text: strings.signInTab,
                            variant: MindButtonVariant.soft,
                            isFullWidth: true,
                            onPressed: () =>
                                GoRouter.maybeOf(context)?.push(AppRouter.auth),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(MindTokens tokens, Locale activeLocale) {
    return Row(
      children: [
        for (var i = 0; i < AppLanguage.values.length; i++) ...[
          Expanded(
            child: Builder(
              builder: (_) {
                final lang = AppLanguage.values[i];
                final selected = activeLocale.languageCode == lang.code;
                return MindPressable(
                  key: ValueKey<String>('onboarding-lang-${lang.code}'),
                  semanticLabel: lang.displayName,
                  selected: selected,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref.read(localeControllerProvider.notifier).setLanguage(lang);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 12,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? tokens.primary : tokens.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? tokens.primary : tokens.lineStrong,
                      ),
                      boxShadow: selected ? null : tokens.shadows,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        lang.displayName,
                        maxLines: 1,
                        style: LabTheme.textStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: selected ? tokens.onPrimary : tokens.ink,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (i < AppLanguage.values.length - 1) const SizedBox(width: 8),
        ],
      ],
    );
  }
}
