import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/theme/display_comfort_controller.dart';
import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/core/safety/support_button.dart';
import 'package:mind_forensics/features/clinic_sync/controllers/clinic_sync_providers.dart';
import 'package:mind_forensics/features/clinician/presentation/widgets/create_patient_account_sheet.dart';
import 'package:mind_forensics/features/home/presentation/home_screen.dart';
import 'package:mind_forensics/features/home/presentation/widgets/home_organic_exercise_art.dart';
import 'package:mind_forensics/features/home/presentation/widgets/home_weekly_rhythm_card.dart';
import 'package:mind_forensics/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mind_forensics/features/profile/controllers/profile_controller.dart';
import 'package:mind_forensics/features/profile/domain/care_intensity_tier.dart';
import 'package:mind_forensics/features/profile/domain/clinical_condition_catalog.dart';
import 'package:mind_forensics/features/profile/domain/psychological_profile_model.dart';
import 'package:mind_forensics/features/settings/presentation/settings_screen.dart';
import 'package:mind_forensics/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _vqaOutDir = String.fromEnvironment('VQA_OUT_DIR');

Future<void> _loadFontsIfVqa() async {
  if (_vqaOutDir.isEmpty) return;
  try {
    final fontPaths = <String, String>{
      'Inter': 'C:/Windows/Fonts/segoeui.ttf',
      'Noto Sans Arabic': 'C:/Windows/Fonts/tahoma.ttf',
      'MaterialIcons': 'assets/fonts/MaterialIcons-Regular.otf',
    };
    for (final entry in fontPaths.entries) {
      final f = File(entry.value);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        final loader = FontLoader(entry.key)
          ..addFont(Future.value(ByteData.view(bytes.buffer)));
        await loader.load();
      }
    }
  } catch (_) {}
}

Future<void> _captureShot(
  WidgetTester tester,
  GlobalKey key,
  String name,
) async {
  if (_vqaOutDir.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    final dir = Directory(_vqaOutDir);
    if (!dir.existsSync()) dir.createSync(recursive: true);
    await File('$_vqaOutDir/$name').writeAsBytes(data.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFontsIfVqa();
  });

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({
      'mf_onboarding_completed': true,
      'mf_auth_current_user':
          '{"id":"pat_simple","codename":"Amel","authType":"clinicPin","clinicId":"cln_1","doctorId":"doc_1","createdAt":"2026-01-01T00:00:00.000"}',
    });
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Phase 5 — Dual-Density Apple Simple Mode', () {
    test(
      'SimpleModeController persists cleanly and Doctor simpleModeEnabled syncs to Patient Simple Mode',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        expect(container.read(simpleModeProvider), isFalse);
        await container.read(simpleModeProvider.notifier).setSimpleMode(true);
        expect(container.read(simpleModeProvider), isTrue);
        expect(await SimpleModeController.loadInitial(), isTrue);

        await container.read(simpleModeProvider.notifier).setSimpleMode(false);
        expect(await SimpleModeController.loadInitial(), isFalse);

        // Doctor creates account with Simple Mode ON -> applies on patient login
        final authRepo = container.read(clinicAuthRepositoryProvider);
        final prov = await authRepo.createPatientAccount(
          doctorId: 'doc_salma',
          clinicId: 'cln_1',
          doctorName: 'Dr. Salma',
          clinicName: 'Cabinet Tunis',
          displayName: 'Khadija B.',
          loginIdentifier: '22001122',
          ageRange: '65+',
          preferredLanguage: 'ar',
          simpleModeEnabled: true,
        );
        await container
            .read(clinicAutoSyncCoordinatorProvider)
            .applyProvisionedPreferences(prov.account);
        expect(container.read(simpleModeProvider), isTrue);
      },
    );

    testWidgets(
      'Simple Mode ON switches dock to 3 tabs (Today, My days, Me), enlarges tiles >= 64dp, hides secondary clutter, and surfaces Crisis Help',
      (tester) async {
        final container = ProviderContainer(
          overrides: [initialSimpleModeProvider.overrideWithValue(true)],
        );
        addTearDown(container.dispose);

        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MindForensicsApp(),
          ),
        );
        await tester.pumpAndSettle();

        await container.read(profileControllerProvider.notifier).saveFullProfile(
              PsychologicalProfileModel(
                preferredName: 'Amel',
                ageRange: '65+',
                selectedTrackIds: [ClinicalTrack.bipolarCycling.id],
                careIntensity: CareIntensityTier.steady,
                simpleModeEnabled: true,
                updatedAt: DateTime(2026, 6, 1),
              ),
            );
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        // Simplified 3-tab bottom bar (hides Talk & Patterns)
        expect(find.text(en.navToday), findsOneWidget);
        expect(find.text(en.navMyDays), findsOneWidget);
        expect(find.text(en.navMe), findsOneWidget);
        expect(find.text(en.navTalk), findsNothing);
        expect(find.text(en.navPatterns), findsNothing);

        // Hides secondary Weekly Rhythm & Breather card on Home
        expect(find.byType(HomeWeeklyRhythmCard), findsNothing);
        expect(find.byType(HomeOrganicExerciseArt), findsNothing);

        // Prominent Crisis button >= 56dp opens Help sheet cleanly
        final crisisBtn = find.byKey(const ValueKey('home-simple-crisis-btn'));
        expect(crisisBtn, findsOneWidget);
        expect(tester.getSize(crisisBtn).height, greaterThanOrEqualTo(56.0));
        await tester.ensureVisible(crisisBtn);
        await tester.tap(crisisBtn);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(SupportModalSheet), findsOneWidget);
        Navigator.of(tester.element(find.byType(SupportModalSheet))).pop();
        await tester.pump(const Duration(milliseconds: 500));

        // Step into metric question -> option tile >= 64dp height
        final jumpBtn = find.byKey(
          const ValueKey('routine-jump-to-questions-btn'),
        );
        await tester.ensureVisible(jumpBtn);
        await tester.tap(jumpBtn);
        await tester.pumpAndSettle();

        final sleepOption = find.byKey(const ValueKey('pulse-sleep-7to8'));
        expect(sleepOption, findsOneWidget);
        expect(tester.getSize(sleepOption).height, greaterThanOrEqualTo(64.0));

        if (_vqaOutDir.isNotEmpty) {
          final key = GlobalKey();
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: RepaintBoundary(
                key: key,
                child: const MindForensicsApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final jBtn = find.byKey(
            const ValueKey('routine-jump-to-questions-btn'),
          );
          if (jBtn.evaluate().isNotEmpty) {
            await tester.ensureVisible(jBtn);
            await tester.tap(jBtn);
            await tester.pumpAndSettle();
          }
          await _captureShot(tester, key, '05_simple_mode_today_en.png');
        }
      },
    );

    testWidgets(
      'SettingsScreen auto-suggests Simple Mode for closerCare/65+ users, turns it on in 1 tap, and passes 320px AR RTL 1.35x',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        // Wait for auth hydration cleanly via pump before updating profile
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

        await container.read(profileControllerProvider.notifier).saveFullProfile(
              PsychologicalProfileModel(
                preferredName: 'Moncef',
                ageRange: '65+',
                careIntensity: CareIntensityTier.closerCare,
                updatedAt: DateTime(2026, 6, 1),
              ),
            );
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        expect(find.text(en.simpleModeSuggestionLabel), findsOneWidget);
        final a11yRow = find.byKey(
          const ValueKey<String>('settings-accessibility-row'),
        );
        await tester.ensureVisible(a11yRow);
        await tester.tap(a11yRow);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('settings-simple-mode-suggestion')),
          findsOneWidget,
        );
        if (_vqaOutDir.isNotEmpty) {
          final skey = GlobalKey();
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: buildMindTheme(Brightness.dark),
                home: RepaintBoundary(
                  key: skey,
                  child: const SettingsScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await _captureShot(tester, skey, '06_settings_simple_dark.png');

          final dkey = GlobalKey();
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: buildMindTheme(Brightness.light),
                home: RepaintBoundary(
                  key: dkey,
                  child: const Scaffold(body: CreatePatientAccountSheet()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final optSetup = find.byKey(
            const ValueKey('admin-create-optional-setup-btn'),
          );
          await tester.tap(optSetup);
          await tester.pumpAndSettle();
          await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -450));
          await tester.pumpAndSettle();
          await _captureShot(tester, dkey, '08_doctor_care_level_sheet.png');

          final okey = GlobalKey();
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
                home: RepaintBoundary(
                  key: okey,
                  child: const OnboardingScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await _captureShot(tester, okey, '07_onboarding_3tier_ar.png');

          // Restore Light SettingsScreen for the remaining assertions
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
        }
        if (find.text(en.turnOnSimpleModeBtn).evaluate().isEmpty) {
          final a11yRow = find.byKey(
            const ValueKey<String>('settings-accessibility-row'),
          );
          await tester.ensureVisible(a11yRow);
          await tester.tap(a11yRow);
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(find.text(en.turnOnSimpleModeBtn));
        await tester.tap(find.text(en.turnOnSimpleModeBtn));
        await tester.pumpAndSettle();

        expect(container.read(simpleModeProvider), isTrue);
        expect(
          find.byKey(const ValueKey('settings-simple-mode-suggestion')),
          findsNothing,
        );

        // 320px AR RTL 1.35x zero-overflow check for HomeScreen in Simple Mode
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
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
                ).copyWith(textScaler: const TextScaler.linear(1.35)),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
