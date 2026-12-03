import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/core/security/secure_key_manager.dart';
import 'package:mind_forensics/features/auth/domain/auth_user.dart';
import 'package:mind_forensics/features/clinic_sync/controllers/clinic_sync_providers.dart';
import 'package:mind_forensics/features/clinic_sync/domain/clinic_account_models.dart';
import 'package:mind_forensics/features/clinician/controllers/clinician_providers.dart';
import 'package:mind_forensics/features/clinician/data/clinician_sync_service.dart';
import 'package:mind_forensics/features/clinician/domain/clinician_models.dart';
import 'package:mind_forensics/features/clinician/domain/post_visit_focus_model.dart';
import 'package:mind_forensics/features/clinician/presentation/clinician_patient_detail_screen.dart';
import 'package:mind_forensics/features/clinician/presentation/widgets/create_patient_account_sheet.dart';
import 'package:mind_forensics/features/mind_trace/domain/adaptive_tracking_engine.dart';
import 'package:mind_forensics/features/mind_trace/domain/mind_trace_model.dart';
import 'package:mind_forensics/features/onboarding/domain/app_personalization_engine.dart';
import 'package:mind_forensics/features/profile/data/local_profile_repository.dart';
import 'package:mind_forensics/features/profile/domain/care_intensity_tier.dart';
import 'package:mind_forensics/features/profile/domain/clinical_condition_catalog.dart';
import 'package:mind_forensics/features/profile/domain/psychological_profile_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'mf_onboarding_completed': true});
  });

  group('Phase 2 — Illness x Care-Intensity Tracking Engine', () {
    test(
      'All 12 ClinicalTracks x 3 CareIntensityTiers produce valid AM/PM rituals within strict item caps',
      () {
        final loggedSleepTrace = MindTraceModel(
          id: 'tr_sleep',
          date: DateTime(2026, 5, 10, 20),
          sleepHours: 7.5,
          createdAt: DateTime(2026, 5, 10, 8),
          updatedAt: DateTime(2026, 5, 10, 8),
        );

        for (final track in ClinicalTrack.values) {
          for (final tier in CareIntensityTier.values) {
            final profile = PsychologicalProfileModel(
              selectedTrackIds: [track.id],
              careIntensity: tier,
              updatedAt: DateTime(2026, 5, 10),
            );
            final plan = AppPersonalizationEngine.resolve(profile);

            final amSpecs = AdaptiveTrackingEngine.buildDailyRitual(
              profile: profile,
              plan: plan,
              todayTrace: null,
              hour: 9,
            );
            final pmSpecs = AdaptiveTrackingEngine.buildDailyRitual(
              profile: profile,
              plan: plan,
              todayTrace: loggedSleepTrace,
              hour: 20,
            );

            final expectedCap = tier == CareIntensityTier.watchful ? 4 : 3;
            expect(amSpecs, isNotEmpty, reason: '${track.id}/${tier.name} AM');
            expect(pmSpecs, isNotEmpty, reason: '${track.id}/${tier.name} PM');
            expect(amSpecs.length, lessThanOrEqualTo(expectedCap));
            expect(pmSpecs.length, lessThanOrEqualTo(expectedCap));
            expect(amSpecs.map((e) => e.kind).toSet().length, amSpecs.length);
            expect(pmSpecs.map((e) => e.kind).toSet().length, pmSpecs.length);

            if (tier == CareIntensityTier.closerCare) {
              expect(
                amSpecs.map((s) => s.kind),
                contains(AdaptiveMetricKind.sleepHours),
                reason: '${track.id} closerCare AM should check sleep',
              );
            }
          }
        }

        // Watchful surfaces panicEpisodes for anxietyPanic & nightmares for traumaStress
        final panicProfile = PsychologicalProfileModel(
          selectedTrackIds: [ClinicalTrack.anxietyPanic.id],
          careIntensity: CareIntensityTier.watchful,
          updatedAt: DateTime(2026, 5, 10),
        );
        final panicKinds = AdaptiveTrackingEngine.buildDailyRitual(
          profile: panicProfile,
          plan: AppPersonalizationEngine.resolve(panicProfile),
          todayTrace: null,
          hour: 20,
        ).map((s) => s.kind);
        expect(panicKinds, contains(AdaptiveMetricKind.panicEpisodes));

        final traumaProfile = PsychologicalProfileModel(
          selectedTrackIds: [ClinicalTrack.traumaStress.id],
          careIntensity: CareIntensityTier.watchful,
          updatedAt: DateTime(2026, 5, 10),
        );
        final traumaKinds = AdaptiveTrackingEngine.buildDailyRitual(
          profile: traumaProfile,
          plan: AppPersonalizationEngine.resolve(traumaProfile),
          todayTrace: null,
          hour: 9,
        ).map((s) => s.kind);
        expect(traumaKinds, contains(AdaptiveMetricKind.nightmares));

        // Closer care splits AM vs PM cleanly when sleep already logged
        final closerTraumaPm = AdaptiveTrackingEngine.buildDailyRitual(
          profile: traumaProfile.copyWith(
            careIntensity: CareIntensityTier.closerCare,
          ),
          plan: AppPersonalizationEngine.resolve(
            traumaProfile.copyWith(careIntensity: CareIntensityTier.closerCare),
          ),
          todayTrace: loggedSleepTrace,
          hour: 20,
        ).map((s) => s.kind);
        expect(closerTraumaPm, isNot(contains(AdaptiveMetricKind.sleepHours)));

        // Daily medication check guarantees medicationTaken without breaking cap <= 3
        final medCloserProfile = PsychologicalProfileModel(
          selectedTrackIds: [ClinicalTrack.bipolarCycling.id],
          careIntensity: CareIntensityTier.closerCare,
          trackMedicationCheck: true,
          updatedAt: DateTime(2026, 5, 10),
        );
        final medPmSpecs = AdaptiveTrackingEngine.buildDailyRitual(
          profile: medCloserProfile,
          plan: AppPersonalizationEngine.resolve(medCloserProfile),
          todayTrace: loggedSleepTrace,
          hour: 20,
        );
        expect(medPmSpecs.length, lessThanOrEqualTo(3));
        expect(
          medPmSpecs.map((s) => s.kind),
          contains(AdaptiveMetricKind.medicationTaken),
        );
      },
    );

    test(
      'New metric specs (panic, nightmares, medication) persist, clamp, translate cleanly, and respect Doctor consent scope',
      () {
        const stringsEn = AppStrings('en');
        const stringsFr = AppStrings('fr');
        const stringsAr = AppStrings('ar');

        var trace = MindTraceModel.createFresh(
          id: 'tr_p2',
          date: DateTime(2026, 5, 10, 20),
        );

        trace = AdaptiveTrackingEngine.applySelection(
          trace,
          AdaptiveMetricKind.panicEpisodes,
          AdaptiveTrackingEngine.panicEpisodesSpec.options[1], // 1 wave
          strings: stringsEn,
        );
        trace = AdaptiveTrackingEngine.applySelection(
          trace,
          AdaptiveMetricKind.nightmares,
          AdaptiveTrackingEngine.nightmaresSpec.options[2], // vivid
          strings: stringsEn,
        );
        trace = AdaptiveTrackingEngine.applySelection(
          trace,
          AdaptiveMetricKind.medicationTaken,
          AdaptiveTrackingEngine.medicationTakenSpec.options[0], // yes
          strings: stringsEn,
        );

        expect(trace.panicEpisodes, 1);
        expect(trace.nightmareLevel, 2);
        expect(trace.medicationTaken, 'yes');
        expect(
          AdaptiveTrackingEngine.isMetricCompleted(
            AdaptiveMetricKind.panicEpisodes,
            trace,
          ),
          isTrue,
        );
        expect(
          AdaptiveTrackingEngine.isOptionSelected(
            AdaptiveMetricKind.panicEpisodes,
            AdaptiveTrackingEngine.panicEpisodesSpec.options[1],
            trace,
          ),
          isTrue,
        );
        expect(
          AdaptiveTrackingEngine.isMetricCompleted(
            AdaptiveMetricKind.nightmares,
            trace,
          ),
          isTrue,
        );
        expect(
          AdaptiveTrackingEngine.isMetricCompleted(
            AdaptiveMetricKind.medicationTaken,
            trace,
          ),
          isTrue,
        );

        // Out-of-range clamping on deserialization
        final dirtyJson = trace.toJson()
          ..['panicEpisodes'] = 99
          ..['nightmareLevel'] = -3;
        final clamped = MindTraceModel.fromJson(dirtyJson);
        expect(clamped.panicEpisodes, 10);
        expect(clamped.nightmareLevel, 0);

        // Consent sanitization: keeps structured track keys even when personal notes are hidden
        const noNotesScope = ClinicalConsentScope(
          windowDays: 30,
          includeMoodMetrics: true,
          includeSleepEnergyAnxiety: true,
          includePersonalNotes: false,
        );
        final sanitized = noNotesScope.sanitizeTrace(
          trace.copyWith(journalText: 'Private thought'),
        );
        expect(sanitized.journalText, isNull);
        expect(sanitized.dynamicAnswers['track_panic_episodes'], 'one');
        expect(sanitized.dynamicAnswers['track_nightmares'], 'vivid');
        expect(sanitized.dynamicAnswers['track_medication_taken'], 'yes');

        // Stripped when somatic/sleep/track scope is disabled
        const strictScope = ClinicalConsentScope(
          windowDays: 30,
          includeMoodMetrics: true,
          includeSleepEnergyAnxiety: false,
          includePersonalNotes: false,
        );
        final stripped = strictScope.sanitizeTrace(trace);
        expect(stripped.panicEpisodes, isNull);
        expect(stripped.nightmareLevel, isNull);
        expect(stripped.medicationTaken, isNull);
        expect(stripped.dynamicAnswers, isEmpty);

        // Trilingual clinician markers & forbidden word check
        final tracks = {
          ClinicalTrack.anxietyPanic,
          ClinicalTrack.traumaStress,
        };
        final emojiRegex = RegExp(
          r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
          unicode: true,
        );
        for (final s in [stringsEn, stringsFr, stringsAr]) {
          final markers = AdaptiveTrackingEngine.summarizeConditionMarkers(
            [trace],
            tracks,
            s,
          );
          expect(markers.length, 3);
          final joined = markers.join(' ').toLowerCase();
          expect(emojiRegex.hasMatch(joined), isFalse);
          expect(joined, isNot(contains('relapse')));
          expect(joined, isNot(contains('cbt treatment')));
        }
      },
    );

    test(
      'Backward compatibility: legacy JSON missing Phase 2 fields parses safely to defaults',
      () {
        final legacyProfile = PsychologicalProfileModel.fromJson({
          'userId': 'u_legacy',
          'preferredName': 'Amel',
          'updatedAt': DateTime(2025, 1, 1).toIso8601String(),
        });
        expect(legacyProfile.careIntensity, CareIntensityTier.steady);
        expect(legacyProfile.careIntensityDoctorLocked, isFalse);
        expect(legacyProfile.trackMedicationCheck, isFalse);
        expect(legacyProfile.simpleModeEnabled, isFalse);
        expect(legacyProfile.textScaleTier, 'normal');

        final legacyTrace = MindTraceModel.fromJson({
          'id': 'tr_old',
          'date': DateTime(2025, 1, 1).toIso8601String(),
          'overallMood': 'calm',
          'moodIntensity': 5,
          'createdAt': DateTime(2025, 1, 1).toIso8601String(),
          'updatedAt': DateTime(2025, 1, 1).toIso8601String(),
        });
        expect(legacyTrace.panicEpisodes, isNull);
        expect(legacyTrace.nightmareLevel, isNull);
        expect(legacyTrace.medicationTaken, isNull);
        expect(legacyTrace.routineSlot, isNull);

        final legacyAccount = ClinicPatientAccount.fromJson({
          'patientId': 'pat_old',
          'doctorId': 'doc_1',
          'clinicId': 'cl_1',
          'displayName': 'Sami',
          'loginIdentifier': 'sami22',
          'credentialHash': 'hash',
          'createdAt': DateTime(2025, 1, 1).toIso8601String(),
          'updatedAt': DateTime(2025, 1, 1).toIso8601String(),
        });
        expect(legacyAccount.assignedCareTier, CareIntensityTier.steady);
        expect(legacyAccount.trackMedicationCheck, isFalse);
        expect(legacyAccount.simpleModeEnabled, isFalse);

        final legacyInbox = ClinicPatientSyncInbox.fromJson({
          'patientId': 'pat_old',
          'assignedTrackIds': ['sleep_wake'],
        });
        expect(legacyInbox.assignedCareTier, isNull);
        expect(legacyInbox.trackMedicationCheck, isNull);
        expect(legacyInbox.simpleModeEnabled, isNull);
      },
    );

    test(
      'Doctor provisioning & updateCareSettings sync CareIntensityTier, medication check, and Simple Mode to Patient inbox & profile',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final authRepo = container.read(clinicAuthRepositoryProvider);
        final syncRepo = container.read(clinicSyncRepositoryProvider);
        final coordinator = container.read(clinicAutoSyncCoordinatorProvider);
        final profileRepo = LocalProfileRepository(
          keyManager: container.read(secureKeyManagerProvider),
        );

        final prov = await authRepo.createPatientAccount(
          doctorId: 'doc_salma',
          clinicId: 'clinic_tunis',
          doctorName: 'Dr. Salma Ben Amor',
          clinicName: 'Tunis Mindora Practice',
          displayName: 'Monia T.',
          loginIdentifier: '22112233',
          ageRange: '65+',
          preferredLanguage: 'fr',
          assignedTrackIds: [ClinicalTrack.bipolarCycling.id],
          assignedCareTier: CareIntensityTier.closerCare,
          trackMedicationCheck: true,
          simpleModeEnabled: true,
        );

        expect(prov.account.assignedCareTier, CareIntensityTier.closerCare);
        expect(prov.account.trackMedicationCheck, isTrue);
        expect(prov.account.simpleModeEnabled, isTrue);

        await coordinator.applyProvisionedPreferences(prov.account);
        final hydrated = await profileRepo.getProfile(
          userId: prov.account.patientId,
        );
        expect(hydrated.careIntensity, CareIntensityTier.closerCare);
        expect(hydrated.careIntensityDoctorLocked, isTrue);
        expect(hydrated.trackMedicationCheck, isTrue);
        expect(hydrated.simpleModeEnabled, isTrue);

        // Push focus plan should preserve care tier / med check / simple mode
        await coordinator.pushDoctorFocusPlan(
          doctorId: 'doc_salma',
          patientId: prov.account.patientId,
          plan: PostVisitFocusPlan(
            planId: 'plan_1',
            clinicianName: 'Dr. Salma Ben Amor',
            observationCue: 'Protect bedtime',
            focusItems: const [
              FocusGoalItem(id: 'g1', title: 'Steady wake time'),
            ],
            createdAt: DateTime.now(),
          ),
        );
        final afterFocusInbox = await syncRepo.pullPatientInbox(
          prov.account.patientId,
        );
        expect(
          afterFocusInbox?.assignedCareTier,
          CareIntensityTier.closerCare,
        );
        expect(afterFocusInbox?.trackMedicationCheck, isTrue);
        expect(afterFocusInbox?.simpleModeEnabled, isTrue);

        // Doctor adjusts care tier to watchful & turns off medication check
        final updatedAcc = await authRepo.updateCareSettings(
          doctorId: 'doc_salma',
          patientId: prov.account.patientId,
          trackIds: [
            ClinicalTrack.bipolarCycling.id,
            ClinicalTrack.anxietyPanic.id,
          ],
          careTier: CareIntensityTier.watchful,
          trackMedicationCheck: false,
          simpleModeEnabled: false,
        );
        expect(updatedAcc.assignedCareTier, CareIntensityTier.watchful);
        expect(updatedAcc.trackMedicationCheck, isFalse);
        expect(updatedAcc.simpleModeEnabled, isFalse);

        final fakeUser = AuthUser(
          id: prov.account.patientId,
          codename: prov.account.displayName,
          email: prov.account.loginIdentifier,
          authType: AuthType.clinicPin,
          clinicId: prov.account.clinicId,
          doctorId: prov.account.doctorId,
          doctorName: prov.account.doctorName,
          clinicName: prov.account.clinicName,
          createdAt: prov.account.createdAt,
        );
        await coordinator.pullInboxUpdates(userOverride: fakeUser);

        final pulledProfile = await profileRepo.getProfile(
          userId: prov.account.patientId,
        );
        expect(pulledProfile.careIntensity, CareIntensityTier.watchful);
        expect(pulledProfile.trackMedicationCheck, isFalse);
        expect(pulledProfile.simpleModeEnabled, isFalse);
        expect(
          pulledProfile.selectedTrackIds,
          containsAll([
            ClinicalTrack.bipolarCycling.id,
            ClinicalTrack.anxietyPanic.id,
          ]),
        );

        final audits = await authRepo.listAuditLog(
          doctorId: 'doc_salma',
          patientId: prov.account.patientId,
        );
        expect(
          audits.map((a) => a.action),
          contains(ClinicAuditAction.updatedCareSettings),
        );
      },
    );

    testWidgets(
      'CreatePatientAccountSheet provisions Closer care + switches and stays overflow-free at 320px AR RTL 1.35x',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: buildMindTheme(Brightness.light),
              home: const Scaffold(body: CreatePatientAccountSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('admin-create-name-field')),
          'Hedi K.',
        );
        await tester.enterText(
          find.byKey(const ValueKey('admin-create-identifier-field')),
          '29445566',
        );

        final optionalSetupBtn = find.byKey(
          const ValueKey('admin-create-optional-setup-btn'),
        );
        await tester.ensureVisible(optionalSetupBtn);
        await tester.tap(optionalSetupBtn);
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        final closerFinder = find.text(en.careTierCloserCareLabel);
        await tester.ensureVisible(closerFinder);
        await tester.tap(closerFinder);
        await tester.pumpAndSettle();

        final medSwitch = find.byKey(
          const ValueKey('admin-create-med-check-switch'),
        );
        await tester.ensureVisible(medSwitch);
        await tester.tap(medSwitch);
        await tester.pumpAndSettle();

        final simpleSwitch = find.byKey(
          const ValueKey('admin-create-simple-mode-switch'),
        );
        await tester.ensureVisible(simpleSwitch);
        await tester.tap(simpleSwitch);
        await tester.pumpAndSettle();

        final submitBtn = find.byKey(const ValueKey('admin-create-submit-btn'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        final doctorProfile = await container.read(
          clinicianProfileProvider.future,
        );
        final accounts = await container
            .read(clinicAuthRepositoryProvider)
            .listPatientsForDoctor(doctorProfile.doctorId);
        final hedi = accounts.firstWhere((a) => a.displayName == 'Hedi K.');
        expect(hedi.assignedCareTier, CareIntensityTier.closerCare);
        expect(hedi.trackMedicationCheck, isTrue);
        expect(hedi.simpleModeEnabled, isTrue);

        // Audit 320x640 AR RTL 1.35x zero overflow on form with new care controls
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
              builder: (ctx, child) => MediaQuery(
                data: MediaQuery.of(
                  ctx,
                ).copyWith(textScaler: const TextScaler.linear(1.35)),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: child!,
                ),
              ),
              home: const Scaffold(body: CreatePatientAccountSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ClinicianPatientDetailScreen edit care dialog updates Care level and switches',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final authRepo = container.read(clinicAuthRepositoryProvider);
        final doctorProfile = await container.read(
          clinicianProfileProvider.future,
        );
        final prov = await authRepo.createPatientAccount(
          doctorId: doctorProfile.doctorId,
          clinicId: doctorProfile.effectiveClinicCode,
          doctorName: doctorProfile.displayName,
          clinicName: doctorProfile.clinicName,
          displayName: 'Youssef L.',
          loginIdentifier: '25778899',
          ageRange: '45-64',
          preferredLanguage: 'en',
        );

        final packet = const ClinicianSyncService().buildPatientPacket(
          patientDisplayName: prov.account.displayName,
          patientAnonymousId: prov.account.patientId,
          consentScope: const ClinicalConsentScope(
            windowDays: 30,
            includeMoodMetrics: true,
            includeSleepEnergyAnxiety: true,
          ),
          traces: const [],
          cases: const [],
          symptomReports: const [],
        );
        await container.read(clinicianRepositoryProvider).upsertPatient(
              ClinicianPatientRecord(
                patientId: prov.account.patientId,
                displayName: prov.account.displayName,
                importedAt: DateTime.now(),
                lastSyncedAt: DateTime.now(),
                latestPacket: packet,
              ),
            );

        tester.view.physicalSize = const Size(824, 1830);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: buildMindTheme(Brightness.light),
              home: ClinicianPatientDetailScreen(
                patientId: prov.account.patientId,
                autoMarkReviewed: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        const en = AppStrings('en');
        await tester.tap(find.text(en.dossierTabNotes));
        await tester.pumpAndSettle();

        final editBtn = find.byKey(const ValueKey('dossier-edit-tracks-btn'));
        await tester.scrollUntilVisible(
          editBtn,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(editBtn);
        await tester.pumpAndSettle();
        await tester.tap(editBtn);
        await tester.pumpAndSettle();

        final dialog = find.byType(Dialog);
        expect(dialog, findsOneWidget);

        await tester.tap(
          find.descendant(
            of: dialog,
            matching: find.text(en.careTierWatchfulLabel),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('dossier-edit-med-check-switch')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(en.saveChangesBtn));
        await tester.pumpAndSettle();

        final updated = await authRepo.getPatientAccount(prov.account.patientId);
        expect(updated?.assignedCareTier, CareIntensityTier.watchful);
        expect(updated?.trackMedicationCheck, isTrue);
      },
    );
  });
}
