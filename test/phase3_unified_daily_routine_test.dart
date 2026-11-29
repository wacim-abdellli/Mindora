import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/app/theme/mind_tokens.dart';
import 'package:mind_forensics/core/widgets/mind_pressable.dart';
import 'package:mind_forensics/features/home/presentation/home_screen.dart';
import 'package:mind_forensics/features/home/presentation/widgets/daily_routine_card.dart';
import 'package:mind_forensics/features/home/presentation/widgets/home_clinical_pulse_card.dart';
import 'package:mind_forensics/features/mind_trace/controllers/mind_trace_controller.dart';
import 'package:mind_forensics/features/onboarding/domain/app_personalization_engine.dart';
import 'package:mind_forensics/features/profile/controllers/profile_controller.dart';
import 'package:mind_forensics/features/profile/domain/care_intensity_tier.dart';
import 'package:mind_forensics/features/profile/domain/clinical_condition_catalog.dart';
import 'package:mind_forensics/features/profile/domain/psychological_profile_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'mf_onboarding_completed': true});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Phase 3 — Unified One-Job Apple iOS Daily Routine', () {
    testWidgets(
      'HomeScreen replaces competing cards with single DailyRoutineCard wizard advancing Mood -> Sleep -> Energy -> Routine -> Done',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await container.read(profileControllerProvider.future);
        await container.read(profileControllerProvider.notifier).saveFullProfile(
              PsychologicalProfileModel(
                preferredName: 'Amine',
                selectedTrackIds: [ClinicalTrack.bipolarCycling.id],
                careIntensity: CareIntensityTier.steady,
                trackMedicationCheck: false,
                updatedAt: DateTime(2026, 6, 1),
              ),
            );

        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: buildMindTheme(Brightness.light),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Only ONE daily card on Today (no separate HomeClinicalPulseCard)
        expect(find.byType(DailyRoutineCard), findsOneWidget);
        expect(find.byType(HomeClinicalPulseCard), findsNothing);

        // Step 0: Pick mood & strength -> persists immediately and opens Step 1 (Sleep)
        await tester.tap(find.byKey(const ValueKey('today-mood-good')));
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        await tester.tap(find.text(en.strengthMedium));
        await tester.pumpAndSettle();

        expect(container.read(todayTraceProvider)?.overallMood, 'good');
        expect(find.byKey(const ValueKey('pulse-sleep-7to8')), findsOneWidget);

        // Option tiles meet >= 56dp height requirement
        final sleepRender = tester.getSize(
          find.byKey(const ValueKey('pulse-sleep-7to8')),
        );
        expect(sleepRender.height, greaterThanOrEqualTo(56.0));

        // Tap Sleep -> auto-advances to Step 2 (Motor Energy)
        await tester.tap(find.byKey(const ValueKey('pulse-sleep-7to8')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pulse-energy-steady')), findsOneWidget);

        // Test Back & Skip flow cleanly without losing Sleep
        await tester.tap(find.byKey(const ValueKey('routine-back-btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pulse-sleep-7to8')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('routine-skip-btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('pulse-energy-steady')));
        await tester.pumpAndSettle();

        // Final step (Routine) -> Finish/Skip lands cleanly on Done summary
        await tester.tap(find.byKey(const ValueKey('routine-skip-btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('routine-done-summary')),
          findsOneWidget,
        );
        final saved = container.read(todayTraceProvider);
        expect(saved?.overallMood, 'good');
        expect(saved?.sleepHours, 7.5);
        expect(saved?.energyLevel, 7);

        // Wait out toast timer
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'DailyRoutineCard step screens pass 320x640 Arabic RTL at 2.0x text scaling without overflow',
      (tester) async {
        final profile = PsychologicalProfileModel(
          preferredName: 'سلمى',
          selectedTrackIds: [ClinicalTrack.anxietyPanic.id],
          careIntensity: CareIntensityTier.watchful,
          trackMedicationCheck: true,
          updatedAt: DateTime(2026, 6, 1),
        );
        const ar = AppStrings('ar');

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
              theme: buildMindTheme(Brightness.dark, isArabic: true),
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(
                  ctx,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: DailyRoutineCard(
                    tokens: MindTokens.dark,
                    strings: ar,
                    isDark: true,
                    plan: AppPersonalizationEngine.resolve(profile),
                    profile: profile,
                    todayTrace: null,
                    traces: const [],
                    todayTraces: const [],
                    isClinicAccount: false,
                    loggedDaysThisWeek: 2,
                    todayNoteController: TextEditingController(),
                    overrideHour: 20,
                    onSaveMood: (
                      moodKey,
                      intensity, {
                      createNew = false,
                      note,
                      isPrivate = false,
                    }) async {},
                    onUpdateTrace: (_) async {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Jump straight to question step and verify Arabic RTL option tiles don't overflow
        final jumpBtn = find.byKey(
          const ValueKey('routine-jump-to-questions-btn'),
        );
        await tester.ensureVisible(jumpBtn);
        await tester.pumpAndSettle();
        await tester.tap(jumpBtn);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pulse-stress-calm')), findsOneWidget);
        expect(find.byType(MindPressable), findsAtLeastNWidgets(2));
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(
          find.byKey(const ValueKey('pulse-stress-calm')),
        );
        await tester.tap(find.byKey(const ValueKey('pulse-stress-calm')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pulse-panic-none')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
