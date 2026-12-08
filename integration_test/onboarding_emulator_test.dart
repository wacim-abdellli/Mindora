import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mind_forensics/app/config/app_edition.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/router/app_router.dart';
import 'package:mind_forensics/core/safety/support_button.dart';
import 'package:mind_forensics/features/auth/domain/auth_user.dart';
import 'package:mind_forensics/features/auth/presentation/auth_screen.dart';
import 'package:mind_forensics/features/clinician/data/clinician_auth_service.dart';
import 'package:mind_forensics/features/clinician/presentation/clinician_shell_screen.dart';
import 'package:mind_forensics/features/home/presentation/home_screen.dart';
import 'package:mind_forensics/features/insights/presentation/insights_screen.dart';
import 'package:mind_forensics/features/settings/presentation/settings_screen.dart';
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

  tearDown(() {
    AppEditionConfig.configureForTesting(null);
    ClinicianAuthService.resetHydrationForTesting();
    AppRouter.enableFirstLaunchGating = true;
  });

  group('Mindora End-to-End Minimalist Patient & Clinician Scenarios', () {
    testWidgets('Scenario 0: Unauthenticated boot routes safely to AuthScreen', (
      tester,
    ) async {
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
      expect(
        find.byKey(const ValueKey<String>('auth-login-submit-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('auth-scan-qr-btn')),
        findsOneWidget,
      );
    });

    testWidgets(
      'Scenario 1: Single-screen Welcome -> 2-tap Today check-in -> Tabs -> Crisis Help',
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

        // Single-screen Welcome + live EN / AR switch
        expect(find.byKey(const ValueKey('onboarding_step_0')), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('onboarding-sign-in-btn')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey<String>('onboarding-lang-ar')));
        await tester.pumpAndSettle();
        expect(find.text(ar.onboardingStartBtn), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('onboarding-lang-en')));
        await tester.pumpAndSettle();
        expect(find.text(en.onboardingStartBtn), findsOneWidget);

        // Tap Start -> Today HomeScreen
        await tester.tap(
          find.byKey(const ValueKey<String>('onboarding-start-btn')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HomeScreen), findsOneWidget);

        // Complete 2-tap options-first check-in (Mood + A little/Medium/A lot)
        await tester.tap(find.byKey(const ValueKey<String>('today-mood-anxious')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('strength-medium')));
        await tester.pumpAndSettle();

        // Navigate across My days, Patterns, and Me (+ Accessibility sheet)
        await tester.tap(find.text(en.navMyDays));
        await tester.pumpAndSettle();
        expect(find.byType(TrackScreen), findsOneWidget);

        await tester.tap(find.text(en.navPatterns));
        await tester.pumpAndSettle();
        expect(find.byType(InsightsScreen), findsOneWidget);

        await tester.tap(find.text(en.navMe));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('settings-accessibility-row')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('settings-accessibility-row')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('settings-comfort-mode-switch')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('settings-simple-mode-switch')),
          findsOneWidget,
        );

        // Dismiss sheet cleanly and verify Today crisis helpline utility link
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.navToday));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('emergency-help-link')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('emergency-help-link')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SupportModalSheet), findsOneWidget);
        expect(find.textContaining('80 10 50 50'), findsOneWidget);
      },
    );

    testWidgets('Scenario 2: Returning user lands directly on HomeScreen', (
      tester,
    ) async {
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

    testWidgets(
      'Scenario 3: Clinician Edition creates patient in 3 fields with single-screen QR handover',
      (tester) async {
        const en = AppStrings('en');
        SharedPreferences.setMockInitialValues({
          'mf_clinician_pin_hash_v1': 'seeded_pin_hash',
          'mf_clinician_session_unlocked_v1': true,
        });
        AppEditionConfig.configureForTesting(MindoraEdition.clinician);
        ClinicianAuthService.setUnlockedForTesting(true);
        AppRouter.enableFirstLaunchGating = true;
        AppRouter.router.go(AppRouter.clinician);

        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            child: const MindForensicsApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ClinicianShellScreen), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey<String>('clinician-add-patient-btn')),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('admin-create-name-field')),
          'Yasmine E2E',
        );
        await tester.enterText(
          find.byKey(const ValueKey('admin-create-identifier-field')),
          'yasmine.e2e',
        );
        await tester.tap(find.byKey(const ValueKey('admin-create-submit-btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('admin-handover-pin-text')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('admin-print-welcome-card-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('admin-copy-pin-btn')),
          findsOneWidget,
        );
        await tester.tap(find.text(en.doneBtn));
        await tester.pumpAndSettle();
        expect(find.byType(ClinicianShellScreen), findsOneWidget);
      },
    );
  });
}
