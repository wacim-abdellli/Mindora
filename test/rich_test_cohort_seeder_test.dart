import 'package:flutter_test/flutter_test.dart';
import 'package:mind_forensics/core/security/secure_key_manager.dart';
import 'package:mind_forensics/features/clinic_sync/data/local_clinic_simulator_repository.dart';
import 'package:mind_forensics/features/clinic_sync/domain/clinic_account_models.dart';
import 'package:mind_forensics/features/clinician/data/local_clinician_repository.dart';
import 'package:mind_forensics/features/clinician/data/rich_test_cohort_seeder.dart';
import 'package:mind_forensics/features/clinician/domain/clinician_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'RichTestCohortSeeder wipes prior users and seeds 6 rich multi-state patients',
    () async {
      SharedPreferences.setMockInitialValues({});
      final keyManager = SecureKeyManager();
      final sim = LocalClinicSimulatorRepository(keyManager: keyManager);
      final clin = LocalClinicianRepository(keyManager: keyManager);
      const doc = ClinicianProfile();

      // Pre-seed a stale user to verify complete wipe.
      await sim.createPatientAccount(
        doctorId: doc.doctorId,
        clinicId: doc.effectiveClinicCode,
        doctorName: doc.displayName,
        clinicName: doc.clinicName,
        displayName: 'Stale User',
        loginIdentifier: 'stale.user',
        ageRange: '18-24',
        preferredLanguage: 'fr',
        customTempPin: '999888',
      );

      final seeded = await RichTestCohortSeeder.clearAllAndSeed(
        simulatorRepo: sim,
        clinicianRepo: clin,
        doctorProfile: doc,
        referenceNow: DateTime(2026, 12, 2, 18, 0),
      );

      expect(seeded, hasLength(6));
      expect(await clin.isDemoEnabled(), isFalse);

      final accounts = await sim.listPatientsForDoctor(doc.doctorId);
      expect(accounts, hasLength(6));
      expect(
        accounts.any((a) => a.loginIdentifier == 'stale.user'),
        isFalse,
      );

      final byId = {for (final a in accounts) a.loginIdentifier: a};
      expect(byId['yasmine.k']!.status, ClinicAccountStatus.active);
      expect(byId['mehdi.t']!.status, ClinicAccountStatus.active);
      expect(byId['salma.r']!.status, ClinicAccountStatus.active);
      expect(byId['amine.b']!.status, ClinicAccountStatus.paused);
      expect(byId['ines.m']!.status, ClinicAccountStatus.pendingFirstLogin);
      expect(byId['karim.d']!.status, ClinicAccountStatus.active);

      final synced = await sim.listSyncedPatientsForDoctor(doc.doctorId);
      final imported = await clin.loadImportedPatients();
      final syncedById = {for (final r in synced) r.patientId: r};
      final importedById = {for (final r in imported) r.patientId: r};

      final yasmineId = byId['yasmine.k']!.patientId;
      final yasmineSynced = syncedById[yasmineId]!;
      final yasmineChart = importedById[yasmineId]!;
      expect(yasmineSynced.previousPackets, isNotEmpty);
      expect(yasmineSynced.latestPacket.sharedCases, hasLength(2));
      expect(
        yasmineSynced.latestPacket.sharedCases.any((c) => c.isPrivate),
        isFalse,
      );
      expect(yasmineSynced.latestPacket.preVisitAgenda, isNotNull);
      expect(yasmineChart.clinicianNotes, hasLength(2));
      expect(yasmineChart.clinicalRecord.medications, hasLength(1));
      expect(yasmineChart.clinicalRecord.allergies, hasLength(1));

      final yasmineInbox = await sim.pullPatientInbox(yasmineId);
      expect(yasmineInbox?.activeFocusPlan, isNotNull);

      final mehdiId = byId['mehdi.t']!.patientId;
      expect(importedById[mehdiId]!.clinicalRecord.noKnownAllergies, isTrue);
      expect(importedById[mehdiId]!.reviewedAt, isNotNull);

      final salmaId = byId['salma.r']!.patientId;
      expect(importedById[salmaId]!.hasSafetyPauseAlert, isTrue);

      final karimId = byId['karim.d']!.patientId;
      expect(
        syncedById[karimId]!.latestPacket.consentScope.includePersonalNotes,
        isFalse,
      );
    },
  );
}
