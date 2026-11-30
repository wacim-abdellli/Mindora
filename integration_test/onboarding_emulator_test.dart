import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/router/app_router.dart';
import 'package:mind_forensics/core/safety/support_button.dart';
import 'package:mind_forensics/features/auth/domain/auth_user.dart';
import 'package:mind_forensics/features/auth/presentation/auth_screen.dart';
import 'package:mind_forensics/features/home/presentation/home_screen.dart';
import 'package:mind_forensics/features/insights/presentation/insights_screen.dart';
import 'package:mind_forensics/features/track/presentation/track_screen.dart';
import 'package:mind_forensics/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final demoUserJson = AuthUser(
    id: 'emu_user_1',
    codename: 'Nour',
    authType: AuthType.anonymous,
    createdAt: DateTime(2026, 11, 1),
  ).toJson();

  group('End-to-End 5-Step Options-First Onboarding & Navigation Scenarios', () {
    testWidgets('Scenario 0: Unauthenticated boot routes safely to AuthScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      AppRouter.enableFirstLaunchGating = true;
      AppRouter.router.go(AppRouter.home);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: const MindForensicsApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('auth-login-submit-btn')), findsOneWidget);
    });

    testWidgets(
        'Scenario 1: Complete 5-step onboarding, handoff to Home, and bottom tab navigation',
        (tester) async {
      const en = AppStrings('en');
      const ar = AppStrings('ar');
      SharedPreferences.setMockInitialValues({
        'mf_auth_current_user': demoUserJson,
        'mf_signed_out': false,
        'mf_onboarding_completed': false,
      });
      AppRouter.enableFirstLaunchGating = true;
      AppRouter.router.go(AppRouter.onboarding);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: const MindForensicsApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1: Welcome + Live EN / AR switch + calm SupportButton shield
      expect(find.byKey(const ValueKey('onboarding_step_0')), findsOneWidget);
      expect(find.byType(SupportButton), findsOneWidget);
      expect(find.text('Crisis Support'), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('onboarding-lang-ar')));
      await tester.pumpAndSettle();
      expect(find.text(ar.onboardingStartBtn), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('onboarding-lang-en')));
      await tester.pumpAndSettle();
      expect(find.text(en.onboardingStartBtn), findsOneWidget);

      // Step 1 -> Step 2 (Age & safety + Under-18 safeguard)
      await tester.tap(find.text(en.onboardingStartBtn));
      await tester.pumpAndSettle();
      expect(find.text(en.stepProgressOf(2, 5)), findsOneWidget);

      await tester.tap(find.text(en.ageUnder18));
      await tester.pumpAndSettle();
      expect(find.text(en.minorSupportNotice), findsOneWidget);

      await tester.tap(find.text('25-44'));
      await tester.pumpAndSettle();
      expect(find.text(en.minorSupportNotice), findsNothing);
      await tester.tap(find.text(en.continueBtn));
      await tester.pumpAndSettle();

      // Step 3: Goals (options-first, zero mandatory typing)
      expect(find.text(en.stepProgressOf(3, 5)), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding-goal-calm_stress')),
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding-goal-track_mood_sleep')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.continueBtn));
      await tester.pumpAndSettle();

      // Step 4: Care context + Daily focus areas
      expect(find.text(en.stepProgressOf(4, 5)), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey<String>('onboarding-care-regular_doctor')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.continueBtn));
      await tester.pumpAndSettle();

      // Step 5: Tailored summary + first daily check-in -> Save & Enter App
      expect(find.text(en.stepProgressOf(5, 5)), findsOneWidget);
      await tester.tap(find.text(en.plainMoodLabel('anxious')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.saveAndEnterBtn));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);

      // Navigate across My days & Patterns bottom tabs
      await tester.tap(find.text(en.navMyDays));
      await tester.pumpAndSettle();
      expect(find.byType(TrackScreen), findsOneWidget);

      await tester.tap(find.text(en.navPatterns));
      await tester.pumpAndSettle();
      expect(find.byType(InsightsScreen), findsOneWidget);

      // Open one-tap SupportModalSheet from shield badge
      await tester.tap(find.byType(SupportButton));
      await tester.pumpAndSettle();
      expect(find.byType(SupportModalSheet), findsOneWidget);
      expect(find.textContaining('80 10 50 50'), findsOneWidget);
    });

    testWidgets('Scenario 2: Skip optional onboarding steps without forced check-in',
        (tester) async {
      const en = AppStrings('en');
      SharedPreferences.setMockInitialValues({
        'mf_auth_current_user': demoUserJson,
        'mf_signed_out': false,
        'mf_onboarding_completed': false,
      });
      AppRouter.enableFirstLaunchGating = true;
      AppRouter.router.go(AppRouter.onboarding);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: const MindForensicsApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(en.onboardingStartBtn));
      await tester.pumpAndSettle();
      expect(find.text(en.stepProgressOf(2, 5)), findsOneWidget);

      await tester.tap(find.text(en.skipBtn));
      await tester.pumpAndSettle();
      expect(find.text(en.stepProgressOf(3, 5)), findsOneWidget);

      await tester.tap(find.text(en.skipBtn));
      await tester.pumpAndSettle();
      expect(find.text(en.stepProgressOf(4, 5)), findsOneWidget);

      await tester.tap(find.text(en.skipBtn));
      await tester.pumpAndSettle();
      expect(find.text(en.stepProgressOf(5, 5)), findsOneWidget);

      await tester.tap(find.text(en.skipBtn));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('Scenario 3: Returning user lands directly on HomeScreen',
        (tester) async {
      const en = AppStrings('en');
      SharedPreferences.setMockInitialValues({
        'mf_auth_current_user': demoUserJson,
        'mf_signed_out': false,
        'mf_onboarding_completed': true,
      });
      AppRouter.enableFirstLaunchGating = true;
      AppRouter.router.go(AppRouter.home);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          child: const MindForensicsApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text(en.onboardingStartBtn), findsNothing);
    });
  });
}
