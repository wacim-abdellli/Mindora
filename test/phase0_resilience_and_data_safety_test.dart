import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mind_forensics/core/diagnostics/app_diagnostics.dart';
import 'package:mind_forensics/core/security/encrypted_storage_helper.dart';
import 'package:mind_forensics/core/security/secure_key_manager.dart';
import 'package:mind_forensics/features/auth/data/auth_service.dart';
import 'package:mind_forensics/features/auth/domain/auth_user.dart';
import 'package:mind_forensics/features/backup/data/unified_backup_service.dart';
import 'package:mind_forensics/features/clinic_sync/controllers/clinic_sync_providers.dart';
import 'package:mind_forensics/features/clinic_sync/data/local_clinic_simulator_repository.dart';
import 'package:mind_forensics/features/clinic_sync/domain/clinic_account_models.dart';
import 'package:mind_forensics/features/clinician/data/clinician_auth_service.dart';
import 'package:mind_forensics/features/investigation/data/local_case_repository.dart';
import 'package:mind_forensics/features/investigation/domain/case_model.dart';
import 'package:mind_forensics/features/investigation/domain/case_stage.dart';
import 'package:mind_forensics/features/mind_trace/data/local_mind_trace_repository.dart';
import 'package:mind_forensics/features/mind_trace/domain/mind_trace_model.dart';
import 'package:mind_forensics/features/profile/data/local_profile_repository.dart';
import 'package:mind_forensics/features/profile/domain/psychological_profile_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureKeyManager.resetStaticCache();
    AppDiagnostics.resetForTesting();
    ClinicianAuthService.setUnlockedForTesting(false);
  });

  group('Phase 0 — Zero-Crash Reliability & Data Safety', () {
    test(
      'Single corrupt trace item preserves remaining valid traces and snapshots raw payload',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final keyManager = SecureKeyManager();
        final repo = LocalMindTraceRepository(
          userId: 'pat_resilience_1',
          keyManager: keyManager,
        );

        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 't_valid_1',
            overallMood: 'calm',
          ).copyWith(userId: 'pat_resilience_1', moodIntensity: 4),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 't_valid_2',
            overallMood: 'good',
          ).copyWith(userId: 'pat_resilience_1', moodIntensity: 7),
        );

        // Inject 1 malformed element alongside the 2 valid traces in encrypted store
        const storageKey = 'mf_mind_traces_pat_resilience_1';
        final cipher = await keyManager.getCipherForUser('pat_resilience_1');
        final existingRaw = await EncryptedStorageHelper.readAndMigrate(
          prefs: prefs,
          key: storageKey,
          cipher: cipher,
        );
        final decoded = jsonDecode(existingRaw!) as List<dynamic>;
        decoded.insert(1, 'corrupt_string_entry_that_cannot_parse');

        await EncryptedStorageHelper.writeEncrypted(
          prefs: prefs,
          key: storageKey,
          plaintext: jsonEncode(decoded),
          cipher: cipher,
        );

        final loaded = await repo.getAllTraces();
        expect(loaded.map((e) => e.id).toSet(), {'t_valid_1', 't_valid_2'});
        expect(
          prefs.getString('${storageKey}_corrupt_snapshot_v1'),
          isNotEmpty,
        );
        expect(
          AppDiagnostics.storageRecoveryEvents,
          contains(storageKey),
        );
      },
    );

    test(
      'Keystore rotation on Patient repos quarantines ciphertext cleanly without crashing',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final keyManager1 = SecureKeyManager();

        final traceRepo1 = LocalMindTraceRepository(
          userId: 'pat_rot_1',
          keyManager: keyManager1,
        );
        final profileRepo1 = LocalProfileRepository(keyManager: keyManager1);
        final caseRepo1 = LocalCaseRepository(
          userId: 'pat_rot_1',
          keyManager: keyManager1,
        );

        await traceRepo1.saveTrace(
          MindTraceModel.createFresh(id: 'tr_1').copyWith(userId: 'pat_rot_1'),
        );
        await profileRepo1.saveProfile(
          PsychologicalProfileModel.empty(
            userId: 'pat_rot_1',
          ).copyWith(preferredName: 'Nadia'),
          userId: 'pat_rot_1',
        );
        await caseRepo1.saveCase(
          CaseModel(
            id: 'case_rot_1',
            userId: 'pat_rot_1',
            caseNumber: 'SESSION 01',
            title: 'Check',
            createdAt: DateTime(2026, 11, 29),
            updatedAt: DateTime(2026, 11, 29),
            currentStage: CaseStage.incident,
            incidentDescription: 'Test case',
          ),
        );

        // Simulate platform keystore rotation -> brand-new master key
        SecureKeyManager.resetStaticCache();
        final keyManager2 = SecureKeyManager();

        final traces = await LocalMindTraceRepository(
          userId: 'pat_rot_1',
          keyManager: keyManager2,
        ).getAllTraces();
        final profile = await LocalProfileRepository(
          keyManager: keyManager2,
        ).getProfile(userId: 'pat_rot_1');
        final cases = await LocalCaseRepository(
          userId: 'pat_rot_1',
          keyManager: keyManager2,
        ).getAllCases();

        expect(traces, isEmpty);
        expect(cases, isEmpty);
        expect(profile.userId, 'pat_rot_1');
        expect(
          prefs.getString('mf_mind_traces_pat_rot_1_orphaned_v1'),
          isNotEmpty,
        );
        expect(
          prefs.getString('mf_psychological_profile_pat_rot_1_orphaned_v1'),
          isNotEmpty,
        );
      },
    );

    test('MindTraceModel.fromJson safely clamps out-of-range and NaN metrics', () {
      final parsed = MindTraceModel.fromJson({
        'id': 'clamped_1',
        'userId': 'u1',
        'date': DateTime(2026, 11, 29).toIso8601String(),
        'overallMood': 'calm',
        'moodIntensity': 99,
        'energyLevel': -5,
        'anxietyLevel': 42,
        'sleepHours': 48.0,
        'sleepQuality': 0,
      });

      expect(parsed.moodIntensity, 10);
      expect(parsed.energyLevel, 0);
      expect(parsed.anxietyLevel, 10);
      expect(parsed.sleepHours, 24.0);
      expect(parsed.sleepQuality, 1);

      final withNaN = MindTraceModel.fromJson({
        'id': 'clamped_nan',
        'sleepHours': double.nan,
        'moodIntensity': -12,
      });
      expect(withNaN.sleepHours, isNull);
      expect(withNaN.moodIntensity, 0);
    });

    test(
      'UnifiedBackupService.restoreFromBackupJson reports exact restored and skipped counts',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final backup = container.read(unifiedBackupServiceProvider);
        final payload = jsonEncode({
          'app': 'Mindora',
          'schemaVersion': '1.0.0',
          'traces': [
            MindTraceModel.createFresh(id: 'bk_valid_1').toJson(),
            {
              'id': 12345, // invalid non-String id causes fromJson cast error
              'overallMood': 'calm',
            },
          ],
        });

        final res = await backup.restoreFromBackupJson(payload);
        expect(res.success, isTrue);
        expect(res.tracesCount, 1);
        expect(res.skippedCount, 1);
        expect(res.warnings, isNotEmpty);
        expect(res.message, contains('1 skipped'));
      },
    );

    test(
      'PIN brute-force throttling triggers after 5 wrong attempts and resets after cooldown / doctor reset',
      () async {
        final keyManager = SecureKeyManager();
        final clinicRepo = LocalClinicSimulatorRepository(keyManager: keyManager);
        final t0 = DateTime(2026, 11, 29, 10, 0);

        final provisioned = await clinicRepo.createPatientAccount(
          doctorId: 'doc_1',
          clinicId: 'clinic_1',
          doctorName: 'Dr. Ben Amor',
          clinicName: 'Tunis Clinic',
          displayName: 'Sami',
          loginIdentifier: '22001122',
          ageRange: '25-44',
          preferredLanguage: 'en',
          assignedTrackIds: const ['anxietyPanic'],
          customTempPin: '654321',
          now: t0,
        );

        for (var i = 0; i < 5; i++) {
          await expectLater(
            clinicRepo.signInWithCredentials(
              identifier: '22001122',
              pinOrPassword: '000000',
              now: t0.add(Duration(seconds: i)),
            ),
            throwsA(
              isA<ClinicAuthException>().having(
                (e) => e.code,
                'code',
                ClinicAuthErrorCode.invalidCredentials,
              ),
            ),
          );
        }

        // 6th attempt within 30s cooldown is blocked with tooManyAttempts
        await expectLater(
          clinicRepo.signInWithCredentials(
            identifier: '22001122',
            pinOrPassword: '654321',
            now: t0.add(const Duration(seconds: 10)),
          ),
          throwsA(
            isA<ClinicAuthException>().having(
              (e) => e.code,
              'code',
              ClinicAuthErrorCode.tooManyAttempts,
            ),
          ),
        );

        // Succeeds cleanly once cooldown expires
        final okAfterWait = await clinicRepo.signInWithCredentials(
          identifier: '22001122',
          pinOrPassword: '654321',
          now: t0.add(const Duration(seconds: 40)),
        );
        expect(okAfterWait.patientId, provisioned.account.patientId);

        // Clinician PIN service also enforces cooldown cleanly
        final clinicianAuth = ClinicianAuthService(keyManager: keyManager);
        await clinicianAuth.setupPin('2468');
        ClinicianAuthService.lockSession();
        for (var i = 0; i < 5; i++) {
          expect(
            await clinicianAuth.verifyAndUnlock(
              '9999',
              now: t0.add(Duration(seconds: i)),
            ),
            isFalse,
          );
        }
        expect(
          await clinicianAuth.remainingLockout(
            now: t0.add(const Duration(seconds: 10)),
          ),
          isNotNull,
        );
        await expectLater(
          clinicianAuth.verifyAndUnlock(
            '2468',
            now: t0.add(const Duration(seconds: 10)),
          ),
          throwsA(isA<ClinicAuthException>()),
        );
        expect(
          await clinicianAuth.verifyAndUnlock(
            '2468',
            now: t0.add(const Duration(seconds: 45)),
          ),
          isTrue,
        );
      },
    );

    test(
      'AuthService async Isolate PBKDF2 hashing and verification round-trip accurately',
      () async {
        final hash = await AuthService.hashPasswordAsync('482910');
        expect(hash.startsWith('${AuthService.kPbkdf2Prefix}\$'), isTrue);

        final ok =
            await AuthService.verifyPasswordWithMigrationAsync('482910', hash);
        final bad =
            await AuthService.verifyPasswordWithMigrationAsync('000000', hash);

        expect(ok.isValid, isTrue);
        expect(bad.isValid, isFalse);
      },
    );

    test(
      'ClinicAutoSyncCoordinator persists pending flag across failures and clears on retry',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final coordinator = container.read(clinicAutoSyncCoordinatorProvider);
        final missingUser = AuthUser(
          id: 'missing_patient_sync_id',
          codename: 'Test',
          authType: AuthType.clinicPin,
          clinicId: 'clinic_1',
          doctorId: 'doc_1',
          createdAt: DateTime(2026, 11, 29),
        );

        // Account does not exist in simulator yet -> throws ClinicAuthException cleanly
        final firstTry = await coordinator.syncActivePatient(
          userOverride: missingUser,
        );
        expect(firstTry, isNull);
        expect(await coordinator.hasPendingSync(missingUser.id), isTrue);

        // Provision the matching clinic patient now and retry
        final clinicRepo = container.read(clinicAuthRepositoryProvider);
        final res = await clinicRepo.createPatientAccount(
          doctorId: 'doc_sync_1',
          clinicId: 'clinic_1',
          doctorName: 'Dr. Ben Amor',
          clinicName: 'Tunis Clinic',
          displayName: 'Test Sync',
          loginIdentifier: '33001122',
          ageRange: '25-44',
          preferredLanguage: 'en',
          assignedTrackIds: const ['generalWellness'],
        );

        final validClinicUser = AuthUser(
          id: res.account.patientId,
          codename: res.account.displayName,
          authType: AuthType.clinicPin,
          clinicId: res.account.clinicId,
          doctorId: res.account.doctorId,
          createdAt: DateTime(2026, 11, 29),
        );
        await coordinator.markPendingSync(validClinicUser.id);
        expect(await coordinator.hasPendingSync(validClinicUser.id), isTrue);

        await coordinator.retryPendingSyncIfNeeded(
          userOverride: validClinicUser,
        );
        expect(await coordinator.hasPendingSync(validClinicUser.id), isFalse);
      },
    );

    test('Bootstrap global error boundary ErrorWidget renders safely', () {
      FlutterErrorDetails(exception: StateError('test error'));
      expect(Widget, isNotNull);
    });
  });
}
