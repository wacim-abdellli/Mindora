import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/theme/display_comfort_controller.dart';
import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/features/mind_trace/domain/adaptive_tracking_engine.dart';
import 'package:mind_forensics/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mind_forensics/features/profile/domain/care_intensity_tier.dart';
import 'package:mind_forensics/features/settings/presentation/settings_screen.dart';
import 'package:mind_forensics/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

int _wordCount(String raw) {
  return raw
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .length;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'mf_onboarding_completed': true});
  });

  group('Phase 4 — Zero-Yapping Apple HIG Copy Budget & 3-Tier Text Size', () {
    test(
      'Navigation titles, buttons, routine labels, and AdaptiveTrackingEngine specs meet strict word budgets in EN/FR/AR',
      () {
        final emojiRegex = RegExp(
          r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
          unicode: true,
        );
        const forbidden = [
          'relapse',
          'calorie',
          'weight loss',
          'diet plan',
          'cbt treatment',
        ];

        for (final lang in const ['en', 'fr', 'ar']) {
          final s = AppStrings(lang);

          // Nav / section titles <= 4 words
          for (final title in [
            s.navToday,
            s.navTrack,
            s.navTalk,
            s.navPatterns,
            s.navProfile,
            s.careLevelLabel,
            s.textSizeLabel,
            s.yourWeekHeader,
          ]) {
            expect(title.trim(), isNotEmpty);
            expect(
              _wordCount(title),
              lessThanOrEqualTo(4),
              reason: '$lang title too wordy: "$title"',
            );
          }

          // Primary CTA / routine / text-tier labels <= 3 words
          for (final btn in [
            s.breatheQuickBtn,
            s.talkItOutBtn,
            s.routineBackBtn,
            s.routineSkipStepBtn,
            s.routineFinishNowBtn,
            s.routineReviewStepsBtn,
            s.normalTextLabel,
            s.largerTextLabel,
            s.biggestTextLabel,
            s.careTierSteadyLabel,
            s.careTierWatchfulLabel,
            s.careTierCloserCareLabel,
          ]) {
            expect(btn.trim(), isNotEmpty);
            expect(
              _wordCount(btn),
              lessThanOrEqualTo(3),
              reason: '$lang button label too wordy: "$btn"',
            );
          }

          // Short helper labels <= 8 words
          for (final hint in [
            s.comfortModeSub,
            s.onboardingFocusSubtitle,
            s.comfortModeOnboardingHint,
            s.textSizePreviewSample,
          ]) {
            expect(hint.trim(), isNotEmpty);
            expect(
              _wordCount(hint),
              lessThanOrEqualTo(8),
              reason: '$lang hint too long: "$hint"',
            );
          }

          // CareIntensityTier titles & subtitles free of forbidden jargon & emojis
          for (final tier in CareIntensityTier.values) {
            final label = tier.localizedLabel(s);
            final sub = tier.localizedSubtitle(s);
            for (final text in [label, sub]) {
              expect(emojiRegex.hasMatch(text), isFalse);
              final lower = text.toLowerCase();
              for (final bad in forbidden) {
                expect(lower.contains(bad), isFalse);
              }
            }
          }

          // AdaptiveTrackingEngine questions <= 10 words, options <= 4 words
          const allSpecs = [
            AdaptiveTrackingEngine.sleepHoursSpec,
            AdaptiveTrackingEngine.sleepQualitySpec,
            AdaptiveTrackingEngine.motorEnergySpec,
            AdaptiveTrackingEngine.anxietyTensionSpec,
            AdaptiveTrackingEngine.loopLoadSpec,
            AdaptiveTrackingEngine.urgeResponseSpec,
            AdaptiveTrackingEngine.anhedoniaSparkSpec,
            AdaptiveTrackingEngine.traumaGroundedSpec,
            AdaptiveTrackingEngine.focusFlowSpec,
            AdaptiveTrackingEngine.sensoryLoadSpec,
            AdaptiveTrackingEngine.emotionWaveSpec,
            AdaptiveTrackingEngine.bodyPresenceSpec,
            AdaptiveTrackingEngine.urgeWaveSpec,
            AdaptiveTrackingEngine.routineAnchorSpec,
            AdaptiveTrackingEngine.daySparkSpec,
            AdaptiveTrackingEngine.panicEpisodesSpec,
            AdaptiveTrackingEngine.nightmaresSpec,
            AdaptiveTrackingEngine.medicationTakenSpec,
          ];
          for (final spec in allSpecs) {
            final title = spec.localizedTitle(s);
            expect(emojiRegex.hasMatch(title), isFalse);
            expect(
              _wordCount(title),
              lessThanOrEqualTo(10),
              reason: '$lang metric title too long (${spec.kind}): "$title"',
            );
            for (final opt in spec.options) {
              final optLabel = opt.localized(s);
              expect(emojiRegex.hasMatch(optLabel), isFalse);
              expect(
                _wordCount(optLabel),
                lessThanOrEqualTo(4),
                reason: '$lang option too long (${opt.key}): "$optLabel"',
              );
            }
          }
        }
      },
    );

    test(
      'TextScaleTierController persists 1.0x / 1.15x / 1.30x tiers and syncs DisplayComfortController',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        expect(container.read(textScaleTierProvider), TextScaleTier.normal);
        expect(container.read(displayComfortProvider), isFalse);

        await container
            .read(textScaleTierProvider.notifier)
            .setTier(TextScaleTier.extraLarge);
        expect(container.read(textScaleTierProvider), TextScaleTier.extraLarge);
        expect(container.read(displayComfortProvider), isTrue);

        final reloaded = await TextScaleTierController.loadInitial();
        expect(reloaded, TextScaleTier.extraLarge);

        await container.read(displayComfortProvider.notifier).setComfortMode(false);
        expect(container.read(textScaleTierProvider), TextScaleTier.normal);
        expect(container.read(displayComfortProvider), isFalse);
      },
    );

    testWidgets(
      'Onboarding Step 1 & Settings expose 3-tier Text Size (Normal / Large / Biggest) and scale app to 1.30x without overflow',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MindForensicsApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Biggest via SettingsScreen -> scales app text to 13.0 for base 10.0
        await container
            .read(textScaleTierProvider.notifier)
            .setTier(TextScaleTier.extraLarge);
        await tester.pumpAndSettle();
        final scaledBiggest = MediaQuery.textScalerOf(
          tester.element(find.byType(Navigator).first),
        ).scale(10.0);
        expect(scaledBiggest, closeTo(13.0, 0.05));

        // Verify SettingsScreen renders settings-text-size-segmented cleanly
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: buildMindTheme(Brightness.light),
              home: const SettingsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('settings-text-size-segmented')),
          findsOneWidget,
        );

        // Verify Onboarding Step 1 Biggest toggle works in 320px AR RTL cleanly
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: buildMindTheme(Brightness.light, isArabic: true),
              home: const OnboardingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final biggestBtn = find.byKey(
          const ValueKey('onboarding-biggest-text-toggle'),
        );
        await tester.ensureVisible(biggestBtn);
        await tester.tap(biggestBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('onboarding-text-size-preview')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
