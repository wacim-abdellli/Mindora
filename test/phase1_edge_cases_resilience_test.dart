import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/core/diagnostics/app_diagnostics.dart';
import 'package:mind_forensics/core/safety/crisis_keywords.dart';
import 'package:mind_forensics/core/security/app_lock_provider.dart';
import 'package:mind_forensics/core/security/biometric_service.dart';
import 'package:mind_forensics/core/security/secure_key_manager.dart';
import 'package:mind_forensics/features/clinic_sync/data/local_clinic_simulator_repository.dart';
import 'package:mind_forensics/features/clinic_sync/domain/clinic_account_models.dart';
import 'package:mind_forensics/features/clinician/data/clinician_sync_service.dart';
import 'package:mind_forensics/features/clinician/domain/clinician_models.dart';
import 'package:mind_forensics/features/home/presentation/home_screen.dart';
import 'package:mind_forensics/features/insights/domain/personal_baseline_model.dart';
import 'package:mind_forensics/features/mind_trace/controllers/mind_trace_controller.dart';
import 'package:mind_forensics/features/mind_trace/data/local_mind_trace_repository.dart';
import 'package:mind_forensics/features/mind_trace/domain/mind_trace_model.dart';

class _UnavailableBiometricAuth extends Fake implements LocalAuthentication {
  @override
  Future<bool> get canCheckBiometrics async => false;

  @override
  Future<bool> isDeviceSupported() async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureKeyManager.resetStaticCache();
    AppDiagnostics.resetForTesting();
  });

  group('Phase 1 — Time, Dates & Midnight Rollover', () {
    test(
      'Midnight rollover updates currentDateKeyProvider and todayTraceProvider reactively',
      () async {
        final now = DateTime.now();
        final todayKey = formatLocalDateKey(now);
        final yesterday = DateTime(now.year, now.month, now.day - 1, 23, 55);
        final tomorrow = DateTime(now.year, now.month, now.day + 1, 0, 5);
        final tomorrowKey = formatLocalDateKey(tomorrow);

        final repo = LocalMindTraceRepository(
          keyManager: SecureKeyManager(),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'tr_yesterday',
            overallMood: 'low',
            date: yesterday,
          ),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'tr_today',
            overallMood: 'calm',
            date: now,
          ),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'tr_tomorrow',
            overallMood: 'good',
            date: tomorrow,
          ),
        );

        final container = ProviderContainer(
          overrides: [
            mindTraceRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(mindTraceControllerProvider.future);
        expect(container.read(currentDateKeyProvider), todayKey);
        expect(container.read(todayTraceProvider)?.id, 'tr_today');

        // Roll forward past midnight
        container
            .read(currentDateKeyProvider.notifier)
            .refreshIfRolledOver(now: tomorrow);
        expect(container.read(currentDateKeyProvider), tomorrowKey);
        expect(container.read(todayTraceProvider)?.id, 'tr_tomorrow');
      },
    );

    test(
      'Leap day (Feb 29), year boundary (Dec 31 -> Jan 1), and multi-moment ordering stay exact',
      () async {
        final repo = LocalMindTraceRepository(
          userId: 'date_user',
          keyManager: SecureKeyManager(),
        );
        final dec31Morning = DateTime(2026, 12, 31, 8, 15);
        final dec31Night = DateTime(2026, 12, 31, 22, 45);
        final jan1 = DateTime(2027, 1, 1, 9, 0);
        final leapDay = DateTime(2028, 2, 29, 12, 0);

        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'd_dec31_am',
            overallMood: 'calm',
            date: dec31Morning,
          ).copyWith(userId: 'date_user', createdAt: dec31Morning),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'd_dec31_pm',
            overallMood: 'worried',
            date: dec31Night,
          ).copyWith(userId: 'date_user', createdAt: dec31Night),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'd_jan1',
            overallMood: 'good',
            date: jan1,
          ).copyWith(userId: 'date_user', createdAt: jan1),
        );
        await repo.saveTrace(
          MindTraceModel.createFresh(
            id: 'd_leap',
            overallMood: 'calm',
            date: leapDay,
          ).copyWith(userId: 'date_user', createdAt: leapDay),
        );

        final decList = await repo.getTracesForDate('2026-12-31');
        expect(decList.map((e) => e.id).toList(), ['d_dec31_am', 'd_dec31_pm']);
        expect((await repo.getTracesForDate('2027-01-01')).single.id, 'd_jan1');
        expect((await repo.getTracesForDate('2028-02-29')).single.id, 'd_leap');
      },
    );
  });

  group('Phase 1 — Data Scale, Concurrent Writes & Malformed Payloads', () {
    test(
      '0 and 1 trace analytics & clinician sync produce zero NaN, Infinity, or StateError',
      () {
        final baseline0 = PersonalBaseline.fromTraces(
          const [],
          referenceDate: DateTime(2026, 11, 29),
        );
        expect(baseline0.totalRecordedDays, 0);
        expect(baseline0.hasSufficientData, isFalse);

        final single = MindTraceModel.createFresh(
          id: 'single_1',
          overallMood: 'calm',
          date: DateTime(2026, 11, 29),
        ).copyWith(sleepHours: 7.5, energyLevel: 6);
        final baseline1 = PersonalBaseline.fromTraces(
          [single],
          referenceDate: DateTime(2026, 11, 29),
        );
        expect(baseline1.totalRecordedDays, 1);
        expect(baseline1.averageSleepHours?.isFinite ?? true, isTrue);

        final packet = const ClinicianSyncService().buildPatientPacket(
          patientDisplayName: 'Test',
          patientAnonymousId: 'pat_0',
          consentScope: const ClinicalConsentScope(),
          traces: const [],
          cases: const [],
          symptomReports: const [],
          referenceNow: DateTime(2026, 11, 29),
        );
        expect(packet.traces, isEmpty);
      },
    );

    test(
      '1,000-trace scale baseline, extreme mixed-RTL notes & 5x concurrent saveTrace writes hold integrity',
      () async {
        final keyManager = SecureKeyManager();
        final repo = LocalMindTraceRepository(
          userId: 'scale_user',
          keyManager: keyManager,
        );

        // Concurrent saves serialize cleanly via _writeQueue without losing items
        await Future.wait([
          for (var i = 0; i < 5; i++)
            repo.saveTrace(
              MindTraceModel.createFresh(
                id: 'conc_$i',
                overallMood: 'calm',
              ).copyWith(userId: 'scale_user'),
            ),
        ]);
        final afterConc = await repo.getAllTraces();
        expect(afterConc.length, 5);

        // Extreme text + future JSON key survival
        final longMixedNote =
            'أهلاً ${'شوية تعب 7.5h ' * 150} end';
        final futureJson = {
          ...MindTraceModel.createFresh(
            id: 'ext_1',
            overallMood: 'calm',
          ).toJson(),
          'journalText': longMixedNote,
          'futureUnknownField': {'nested': true},
        };
        final roundTripped = MindTraceModel.fromJson(
          jsonDecode(jsonEncode(futureJson)) as Map<String, dynamic>,
        );
        expect(roundTripped.journalText, longMixedNote);

        // 1,000 traces in PersonalBaselineModel.compute
        final baseDate = DateTime(2026, 11, 29);
        final thousandTraces = List<MindTraceModel>.generate(1000, (idx) {
          final d = baseDate.subtract(Duration(days: idx % 365));
          return MindTraceModel(
            id: 'scale_$idx',
            userId: 'scale_user',
            date: d,
            overallMood: idx.isEven ? 'calm' : 'good',
            moodIntensity: (idx % 10) + 1,
            sleepHours: 6.0 + (idx % 3),
            energyLevel: 5,
            createdAt: d,
            updatedAt: d,
          );
        });
        final baseline1000 = PersonalBaseline.fromTraces(
          thousandTraces,
          baselineDays: 365,
          referenceDate: baseDate,
        );
        expect(baseline1000.totalRecordedDays, 365);
        expect(baseline1000.moodObservationCount, 365);
        expect(baseline1000.averageSleepHours, isNotNull);
        expect(baseline1000.averageSleepHours!.isNaN, isFalse);
      },
    );
  });

  group('Phase 1 — Clinic QR, Revocation & Paused Account Edge Cases', () {
    test(
      'Expired QR, reused QR, revoked QR after reset, malformed QR, and paused sync behave safely',
      () async {
        final clinicRepo = LocalClinicSimulatorRepository(
          keyManager: SecureKeyManager(),
        );
        final t0 = DateTime(2026, 11, 29, 9, 0);

        final prov = await clinicRepo.createPatientAccount(
          doctorId: 'doc_qr',
          clinicId: 'clinic_qr',
          doctorName: 'Dr. Amor',
          clinicName: 'Clinic',
          displayName: 'Leila',
          loginIdentifier: '29990011',
          ageRange: '25-44',
          preferredLanguage: 'fr',
          inviteValidity: const Duration(hours: 24),
          now: t0,
        );

        // Malformed / non-Mindora QR
        await expectLater(
          clinicRepo.signInWithInviteQr(qrPayload: 'https://example.com/wifi'),
          throwsA(
            isA<ClinicAuthException>().having(
              (e) => e.code,
              'code',
              ClinicAuthErrorCode.invalidQrFormat,
            ),
          ),
        );

        // Expired QR (> 24h)
        await expectLater(
          clinicRepo.signInWithInviteQr(
            qrPayload: prov.qrPayload,
            now: t0.add(const Duration(hours: 25)),
          ),
          throwsA(
            isA<ClinicAuthException>().having(
              (e) => e.code,
              'code',
              ClinicAuthErrorCode.inviteExpired,
            ),
          ),
        );

        // Reset revokes old QR and issues fresh QR
        final reset = await clinicRepo.resetPatientAccess(
          doctorId: 'doc_qr',
          patientId: prov.account.patientId,
          now: t0.add(const Duration(hours: 1)),
        );
        await expectLater(
          clinicRepo.signInWithInviteQr(
            qrPayload: prov.qrPayload,
            now: t0.add(const Duration(hours: 2)),
          ),
          throwsA(
            isA<ClinicAuthException>().having(
              (e) => e.code,
              'code',
              ClinicAuthErrorCode.inviteRevoked,
            ),
          ),
        );

        // First scan succeeds; second scan of same single-use QR is rejected
        final signedIn = await clinicRepo.signInWithInviteQr(
          qrPayload: reset.qrPayload,
          now: t0.add(const Duration(hours: 2)),
        );
        expect(signedIn.patientId, prov.account.patientId);

        await expectLater(
          clinicRepo.signInWithInviteQr(
            qrPayload: reset.qrPayload,
            now: t0.add(const Duration(hours: 2, minutes: 5)),
          ),
          throwsA(
            isA<ClinicAuthException>().having(
              (e) => e.code,
              'code',
              ClinicAuthErrorCode.inviteAlreadyUsed,
            ),
          ),
        );

        // Pause account -> sync throws accountPaused, local patient traces stay intact
        await clinicRepo.setAccountStatus(
          doctorId: 'doc_qr',
          patientId: prov.account.patientId,
          status: ClinicAccountStatus.paused,
        );
        final traceRepo = LocalMindTraceRepository(
          userId: prov.account.patientId,
          keyManager: SecureKeyManager(),
        );
        await traceRepo.saveTrace(
          MindTraceModel.createFresh(
            id: 'local_safe_1',
            overallMood: 'calm',
          ).copyWith(userId: prov.account.patientId),
        );

        await expectLater(
          clinicRepo.syncPatientSnapshot(
            patientId: prov.account.patientId,
            traces: await traceRepo.getAllTraces(),
            cases: const [],
            symptomReports: const [],
          ),
          throwsA(
            isA<ClinicAuthException>().having(
              (e) => e.code,
              'code',
              ClinicAuthErrorCode.accountPaused,
            ),
          ),
        );
        expect((await traceRepo.getAllTraces()).single.id, 'local_safe_1');
      },
    );
  });

  group('Phase 1 — OS Lockout Recovery, Safety Keywords & 320px/200% RTL', () {
    test(
      'AppLockNotifier prevents permanent lockout when OS biometrics are removed',
      () async {
        await BiometricSecurityService.setBiometricEnabled(true);
        final service = BiometricSecurityService(
          auth: _UnavailableBiometricAuth(),
        );
        final container = ProviderContainer(
          overrides: [
            biometricServiceProvider.overrideWithValue(service),
          ],
        );
        addTearDown(container.dispose);

        final sub = container.listen(appLockProvider, (_, _) {});
        addTearDown(sub.close);
        for (var i = 0; i < 10 && !container.read(appLockProvider).isInitialized; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(container.read(appLockProvider).isLocked, isTrue);

        final unlocked =
            await container.read(appLockProvider.notifier).unlock();
        expect(unlocked, isTrue);
        expect(container.read(appLockProvider).isLocked, isFalse);
        expect(container.read(appLockProvider).isEnabled, isFalse);
        expect(await BiometricSecurityService.isBiometricEnabled(), isFalse);
      },
    );

    test('CrisisKeywords catches EN, FR, and Tunisian Arabic crisis phrases offline', () {
      expect(CrisisKeywords.evaluateText('i want to die tonight'), 2);
      expect(CrisisKeywords.evaluateText('je veux mourir'), 2);
      expect(CrisisKeywords.evaluateText('نحب نقتل روحي'), 2);
      expect(CrisisKeywords.evaluateText('Today was busy at work'), 0);
    });

    testWidgets(
      'HomeScreen renders at 320x640 with 2.0x text scaling in Arabic RTL without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('ar'),
              theme: buildMindTheme(Brightness.light, isArabic: true),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2.0),
                ),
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
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );
  });
}
