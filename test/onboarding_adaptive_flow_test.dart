import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/localization/locale_controller.dart';
import 'package:mind_forensics/app/router/app_router.dart';
import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/core/widgets/mind_pressable.dart';
import 'package:mind_forensics/core/widgets/mood_face.dart';
import 'package:mind_forensics/features/auth/controllers/auth_controller.dart';
import 'package:mind_forensics/features/home/presentation/home_screen.dart';
import 'package:mind_forensics/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mind_forensics/features/profile/controllers/profile_controller.dart';
import 'package:mind_forensics/features/profile/domain/condition_type.dart';
import 'package:mind_forensics/features/profile/domain/diagnostic_status.dart';
import 'package:mind_forensics/features/profile/domain/psychological_profile_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget createLocalizedTestApp({
  required Widget child,
  ProviderContainer? container,
}) {
  final Widget app = Consumer(
    builder: (context, ref, _) {
      final locale = ref.watch(localeControllerProvider);
      return MaterialApp(
        theme: buildMindTheme(Brightness.light),
        locale: locale,
        supportedLocales: const [
          Locale('en'),
          Locale('fr'),
          Locale('ar'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      );
    },
  );

  if (container != null) {
    return UncontrolledProviderScope(container: container, child: app);
  }
  return ProviderScope(child: app);
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Phase 10: Sub-25s 3-Step Onboarding & Zero-Blank-Screen Handoff', () {
    test(
      '1. PsychologicalProfileModel serialization preserves all onboarding fields',
      () {
        final now = DateTime.now();
        final profile = PsychologicalProfileModel(
          userId: 'test_user_onboarding',
          preferredName: 'Atlas',
          ageRange: 'under_18',
          biologicalSex: 'female',
          mentalHealthBackground: 'diagnosed',
          conditions: const [
            UserConditionEntry(
              condition: ConditionType.generalizedAnxiety,
              status: DiagnosticStatus.professionallyDiagnosed,
            ),
            UserConditionEntry(
              condition: ConditionType.adhd,
              status: DiagnosticStatus.selfIdentifiedExploring,
            ),
          ],
          selectedSymptoms: const [
            'sym_persistent_heaviness',
            'sym_constant_apprehension',
          ],
          selectedGoals: const [
            'Ease stress & anxiety',
            'Understand mood patterns',
          ],
          customGoal: 'Learn emotional regulation during exams',
          personalGoals:
              'Ease stress & anxiety, Understand mood patterns, Learn emotional regulation during exams',
          professionalSupport: 'therapist',
          communicationPreference: 'analytical_reflective',
          shareWithAiCompanion: true,
          allowAiPersonalization: true,
          onboardingStep: 3,
          updatedAt: now,
        );

        final roundtrip = PsychologicalProfileModel.fromJson(profile.toJson());
        expect(roundtrip.userId, 'test_user_onboarding');
        expect(roundtrip.preferredName, 'Atlas');
        expect(roundtrip.ageRange, 'under_18');
        expect(roundtrip.isMinor, isTrue);
        expect(roundtrip.conditions.length, 2);
        expect(roundtrip.onboardingStep, 3);
      },
    );

    test('2. isMinor correctly flags minors and adults', () {
      expect(
        PsychologicalProfileModel(
          ageRange: 'under_18',
          updatedAt: DateTime.now(),
        ).isMinor,
        isTrue,
      );
      expect(
        PsychologicalProfileModel(
          ageRange: '<18',
          updatedAt: DateTime.now(),
        ).isMinor,
        isTrue,
      );
      expect(
        PsychologicalProfileModel(
          ageRange: '25-44',
          updatedAt: DateTime.now(),
        ).isMinor,
        isFalse,
      );
    });

    testWidgets(
      '3. Single-screen Welcome renders EN/FR/AR language picker cleanly without Theme/Text clutter & supports live RTL',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          createLocalizedTestApp(child: const OnboardingScreen()),
        );
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        const fr = AppStrings('fr');
        const ar = AppStrings('ar');

        expect(find.byType(MoodFace), findsOneWidget);
        expect(find.text('Mindora'), findsOneWidget);
        expect(find.text(en.onboardingWelcomeBody), findsOneWidget);
        expect(find.text(en.onboardingPrivacyPromise), findsOneWidget);
        expect(find.text(en.themeNight), findsNothing);
        // Zero duplicate top short-code bar alongside full language chips
        expect(find.text('EN'), findsNothing);
        expect(find.text(AppLanguage.english.displayName), findsOneWidget);
        expect(find.text(AppLanguage.french.displayName), findsOneWidget);
        expect(find.text(AppLanguage.arabic.displayName), findsOneWidget);
        expect(find.text(en.onboardingStartBtn), findsOneWidget);
        expect(find.text(en.signInTab), findsOneWidget);

        // Verify >= 56dp Start CTA height
        final startPressable = find.descendant(
          of: find.byKey(const ValueKey<String>('onboarding-start-btn')),
          matching: find.byType(MindPressable),
        );
        expect(tester.getSize(startPressable).height, greaterThanOrEqualTo(56));

        // Switch live to French
        await tester.tap(find.text(AppLanguage.french.displayName));
        await tester.pumpAndSettle();
        expect(find.text(fr.onboardingWelcomeBody), findsOneWidget);
        expect(find.text(fr.onboardingStartBtn), findsOneWidget);

        // Switch live to Arabic (RTL)
        await tester.tap(find.text(AppLanguage.arabic.displayName));
        await tester.pumpAndSettle();
        expect(find.text(ar.onboardingWelcomeBody), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text(ar.onboardingWelcomeBody))),
          TextDirection.rtl,
        );
      },
    );

    testWidgets(
      '4. Tapping Start completes onboarding in 1 tap and routes straight to HomeScreen (zero role gate)',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer();
        addTearDown(container.dispose);

        final testRouter = GoRouter(
          initialLocation: AppRouter.onboarding,
          routes: [
            GoRoute(
              path: AppRouter.onboarding,
              builder: (context, state) => const OnboardingScreen(),
            ),
            GoRoute(
              path: AppRouter.home,
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        );
        addTearDown(testRouter.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: buildMindTheme(Brightness.light),
              routerConfig: testRouter,
            ),
          ),
        );
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        await tester.tap(find.text(en.onboardingStartBtn));
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(
          container.read(authControllerProvider).hasCompletedOnboarding,
          isTrue,
        );
        expect(
          container.read(profileControllerProvider).value?.userRole,
          'patient',
        );
      },
    );

    testWidgets(
      '5. Tapping Sign in routes cleanly to /auth & 320px 2.0x AR RTL renders zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer();
        addTearDown(container.dispose);
        await container
            .read(localeControllerProvider.notifier)
            .setLanguage(AppLanguage.arabic);

        final testRouter = GoRouter(
          initialLocation: AppRouter.onboarding,
          routes: [
            GoRoute(
              path: AppRouter.onboarding,
              builder: (context, state) => const OnboardingScreen(),
            ),
            GoRoute(
              path: AppRouter.auth,
              builder: (context, state) =>
                  const Scaffold(body: Center(child: Text('AUTH_ROUTE_OK'))),
            ),
          ],
        );
        addTearDown(testRouter.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              locale: const Locale('ar'),
              supportedLocales: const [
                Locale('en'),
                Locale('fr'),
                Locale('ar'),
              ],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: buildMindTheme(Brightness.dark, isArabic: true),
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
                child: child!,
              ),
              routerConfig: testRouter,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        const ar = AppStrings('ar');
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('onboarding-sign-in-btn')),
        );
        await tester.tap(find.text(ar.signInTab));
        await tester.pumpAndSettle();
        expect(find.text('AUTH_ROUTE_OK'), findsOneWidget);
      },
    );
  });
}
