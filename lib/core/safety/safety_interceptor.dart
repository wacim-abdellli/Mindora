import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/localization/app_strings.dart';
import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_tokens.dart';
import '../widgets/mind_dialog.dart';
import 'crisis_keywords.dart';
import 'support_button.dart';

/// Two-Layer Safety Coordinator for Mindora.
///
/// Layer 1: Offline local keyword scan (zero AI required).
/// Layer 2: Model safetyLevel evaluation.
/// Rule: The HIGHEST safety level always wins.
class SafetyInterceptor {
  /// Evaluates user text and AI output to determine the winning safety level.
  static int resolveSafetyLevel({
    required String userText,
    required int aiSafetyLevel,
  }) {
    final layer1Level = CrisisKeywords.evaluateText(userText);
    return layer1Level > aiSafetyLevel ? layer1Level : aiSafetyLevel;
  }

  /// Displays the Level 2 Gentle Pause dialog with warm, Grade-4 human clarity
  /// and 1-tap Tunisian emergency support (80 10 50 50, 190, 198).
  static void showCrisisPauseDialog(BuildContext context) {
    final tokens = context.tokens;
    final strings = AppStrings.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: tokens.scrim,
      builder: (ctx) => MindDialog(
        title: strings.crisisPauseHumanTitle,
        icon: CupertinoIcons.shield_lefthalf_fill,
        destructive: true,
        cancelLabel: strings.iAmSafeNowBtn,
        onCancel: () => Navigator.of(ctx).pop(),
        confirmLabel: strings.viewSupportResourcesBtn,
        onConfirm: () {
          final rootNav = Navigator.of(ctx, rootNavigator: true);
          Navigator.of(ctx).pop();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (rootNav.mounted) {
              SupportModalSheet.show(rootNav.context);
            }
          });
        },
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.crisisPauseBody,
              style: LabTheme.textStyle(
                fontSize: 15.0,
                height: 1.5,
                color: tokens.ink2,
                isArabic: isRtl,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.safetySoft,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: tokens.dangerBorder,
                  width: MindTokens.hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.greenLineTitle,
                    style: LabTheme.textStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: tokens.ink,
                      isArabic: isRtl,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    strings.greenLineSubtitle,
                    style: LabTheme.textStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: tokens.safety,
                      isArabic: isRtl,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
