import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/localization/app_strings.dart';
import '../../app/localization/locale_controller.dart';
import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_tokens.dart';
import '../safety/support_button.dart';
import '../widgets/mind_badge.dart';
import '../widgets/mind_button.dart';
import '../widgets/mind_toast.dart';
import 'app_lock_provider.dart';

/// Full-screen privacy lock overlay protecting private Mindora sessions.
///
/// Always preserves top-end [SupportButton] crisis access even while locked,
/// uses Warm Alabaster / Vercel Obsidian tokens, and provides a 56dp Unlock CTA.
class LockOverlay extends ConsumerStatefulWidget {
  const LockOverlay({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockOverlay> createState() => _LockOverlayState();
}

class _LockOverlayState extends ConsumerState<LockOverlay>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      ref.read(appLockProvider.notifier).lockManually();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(appLockProvider);
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    if (!lockState.isInitialized) {
      return ColoredBox(color: tokens.bg, child: const SizedBox.expand());
    }

    if (!lockState.isLocked) {
      return widget.child;
    }

    return Directionality(
      textDirection: strings.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: tokens.bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
                child: Row(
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
                      key: const ValueKey<String>('lock-overlay-lang-btn'),
                      icon: CupertinoIcons.globe,
                      label:
                          AppLanguage.fromCode(strings.languageCode).shortCode,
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
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: tokens.primarySoft,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: tokens.primary.withValues(alpha: 0.22),
                                width: MindTokens.hairline,
                              ),
                            ),
                            child: Icon(
                              CupertinoIcons.lock_shield,
                              size: 28,
                              color: tokens.primary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            strings.welcomeBackLockTitle,
                            textAlign: TextAlign.center,
                            style: LabTheme.textStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.55,
                              color: tokens.ink,
                              isArabic: strings.isArabic,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            strings.biometricVaultLockedDesc,
                            textAlign: TextAlign.center,
                            style: LabTheme.textStyle(
                              fontSize: 14.5,
                              height: 1.45,
                              color: tokens.ink2,
                              isArabic: strings.isArabic,
                            ),
                          ),
                          const SizedBox(height: 28),
                  MindButton(
                    text: strings.unlockWithBiometricsBtn,
                    leadingIcon: CupertinoIcons.lock_open,
                    isFullWidth: true,
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      final success = await ref
                          .read(appLockProvider.notifier)
                          .unlock(reason: strings.biometricUnlockReason);
                      if (!success && context.mounted) {
                        showMindToast(context, strings.biometricFailedSnackbar);
                      }
                    },
                  ),
                  const SizedBox(height: 18),
                  const EmergencyHelpLink(),
                ],
              ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
