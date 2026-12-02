import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/security/secure_key_manager.dart';
import '../../clinic_sync/data/local_clinic_simulator_repository.dart';
import '../../clinic_sync/domain/clinic_account_models.dart';
import '../../investigation/domain/case_model.dart';
import '../../investigation/domain/case_stage.dart';
import '../../investigation/domain/conversation_mode.dart';
import '../../investigation/domain/forensic_chain.dart';
import '../../investigation/domain/label_type.dart';
import '../../mind_trace/domain/mind_trace_model.dart';
import '../../observatory/domain/symptom_report.dart';
import '../../profile/domain/care_intensity_tier.dart';
import '../../profile/domain/clinical_condition_catalog.dart';
import '../../profile/domain/condition_type.dart';
import '../../profile/domain/diagnostic_status.dart';
import '../../profile/domain/psychological_profile_model.dart';
import '../domain/clinician_models.dart';
import '../domain/post_visit_focus_model.dart';
import 'local_clinician_repository.dart';

/// Credential & scenario summary for a seeded multi-state test patient.
class SeededTestUserSummary {
  const SeededTestUserSummary({
    required this.patientId,
    required this.displayName,
    required this.loginIdentifier,
    required this.pin,
    required this.stateSummary,
  });

  final String patientId;
  final String displayName;
  final String loginIdentifier;
  final String pin;
  final String stateSummary;
}

/// Wipes all existing local clinic users/accounts and seeds a rich,
/// multi-state cohort covering every clinical & access workflow in Mindora.
abstract final class RichTestCohortSeeder {
  static const String seedDonePrefsKey = 'mf_rich_test_seed_v1';

  /// Runs once on first debug launch to replace any stale local users with
  /// the rich multi-state test cohort.
  static Future<void> seedIfFirstDebugLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(seedDonePrefsKey) == true) return;
    await clearAllAndSeed();
    await prefs.setBool(seedDonePrefsKey, true);
  }

  /// Removes all existing clinic accounts, packets, inboxes, imported patients,
  /// and demo notes, then seeds 6 rich patients across distinct clinical and
  /// account lifecycle states.
  static Future<List<SeededTestUserSummary>> clearAllAndSeed({
    LocalClinicSimulatorRepository? simulatorRepo,
    LocalClinicianRepository? clinicianRepo,
    ClinicianProfile? doctorProfile,
    DateTime? referenceNow,
  }) async {
    final keyManager = SecureKeyManager();
    final sim =
        simulatorRepo ?? LocalClinicSimulatorRepository(keyManager: keyManager);
    final clin = clinicianRepo ?? LocalClinicianRepository(keyManager: keyManager);
    final doc = doctorProfile ?? await clin.loadClinicianProfile();
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // 1. Wipe all existing users & cached clinical records.
    await sim.clearAllSimulatorData();
    await clin.clearImportedPatients();
    await clin.setDemoEnabled(false);

    final seeded = <SeededTestUserSummary>[];

    // -------------------------------------------------------------------------
    // 1. Yasmine K. — Active, Escalating Shifts, Visit Diff, Full Chart + Notes
    // -------------------------------------------------------------------------
    final yasmineProv = await sim.createPatientAccount(
      doctorId: doc.doctorId,
      clinicId: doc.effectiveClinicCode,
      doctorName: doc.displayName,
      clinicName: doc.clinicName,
      displayName: 'Yasmine K.',
      loginIdentifier: 'yasmine.k',
      ageRange: '25-34',
      preferredLanguage: 'fr',
      clinicianLanguage: 'fr',
      assignedTrackIds: [
        ClinicalTrack.bipolarCycling.id,
        ClinicalTrack.sleepWake.id,
      ],
      customConditions: const ['Bipolar II Disorder'],
      assignedCareTier: CareIntensityTier.closerCare,
      trackMedicationCheck: true,
      customTempPin: '111222',
      now: today.subtract(const Duration(days: 20)),
    );
    await sim.signInWithCredentials(
      identifier: 'yasmine.k',
      pinOrPassword: '111222',
    );
    final yasmineId = yasmineProv.account.patientId;

    final yasmineBaselineTraces = _buildDailyTraces(
      userId: yasmineId,
      today: today,
      daysBackStart: 19,
      daysBackEnd: 5,
      morningMood: 'calm',
      morningIntensity: 4,
      eveningMood: 'restless',
      eveningIntensity: 5,
      sleepHours: 7.6,
      energy: 6,
      anxiety: 3,
      tags: const ['routine_kept', 'sleep_consistent'],
    );
    final yasmineRecentTraces = _buildDailyTraces(
      userId: yasmineId,
      today: today,
      daysBackStart: 4,
      daysBackEnd: 0,
      morningMood: 'restless',
      morningIntensity: 7,
      eveningMood: 'anxious',
      eveningIntensity: 8,
      sleepHours: 4.9,
      energy: 8,
      anxiety: 8,
      tags: const ['high_workload', 'late_caffeine_screens'],
    );
    final yasmineProfile = PsychologicalProfileModel(
      userId: yasmineId,
      preferredName: 'Yasmine K.',
      ageRange: '25-34',
      conditions: const [
        UserConditionEntry(
          condition: ConditionType.bipolarII,
          status: DiagnosticStatus.professionallyDiagnosed,
        ),
        UserConditionEntry(
          condition: ConditionType.sleepDifficulties,
          status: DiagnosticStatus.selfIdentifiedExploring,
        ),
      ],
      createdAt: today.subtract(const Duration(days: 20)),
      updatedAt: now,
    );

    // Prior snapshot 14 days ago so "Since Last Visit" diff renders immediately
    await sim.syncPatientSnapshot(
      patientId: yasmineId,
      traces: yasmineBaselineTraces,
      cases: const [],
      symptomReports: const [],
      profile: yasmineProfile,
      now: today.subtract(const Duration(days: 14)),
    );

    final yasmineCases = [
      CaseModel(
        id: 'seed_yasmine_case_1',
        userId: yasmineId,
        caseNumber: 'SESSION 01',
        title: 'Late-night racing ideas after 5h sleep',
        conversationMode: ConversationMode.exploreThought,
        createdAt: today.subtract(const Duration(days: 2)),
        updatedAt: today.subtract(const Duration(days: 1)),
        currentStage: CaseStage.conclusion,
        incidentDescription:
            'Started reorganizing work projects at 01:30 despite feeling physically wired.',
        chain: const ForensicChain(
          trigger: 'Checking work messages after 22:30',
          thought: 'If I do not capture every idea tonight, I will fall behind tomorrow.',
          thoughtLabel: LabelType.assumption,
          emotion: 'Restless / Wired',
          emotionIntensity: 8,
          behavior: 'Stayed awake until 02:30 writing notes',
        ),
        findingsSummary:
            'Sleep dropped below 5h for 4 consecutive nights preceding evening activation.',
        userConclusion:
            'Park ideas in one paper notebook before 21:30 and protect sleep window.',
        emotionTags: const ['restless', 'anxious'],
        isCompleted: true,
        isPrivate: false,
      ),
      CaseModel(
        id: 'seed_yasmine_case_2',
        userId: yasmineId,
        caseNumber: 'SESSION 02',
        title: 'Morning irritability after short night',
        conversationMode: ConversationMode.exploreThought,
        createdAt: today.subtract(const Duration(days: 1)),
        updatedAt: today.subtract(const Duration(hours: 6)),
        currentStage: CaseStage.conclusion,
        incidentDescription: 'Snapped during morning standup after 4.8h sleep.',
        chain: const ForensicChain(
          trigger: 'Unexpected schedule change at 08:45',
          thought: 'Everyone is slowing me down on purpose.',
          thoughtLabel: LabelType.interpretation,
          emotion: 'Annoyed / On edge',
          emotionIntensity: 7,
          behavior: 'Stepped away for 10 minutes before replying',
        ),
        findingsSummary:
            'Short sleep amplified threat sensitivity; brief pause prevented escalation.',
        userConclusion: 'Delay non-urgent replies until after lunch on low-sleep days.',
        emotionTags: const ['annoyed'],
        isCompleted: true,
        isPrivate: false,
      ),
      CaseModel(
        id: 'seed_yasmine_private',
        userId: yasmineId,
        caseNumber: 'SESSION 03',
        title: 'Personal family boundary (private)',
        conversationMode: ConversationMode.exploreThought,
        createdAt: today.subtract(const Duration(days: 1)),
        updatedAt: today.subtract(const Duration(days: 1)),
        currentStage: CaseStage.conclusion,
        incidentDescription: 'Private family boundary reflection.',
        isCompleted: true,
        isPrivate: true,
      ),
    ];

    final yasmineSymptoms = [
      SymptomReport(
        id: 'seed_yasmine_sym_1',
        symptomIds: const ['sym_racing_thoughts', 'sym_sleep_reduction'],
        intensity: 8,
        onset: 'few_days',
        somaticLocation: 'chest',
        contextTrigger: 'work_academic',
        copingStrategiesTried: const ['20-minute offline walk', 'Dimmed lights'],
        stabilizingStrategy: 'Screens off at 21:30',
        createdAt: today.subtract(const Duration(days: 1)),
      ),
    ];

    final yasminePreVisit = PreVisitAgenda(
      selectedTopics: const ['Sleep shifts', 'Medication questions'],
      patientQuestion:
          'Why does my energy spike late at night after a 5h sleep?',
      whatHelpedRecently: '20-minute offline walk after leaving the desk',
      focusPlanFeedback: 'helpful',
      updatedAt: now.subtract(const Duration(hours: 3)),
    );

    final yasmineLatestPacket = await sim.syncPatientSnapshot(
      patientId: yasmineId,
      traces: [...yasmineBaselineTraces, ...yasmineRecentTraces],
      cases: yasmineCases,
      symptomReports: yasmineSymptoms,
      profile: yasmineProfile,
      preVisitAgenda: yasminePreVisit,
      now: now.subtract(const Duration(hours: 2)),
    );

    if (yasmineLatestPacket != null) {
      await clin.upsertPatient(
        ClinicianPatientRecord(
          patientId: yasmineId,
          displayName: 'Yasmine K.',
          importedAt: today.subtract(const Duration(days: 20)),
          lastSyncedAt: now.subtract(const Duration(hours: 2)),
          latestPacket: yasmineLatestPacket,
          clinicianNotes: [
            ClinicianSessionNote(
              id: 'seed_note_yasmine_1',
              createdAt: today.subtract(const Duration(days: 14)),
              updatedAt: today.subtract(const Duration(days: 14)),
              category: ClinicianNoteCategory.plan,
              content:
                  'Monitor sleep duration vs evening cognitive activation; review Lamotrigine tolerance at next visit.',
            ),
            ClinicianSessionNote(
              id: 'seed_note_yasmine_2',
              createdAt: today.subtract(const Duration(days: 3)),
              updatedAt: today.subtract(const Duration(days: 3)),
              category: ClinicianNoteCategory.assessment,
              content:
                  'Early sleep contraction (<5h) noted; patient using notebook offloading before 21:30.',
            ),
          ],
          clinicalRecord: ClinicianClinicalRecord(
            dateOfBirth: DateTime(1996, 4, 18),
            biologicalSex: 'Female',
            phone: '+216 52 104 881',
            clinicFileNumber: 'MND-2026-014',
            diagnoses: [
              ClinicianDiagnosisEntry(
                id: 'dx_yas_1',
                label: 'Bipolar II Disorder',
                code: 'F31.81',
                certainty: DiagnosisCertainty.working,
                status: DiagnosisStatus.active,
                documentedAt: today.subtract(const Duration(days: 20)),
              ),
            ],
            medications: [
              ClinicianMedicationEntry(
                id: 'med_yas_1',
                name: 'Lamotrigine',
                dosage: '100 mg',
                frequency: 'Once daily (evening)',
                startedAt: today.subtract(const Duration(days: 45)),
                status: MedicationStatus.active,
              ),
            ],
            allergies: const [
              ClinicianAllergyEntry(
                id: 'alg_yas_1',
                substance: 'Penicillin',
                reaction: 'Urticarial rash',
                severity: AllergySeverity.moderate,
              ),
            ],
            updatedAt: today.subtract(const Duration(days: 3)),
          ),
        ),
        overwriteNotes: true,
        overwriteClinicalRecord: true,
      );
    }

    await sim.pushFocusPlanToPatient(
      doctorId: doc.doctorId,
      patientId: yasmineId,
      plan: PostVisitFocusPlan(
        planId: 'plan_yasmine_1',
        clinicianName: doc.displayName,
        clinicName: doc.clinicName,
        createdAt: today.subtract(const Duration(days: 14)),
        followUpDate: today.add(const Duration(days: 7)),
        focusItems: const [
          FocusGoalItem(
            id: 'g1',
            title: 'Protect 22:30 lights-out window',
            isCompleted: true,
          ),
          FocusGoalItem(
            id: 'g2',
            title: 'Note early signs of late-evening activation',
          ),
        ],
        observationCue: 'Check sleep hours before morning coffee.',
      ),
    );
    seeded.add(
      SeededTestUserSummary(
        patientId: yasmineId,
        displayName: 'Yasmine K.',
        loginIdentifier: 'yasmine.k',
        pin: '111222',
        stateSummary: 'Active · Escalating shifts · Visit diff · Full chart',
      ),
    );

    // -------------------------------------------------------------------------
    // 2. Mehdi T. — Active, Stabilizing/Improving, NKA, Reviewed
    // -------------------------------------------------------------------------
    final mehdiProv = await sim.createPatientAccount(
      doctorId: doc.doctorId,
      clinicId: doc.effectiveClinicCode,
      doctorName: doc.displayName,
      clinicName: doc.clinicName,
      displayName: 'Mehdi T.',
      loginIdentifier: 'mehdi.t',
      ageRange: '35-44',
      preferredLanguage: 'fr',
      clinicianLanguage: 'fr',
      assignedTrackIds: [ClinicalTrack.anxietyPanic.id],
      customConditions: const ['Generalized Anxiety Disorder'],
      assignedCareTier: CareIntensityTier.steady,
      trackMedicationCheck: true,
      customTempPin: '222333',
      now: today.subtract(const Duration(days: 18)),
    );
    await sim.signInWithCredentials(
      identifier: 'mehdi.t',
      pinOrPassword: '222333',
    );
    final mehdiId = mehdiProv.account.patientId;

    final mehdiPriorTraces = _buildDailyTraces(
      userId: mehdiId,
      today: today,
      daysBackStart: 17,
      daysBackEnd: 8,
      morningMood: 'anxious',
      morningIntensity: 7,
      eveningMood: 'anxious',
      eveningIntensity: 7,
      sleepHours: 6.1,
      energy: 4,
      anxiety: 7,
      tags: const ['high_workload'],
    );
    final mehdiRecentTraces = _buildDailyTraces(
      userId: mehdiId,
      today: today,
      daysBackStart: 7,
      daysBackEnd: 0,
      morningMood: 'calm',
      morningIntensity: 3,
      eveningMood: 'good',
      eveningIntensity: 3,
      sleepHours: 7.4,
      energy: 7,
      anxiety: 3,
      tags: const ['routine_kept', 'physical_movement'],
    );
    await sim.syncPatientSnapshot(
      patientId: mehdiId,
      traces: mehdiPriorTraces,
      cases: const [],
      symptomReports: const [],
      now: today.subtract(const Duration(days: 14)),
    );
    final mehdiPacket = await sim.syncPatientSnapshot(
      patientId: mehdiId,
      traces: [...mehdiPriorTraces, ...mehdiRecentTraces],
      cases: [
        CaseModel(
          id: 'seed_mehdi_case_1',
          userId: mehdiId,
          caseNumber: 'SESSION 01',
          title: 'Afternoon walk eased anticipatory worry',
          conversationMode: ConversationMode.exploreThought,
          createdAt: today.subtract(const Duration(days: 4)),
          updatedAt: today.subtract(const Duration(days: 3)),
          currentStage: CaseStage.conclusion,
          incidentDescription: 'Felt anticipatory dread before afternoon meeting; took a 20-minute walk.',
          findingsSummary:
              'Physical movement consistently lowered somatic tension within 25 minutes.',
          userConclusion: 'Keep a 20-minute walk before 18:00 on busy days.',
          emotionTags: const ['calm', 'relieved'],
          isCompleted: true,
          isPrivate: false,
        ),
      ],
      symptomReports: const [],
      preVisitAgenda: PreVisitAgenda(
        selectedTopics: const ['Review what helped', 'Follow-up'],
        whatHelpedRecently: 'Consistent 23:00 sleep routine and morning walks',
        focusPlanFeedback: 'helpful',
        updatedAt: today.subtract(const Duration(days: 1)),
      ),
      now: today.subtract(const Duration(days: 1)),
    );
    if (mehdiPacket != null) {
      await clin.upsertPatient(
        ClinicianPatientRecord(
          patientId: mehdiId,
          displayName: 'Mehdi T.',
          importedAt: today.subtract(const Duration(days: 18)),
          lastSyncedAt: today.subtract(const Duration(days: 1)),
          reviewedAt: now.subtract(const Duration(hours: 12)),
          latestPacket: mehdiPacket,
          clinicianNotes: [
            ClinicianSessionNote(
              id: 'seed_note_mehdi_1',
              createdAt: today.subtract(const Duration(days: 1)),
              updatedAt: today.subtract(const Duration(days: 1)),
              category: ClinicianNoteCategory.objective,
              content:
                  'Steady improvement across 14 days; anxiety down from 7/10 to 3/10 with improved sleep continuity.',
            ),
          ],
          clinicalRecord: ClinicianClinicalRecord(
            dateOfBirth: DateTime(1986, 11, 2),
            biologicalSex: 'Male',
            clinicFileNumber: 'MND-2026-009',
            noKnownAllergies: true,
            diagnoses: [
              ClinicianDiagnosisEntry(
                id: 'dx_meh_1',
                label: 'Generalized Anxiety Disorder',
                code: 'F41.1',
                certainty: DiagnosisCertainty.confirmed,
                status: DiagnosisStatus.active,
                documentedAt: today.subtract(const Duration(days: 18)),
              ),
            ],
            medications: [
              ClinicianMedicationEntry(
                id: 'med_meh_1',
                name: 'Sertraline',
                dosage: '50 mg',
                frequency: 'Once daily (morning)',
                startedAt: today.subtract(const Duration(days: 60)),
                status: MedicationStatus.active,
              ),
            ],
            updatedAt: today.subtract(const Duration(days: 1)),
          ),
        ),
        overwriteNotes: true,
        overwriteClinicalRecord: true,
      );
    }
    seeded.add(
      SeededTestUserSummary(
        patientId: mehdiId,
        displayName: 'Mehdi T.',
        loginIdentifier: 'mehdi.t',
        pin: '222333',
        stateSummary: 'Active · Improving · NKA · Reviewed',
      ),
    );

    // -------------------------------------------------------------------------
    // 3. Salma R. — Active, Unreviewed Urgent + Somatic Panic + Safety Alert
    // -------------------------------------------------------------------------
    final salmaProv = await sim.createPatientAccount(
      doctorId: doc.doctorId,
      clinicId: doc.effectiveClinicCode,
      doctorName: doc.displayName,
      clinicName: doc.clinicName,
      displayName: 'Salma R.',
      loginIdentifier: 'salma.r',
      ageRange: '18-24',
      preferredLanguage: 'ar',
      clinicianLanguage: 'fr',
      assignedTrackIds: [
        ClinicalTrack.anxietyPanic.id,
        ClinicalTrack.dissociativeSomatic.id,
      ],
      customConditions: const ['Panic Disorder'],
      assignedCareTier: CareIntensityTier.closerCare,
      customTempPin: '333444',
      now: today.subtract(const Duration(days: 10)),
    );
    await sim.signInWithCredentials(
      identifier: 'salma.r',
      pinOrPassword: '333444',
    );
    final salmaId = salmaProv.account.patientId;

    final salmaTraces = [
      ..._buildDailyTraces(
        userId: salmaId,
        today: today,
        daysBackStart: 10,
        daysBackEnd: 3,
        morningMood: 'calm',
        morningIntensity: 4,
        eveningMood: 'restless',
        eveningIntensity: 5,
        sleepHours: 7.1,
        energy: 6,
        anxiety: 4,
        tags: const ['routine_kept'],
      ),
      ..._buildDailyTraces(
        userId: salmaId,
        today: today,
        daysBackStart: 2,
        daysBackEnd: 0,
        morningMood: 'anxious',
        morningIntensity: 8,
        eveningMood: 'anxious',
        eveningIntensity: 9,
        sleepHours: 5.3,
        energy: 3,
        anxiety: 9,
        tags: const ['high_workload', 'social_stress'],
      ),
    ];

    final salmaPacket = await sim.syncPatientSnapshot(
      patientId: salmaId,
      traces: salmaTraces,
      cases: [
        CaseModel(
          id: 'seed_salma_case_1',
          userId: salmaId,
          caseNumber: 'SESSION 01',
          title: 'Sudden chest tightness in crowded tram',
          conversationMode: ConversationMode.exploreThought,
          createdAt: today.subtract(const Duration(days: 1)),
          updatedAt: now.subtract(const Duration(hours: 1)),
          currentStage: CaseStage.conclusion,
          incidentDescription: 'Sudden chest tightness and dizziness in crowded tram.',
          findingsSummary:
              'Acute somatic surge peaked within 10 minutes and subsided after stepping off.',
          userConclusion: 'Use paced 4-6 breathing and sit near exit if needed.',
          emotionTags: const ['anxious', 'overwhelmed'],
          isCompleted: true,
          isPrivate: false,
          isPausedForSafety: true,
        ),
      ],
      symptomReports: [
        SymptomReport(
          id: 'seed_salma_sym_1',
          symptomIds: const ['sym_chest_tightness', 'sym_breathlessness'],
          intensity: 9,
          onset: 'sudden',
          somaticLocation: 'chest',
          contextTrigger: 'commute_crowd',
          copingStrategiesTried: const ['Paced breathing'],
          stabilizingStrategy: 'Stepped onto platform bench and drank water',
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ],
      preVisitAgenda: PreVisitAgenda(
        selectedTopics: const ['Evening dips', 'Symptom review'],
        patientQuestion: 'How do I tell a panic surge apart from a heart issue?',
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      now: now.subtract(const Duration(minutes: 45)),
    );
    if (salmaPacket != null) {
      await clin.upsertPatient(
        ClinicianPatientRecord(
          patientId: salmaId,
          displayName: 'Salma R.',
          importedAt: today.subtract(const Duration(days: 10)),
          lastSyncedAt: now.subtract(const Duration(minutes: 45)),
          latestPacket: salmaPacket,
          clinicalRecord: ClinicianClinicalRecord(
            dateOfBirth: DateTime(2004, 7, 12),
            biologicalSex: 'Female',
            diagnoses: [
              ClinicianDiagnosisEntry(
                id: 'dx_sal_1',
                label: 'Panic Disorder',
                code: 'F41.0',
                certainty: DiagnosisCertainty.working,
                status: DiagnosisStatus.active,
                documentedAt: today.subtract(const Duration(days: 10)),
              ),
            ],
            medications: [
              ClinicianMedicationEntry(
                id: 'med_sal_1',
                name: 'Propranolol',
                dosage: '10 mg',
                frequency: 'As needed (PRN)',
                startedAt: today.subtract(const Duration(days: 10)),
                status: MedicationStatus.active,
              ),
            ],
            allergies: const [
              ClinicianAllergyEntry(
                id: 'alg_sal_1',
                substance: 'Ibuprofen',
                reaction: 'Gastric irritation',
                severity: AllergySeverity.mild,
              ),
            ],
            updatedAt: today.subtract(const Duration(days: 5)),
          ),
        ),
        overwriteClinicalRecord: true,
      );
    }
    seeded.add(
      SeededTestUserSummary(
        patientId: salmaId,
        displayName: 'Salma R.',
        loginIdentifier: 'salma.r',
        pin: '333444',
        stateSummary: 'Active · AR · Unreviewed · Safety alert',
      ),
    );

    // -------------------------------------------------------------------------
    // 4. Amine B. — Paused Access (ClinicAccountStatus.paused)
    // -------------------------------------------------------------------------
    final amineProv = await sim.createPatientAccount(
      doctorId: doc.doctorId,
      clinicId: doc.effectiveClinicCode,
      doctorName: doc.displayName,
      clinicName: doc.clinicName,
      displayName: 'Amine B.',
      loginIdentifier: 'amine.b',
      ageRange: '45-54',
      preferredLanguage: 'fr',
      clinicianLanguage: 'fr',
      assignedTrackIds: [ClinicalTrack.depressiveSpectrum.id],
      customConditions: const ['Major Depressive Disorder'],
      assignedCareTier: CareIntensityTier.steady,
      customTempPin: '444555',
      now: today.subtract(const Duration(days: 25)),
    );
    await sim.signInWithCredentials(
      identifier: 'amine.b',
      pinOrPassword: '444555',
    );
    final amineId = amineProv.account.patientId;
    final aminePacket = await sim.syncPatientSnapshot(
      patientId: amineId,
      traces: _buildDailyTraces(
        userId: amineId,
        today: today,
        daysBackStart: 12,
        daysBackEnd: 4,
        morningMood: 'sad',
        morningIntensity: 6,
        eveningMood: 'calm',
        eveningIntensity: 4,
        sleepHours: 7.9,
        energy: 4,
        anxiety: 3,
        tags: const ['routine_kept'],
      ),
      cases: const [],
      symptomReports: const [],
      now: today.subtract(const Duration(days: 4)),
    );
    await sim.setAccountStatus(
      doctorId: doc.doctorId,
      patientId: amineId,
      status: ClinicAccountStatus.paused,
    );
    if (aminePacket != null) {
      await clin.upsertPatient(
        ClinicianPatientRecord(
          patientId: amineId,
          displayName: 'Amine B.',
          importedAt: today.subtract(const Duration(days: 25)),
          lastSyncedAt: today.subtract(const Duration(days: 4)),
          reviewedAt: today.subtract(const Duration(days: 4)),
          latestPacket: aminePacket,
          clinicianNotes: [
            ClinicianSessionNote(
              id: 'seed_note_amine_1',
              createdAt: today.subtract(const Duration(days: 4)),
              updatedAt: today.subtract(const Duration(days: 4)),
              category: ClinicianNoteCategory.general,
              content:
                  'Access temporarily paused at patient request until next quarterly follow-up.',
            ),
          ],
          clinicalRecord: ClinicianClinicalRecord(
            diagnoses: [
              ClinicianDiagnosisEntry(
                id: 'dx_ami_1',
                label: 'Major Depressive Disorder',
                code: 'F33.1',
                certainty: DiagnosisCertainty.confirmed,
                status: DiagnosisStatus.active,
                documentedAt: today.subtract(const Duration(days: 25)),
              ),
            ],
            medications: [
              ClinicianMedicationEntry(
                id: 'med_ami_1',
                name: 'Escitalopram',
                dosage: '10 mg',
                frequency: 'Once daily (morning)',
                startedAt: today.subtract(const Duration(days: 90)),
                status: MedicationStatus.active,
              ),
            ],
            updatedAt: today.subtract(const Duration(days: 4)),
          ),
        ),
        overwriteNotes: true,
        overwriteClinicalRecord: true,
      );
    }
    seeded.add(
      SeededTestUserSummary(
        patientId: amineId,
        displayName: 'Amine B.',
        loginIdentifier: 'amine.b',
        pin: '444555',
        stateSummary: 'Paused access · Historical chart + notes',
      ),
    );

    // -------------------------------------------------------------------------
    // 5. Ines M. — Pending First Login (Awaiting onboarding)
    // -------------------------------------------------------------------------
    final inesProv = await sim.createPatientAccount(
      doctorId: doc.doctorId,
      clinicId: doc.effectiveClinicCode,
      doctorName: doc.displayName,
      clinicName: doc.clinicName,
      displayName: 'Ines M.',
      loginIdentifier: 'ines.m',
      ageRange: '25-34',
      preferredLanguage: 'en',
      clinicianLanguage: 'fr',
      assignedTrackIds: [
        ClinicalTrack.sleepWake.id,
        ClinicalTrack.emotionRegulation.id,
      ],
      customConditions: const ['Chronic Insomnia'],
      assignedCareTier: CareIntensityTier.steady,
      simpleModeEnabled: true,
      customTempPin: '555666',
      now: now.subtract(const Duration(hours: 5)),
    );
    seeded.add(
      SeededTestUserSummary(
        patientId: inesProv.account.patientId,
        displayName: 'Ines M.',
        loginIdentifier: 'ines.m',
        pin: '555666',
        stateSummary: 'Pending first login · Ready for patient PIN/QR test',
      ),
    );

    // -------------------------------------------------------------------------
    // 6. Karim D. — Active, Minimal Consent Scope (Mood & Sleep only)
    // -------------------------------------------------------------------------
    final karimProv = await sim.createPatientAccount(
      doctorId: doc.doctorId,
      clinicId: doc.effectiveClinicCode,
      doctorName: doc.displayName,
      clinicName: doc.clinicName,
      displayName: 'Karim D.',
      loginIdentifier: 'karim.d',
      ageRange: '55-64',
      preferredLanguage: 'fr',
      clinicianLanguage: 'fr',
      assignedTrackIds: [ClinicalTrack.generalWellness.id],
      assignedCareTier: CareIntensityTier.steady,
      customTempPin: '666777',
      now: today.subtract(const Duration(days: 12)),
    );
    await sim.signInWithCredentials(
      identifier: 'karim.d',
      pinOrPassword: '666777',
    );
    final karimId = karimProv.account.patientId;
    await sim.syncPatientSnapshot(
      patientId: karimId,
      traces: _buildDailyTraces(
        userId: karimId,
        today: today,
        daysBackStart: 10,
        daysBackEnd: 0,
        morningMood: 'calm',
        morningIntensity: 3,
        eveningMood: 'good',
        eveningIntensity: 3,
        sleepHours: 7.8,
        energy: 7,
        anxiety: 2,
        tags: const ['sleep_consistent'],
      ),
      cases: const [],
      symptomReports: const [],
      consentScope: const ClinicalConsentScope(
        windowDays: 30,
        includeMoodMetrics: true,
        includeSleepEnergyAnxiety: true,
        includePersonalNotes: false,
        includeSharedCases: false,
        includeSymptomReports: false,
        includePsychologicalProfile: false,
        includePreVisitAgenda: false,
      ),
      now: today.subtract(const Duration(days: 2)),
    );
    seeded.add(
      SeededTestUserSummary(
        patientId: karimId,
        displayName: 'Karim D.',
        loginIdentifier: 'karim.d',
        pin: '666777',
        stateSummary: 'Active · Minimal consent (notes & cases hidden)',
      ),
    );

    return seeded;
  }

  static List<MindTraceModel> _buildDailyTraces({
    required String userId,
    required DateTime today,
    required int daysBackStart,
    required int daysBackEnd,
    required String morningMood,
    required int morningIntensity,
    required String eveningMood,
    required int eveningIntensity,
    required double sleepHours,
    required int energy,
    required int anxiety,
    required List<String> tags,
  }) {
    final list = <MindTraceModel>[];
    for (var d = daysBackStart; d >= daysBackEnd; d--) {
      final day = today.subtract(Duration(days: d));
      final morningTs = DateTime(day.year, day.month, day.day, 8, 30);
      list.add(
        MindTraceModel(
          id: '${userId}_m_$d',
          userId: userId,
          date: morningTs,
          overallMood: morningMood,
          selectedEmotions: [morningMood],
          moodIntensity: morningIntensity,
          energyLevel: energy,
          anxietyLevel: anxiety,
          sleepHours: sleepHours,
          contextTags: tags,
          createdAt: morningTs,
          updatedAt: morningTs,
        ),
      );
      if (d <= 6) {
        final eveningTs = DateTime(day.year, day.month, day.day, 20, 15);
        list.add(
          MindTraceModel(
            id: '${userId}_e_$d',
            userId: userId,
            date: eveningTs,
            overallMood: eveningMood,
            selectedEmotions: [eveningMood],
            moodIntensity: eveningIntensity,
            energyLevel: (energy - 1).clamp(1, 10),
            anxietyLevel: anxiety,
            sleepHours: sleepHours,
            contextTags: tags,
            createdAt: eveningTs,
            updatedAt: eveningTs,
          ),
        );
      }
    }
    return list;
  }
}
