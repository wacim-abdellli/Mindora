import '../../../app/localization/app_strings.dart';
import '../../../app/localization/mind_formatters.dart';
import '../../insights/data/pattern_awareness_service.dart';
import '../../insights/domain/pattern_divergence_model.dart';
import '../../insights/domain/personal_baseline_model.dart';
import '../../investigation/domain/case_model.dart';
import '../../mind_trace/domain/mind_trace_model.dart';
import '../../observatory/domain/symptom_report.dart';
import '../../profile/domain/psychological_profile_model.dart';
import 'clinician_clinical_record.dart';
import 'visit_diff_model.dart';

export 'clinician_clinical_record.dart';

/// Active workspace mode for the two-sided Mindora platform.
enum AppWorkspaceRole {
  patient,
  clinician;

  static AppWorkspaceRole fromString(String? raw) {
    return raw == 'clinician'
        ? AppWorkspaceRole.clinician
        : AppWorkspaceRole.patient;
  }
}

/// SOAP-lite categorization for private clinician consultation notes.
enum ClinicianNoteCategory {
  subjective,
  objective,
  assessment,
  plan,
  general;

  String get shortCode {
    switch (this) {
      case ClinicianNoteCategory.subjective:
        return 'S';
      case ClinicianNoteCategory.objective:
        return 'O';
      case ClinicianNoteCategory.assessment:
        return 'A';
      case ClinicianNoteCategory.plan:
        return 'P';
      case ClinicianNoteCategory.general:
        return 'G';
    }
  }

  String localizedLabel(AppStrings strings) {
    if (strings.isArabic) {
      switch (this) {
        case ClinicianNoteCategory.subjective:
          return 'معطى ذاتي (S)';
        case ClinicianNoteCategory.objective:
          return 'ملاحظة موضوعية (O)';
        case ClinicianNoteCategory.assessment:
          return 'تقييم سريري (A)';
        case ClinicianNoteCategory.plan:
          return 'متابعة / خطة (P)';
        case ClinicianNoteCategory.general:
          return 'ملاحظة عامة';
      }
    }
    if (strings.isFrench) {
      switch (this) {
        case ClinicianNoteCategory.subjective:
          return 'Subjectif (S)';
        case ClinicianNoteCategory.objective:
          return 'Objectif (O)';
        case ClinicianNoteCategory.assessment:
          return 'Évaluation (A)';
        case ClinicianNoteCategory.plan:
          return 'Suivi / Plan (P)';
        case ClinicianNoteCategory.general:
          return 'Général';
      }
    }
    switch (this) {
      case ClinicianNoteCategory.subjective:
        return 'Subjective (S)';
      case ClinicianNoteCategory.objective:
        return 'Objective (O)';
      case ClinicianNoteCategory.assessment:
        return 'Assessment (A)';
      case ClinicianNoteCategory.plan:
        return 'Plan (P)';
      case ClinicianNoteCategory.general:
        return 'General';
    }
  }

  static ClinicianNoteCategory fromString(String? raw) {
    return ClinicianNoteCategory.values.firstWhere(
      (c) => c.name == raw,
      orElse: () => ClinicianNoteCategory.general,
    );
  }
}

/// Granular patient consent contract governing what enters a clinical sync packet.
class ClinicalConsentScope {
  const ClinicalConsentScope({
    this.windowDays = 30,
    this.includeMoodMetrics = true,
    this.includeSleepEnergyAnxiety = true,
    this.includePersonalNotes = false,
    this.includeSharedCases = true,
    this.includeSymptomReports = true,
    this.includePsychologicalProfile = false,
    this.includePreVisitAgenda = true,
  });

  final int windowDays;
  final bool includeMoodMetrics;
  final bool includeSleepEnergyAnxiety;
  final bool includePersonalNotes;
  final bool includeSharedCases;
  final bool includeSymptomReports;
  final bool includePsychologicalProfile;
  final bool includePreVisitAgenda;

  ClinicalConsentScope copyWith({
    int? windowDays,
    bool? includeMoodMetrics,
    bool? includeSleepEnergyAnxiety,
    bool? includePersonalNotes,
    bool? includeSharedCases,
    bool? includeSymptomReports,
    bool? includePsychologicalProfile,
    bool? includePreVisitAgenda,
  }) {
    return ClinicalConsentScope(
      windowDays: windowDays ?? this.windowDays,
      includeMoodMetrics: includeMoodMetrics ?? this.includeMoodMetrics,
      includeSleepEnergyAnxiety:
          includeSleepEnergyAnxiety ?? this.includeSleepEnergyAnxiety,
      includePersonalNotes: includePersonalNotes ?? this.includePersonalNotes,
      includeSharedCases: includeSharedCases ?? this.includeSharedCases,
      includeSymptomReports:
          includeSymptomReports ?? this.includeSymptomReports,
      includePsychologicalProfile:
          includePsychologicalProfile ?? this.includePsychologicalProfile,
      includePreVisitAgenda:
          includePreVisitAgenda ?? this.includePreVisitAgenda,
    );
  }

  Map<String, dynamic> toJson() => {
    'windowDays': windowDays,
    'includeMoodMetrics': includeMoodMetrics,
    'includeSleepEnergyAnxiety': includeSleepEnergyAnxiety,
    'includePersonalNotes': includePersonalNotes,
    'includeSharedCases': includeSharedCases,
    'includeSymptomReports': includeSymptomReports,
    'includePsychologicalProfile': includePsychologicalProfile,
    'includePreVisitAgenda': includePreVisitAgenda,
  };

  factory ClinicalConsentScope.fromJson(Map<String, dynamic> json) {
    return ClinicalConsentScope(
      windowDays: (json['windowDays'] as num?)?.toInt() ?? 30,
      includeMoodMetrics: json['includeMoodMetrics'] as bool? ?? true,
      includeSleepEnergyAnxiety:
          json['includeSleepEnergyAnxiety'] as bool? ?? true,
      includePersonalNotes: json['includePersonalNotes'] as bool? ?? false,
      includeSharedCases: json['includeSharedCases'] as bool? ?? true,
      includeSymptomReports: json['includeSymptomReports'] as bool? ?? true,
      includePsychologicalProfile:
          json['includePsychologicalProfile'] as bool? ?? false,
      includePreVisitAgenda: json['includePreVisitAgenda'] as bool? ?? true,
    );
  }

  static const Set<String> structuredTrackKeys = <String>{
    'motor_speed',
    'routine_adherence',
    'track_loop_load',
    'track_urge_response',
    'track_anhedonia',
    'track_felt_safety',
    'track_focus_flow',
    'track_sensory_load',
    'track_emotion_wave',
    'track_presence',
    'track_urge_wave',
    'track_day_spark',
    'track_panic_episodes',
    'track_nightmares',
    'track_medication_taken',
  };

  /// Enforces consent boundaries consistently on any [MindTraceModel].
  MindTraceModel sanitizeTrace(MindTraceModel t) {
    var cleaned = t;
    if (!includePersonalNotes) {
      final safeDynamic = <String, String>{
        for (final entry in cleaned.dynamicAnswers.entries)
          if (includeSleepEnergyAnxiety &&
              structuredTrackKeys.contains(entry.key))
            entry.key: entry.value,
      };
      cleaned = cleaned.copyWith(
        clearJournalText: true,
        clearSituation: true,
        clearBehavioralResponse: true,
        clearAiReflection: true,
        clearVoiceNotePath: true,
        dynamicAnswers: safeDynamic,
        investigationAnswers: const {},
        clearSymptomsAndExperiences: !includeSymptomReports,
      );
    }
    if (!includeSleepEnergyAnxiety) {
      cleaned = cleaned.copyWith(
        clearSleepHours: true,
        clearSleepQuality: true,
        clearEnergyLevel: true,
        clearAnxietyLevel: true,
        clearPhysicalTension: true,
        clearPanicEpisodes: true,
        clearNightmareLevel: true,
        clearMedicationTaken: true,
        dynamicAnswers: includePersonalNotes ? cleaned.dynamicAnswers : const {},
        contextTags: const [],
      );
    }
    return cleaned;
  }
}

/// Optional options-first patient pre-visit preparation attached to a sync packet.
class PreVisitAgenda {
  const PreVisitAgenda({
    this.selectedTopics = const [],
    this.patientQuestion = '',
    this.whatHelpedRecently = '',
    this.focusPlanFeedback = '',
    required this.updatedAt,
  });

  final List<String> selectedTopics;
  final String patientQuestion;
  final String whatHelpedRecently;
  final String focusPlanFeedback;
  final DateTime updatedAt;

  bool get isEmpty =>
      selectedTopics.isEmpty &&
      patientQuestion.trim().isEmpty &&
      whatHelpedRecently.trim().isEmpty &&
      focusPlanFeedback.trim().isEmpty;

  PreVisitAgenda copyWith({
    List<String>? selectedTopics,
    String? patientQuestion,
    String? whatHelpedRecently,
    String? focusPlanFeedback,
    DateTime? updatedAt,
  }) {
    return PreVisitAgenda(
      selectedTopics: selectedTopics ?? this.selectedTopics,
      patientQuestion: patientQuestion ?? this.patientQuestion,
      whatHelpedRecently: whatHelpedRecently ?? this.whatHelpedRecently,
      focusPlanFeedback: focusPlanFeedback ?? this.focusPlanFeedback,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'selectedTopics': selectedTopics,
    'patientQuestion': patientQuestion,
    'whatHelpedRecently': whatHelpedRecently,
    'focusPlanFeedback': focusPlanFeedback,
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory PreVisitAgenda.fromJson(Map<String, dynamic> json) {
    return PreVisitAgenda(
      selectedTopics:
          (json['selectedTopics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      patientQuestion: json['patientQuestion'] as String? ?? '',
      whatHelpedRecently: json['whatHelpedRecently'] as String? ?? '',
      focusPlanFeedback: json['focusPlanFeedback'] as String? ?? '',
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Versioned, consent-scoped handoff bundle sent from patient to psychiatrist.
///
/// Hard Privacy Rule: `isPrivate == true` cases are stripped both on construction
/// and defensively inside [ClinicianSyncPacket.fromJson].
class ClinicianSyncPacket {
  const ClinicianSyncPacket({
    this.schemaVersion = 1,
    required this.packetId,
    required this.generatedAt,
    required this.patientDisplayName,
    required this.patientAnonymousId,
    required this.consentScope,
    this.traces = const [],
    this.sharedCases = const [],
    this.symptomReports = const [],
    this.profileSnapshot,
    this.preVisitAgenda,
    this.integrityHash = '',
  });

  final int schemaVersion;
  final String packetId;
  final DateTime generatedAt;
  final String patientDisplayName;
  final String patientAnonymousId;
  final ClinicalConsentScope consentScope;
  final List<MindTraceModel> traces;
  final List<CaseModel> sharedCases;
  final List<SymptomReport> symptomReports;
  final PsychologicalProfileModel? profileSnapshot;
  final PreVisitAgenda? preVisitAgenda;
  final String integrityHash;

  ClinicianSyncPacket copyWith({
    int? schemaVersion,
    String? packetId,
    DateTime? generatedAt,
    String? patientDisplayName,
    String? patientAnonymousId,
    ClinicalConsentScope? consentScope,
    List<MindTraceModel>? traces,
    List<CaseModel>? sharedCases,
    List<SymptomReport>? symptomReports,
    PsychologicalProfileModel? profileSnapshot,
    bool clearProfileSnapshot = false,
    PreVisitAgenda? preVisitAgenda,
    bool clearPreVisitAgenda = false,
    String? integrityHash,
  }) {
    return ClinicianSyncPacket(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      packetId: packetId ?? this.packetId,
      generatedAt: generatedAt ?? this.generatedAt,
      patientDisplayName: patientDisplayName ?? this.patientDisplayName,
      patientAnonymousId: patientAnonymousId ?? this.patientAnonymousId,
      consentScope: consentScope ?? this.consentScope,
      traces: traces ?? this.traces,
      sharedCases: (sharedCases ?? this.sharedCases)
          .where((c) => !c.isPrivate)
          .toList(growable: false),
      symptomReports: symptomReports ?? this.symptomReports,
      profileSnapshot: clearProfileSnapshot
          ? null
          : (profileSnapshot ?? this.profileSnapshot),
      preVisitAgenda: clearPreVisitAgenda
          ? null
          : (preVisitAgenda ?? this.preVisitAgenda),
      integrityHash: integrityHash ?? this.integrityHash,
    );
  }

  /// Canonical JSON payload (excluding `integrityHash`) for SHA-256 verification.
  Map<String, dynamic> toCanonicalBodyJson() => {
    'schemaVersion': schemaVersion,
    'packetId': packetId,
    'generatedAt': generatedAt.toIso8601String(),
    'patientDisplayName': patientDisplayName,
    'patientAnonymousId': patientAnonymousId,
    'consentScope': consentScope.toJson(),
    'traces': traces.map((t) => t.toJson()).toList(growable: false),
    'sharedCases': sharedCases
        .where((c) => !c.isPrivate)
        .map((c) => c.toJson())
        .toList(growable: false),
    'symptomReports': symptomReports
        .map((r) => r.toJson())
        .toList(growable: false),
    'profileSnapshot': profileSnapshot?.toJson(),
    'preVisitAgenda': preVisitAgenda?.toJson(),
  };

  Map<String, dynamic> toJson() => {
    ...toCanonicalBodyJson(),
    'integrityHash': integrityHash,
  };

  factory ClinicianSyncPacket.fromJson(Map<String, dynamic> json) {
    final scope = json['consentScope'] is Map<String, dynamic>
        ? ClinicalConsentScope.fromJson(
            json['consentScope'] as Map<String, dynamic>,
          )
        : const ClinicalConsentScope();

    final parsedTraces = scope.includeMoodMetrics
        ? ((json['traces'] as List<dynamic>?) ?? const [])
              .map((e) => MindTraceModel.fromJson(e as Map<String, dynamic>))
              .map(scope.sanitizeTrace)
              .toList(growable: false)
        : const <MindTraceModel>[];

    // Hard exclusion of any CaseModel marked private, even from altered JSON.
    final parsedCases = scope.includeSharedCases
        ? ((json['sharedCases'] as List<dynamic>?) ?? const [])
              .map((e) => CaseModel.fromJson(e as Map<String, dynamic>))
              .where((c) => !c.isPrivate)
              .toList(growable: false)
        : const <CaseModel>[];

    final parsedSymptoms = scope.includeSymptomReports
        ? ((json['symptomReports'] as List<dynamic>?) ?? const [])
              .map((e) => SymptomReport.fromJson(e as Map<String, dynamic>))
              .toList(growable: false)
        : const <SymptomReport>[];

    PsychologicalProfileModel? parsedProfile;
    if (scope.includePsychologicalProfile &&
        json['profileSnapshot'] is Map<String, dynamic>) {
      parsedProfile = PsychologicalProfileModel.fromJson(
        json['profileSnapshot'] as Map<String, dynamic>,
      );
      if (!scope.includePersonalNotes) {
        parsedProfile = parsedProfile.copyWith(
          personalIntroduction: '',
          additionalContext: '',
          personalContext: '',
          notesForAiCompanion: '',
          symptomNotes: '',
          customAiDirectives: '',
        );
      }
    }

    final parsedAgenda =
        scope.includePreVisitAgenda &&
            json['preVisitAgenda'] is Map<String, dynamic>
        ? PreVisitAgenda.fromJson(
            json['preVisitAgenda'] as Map<String, dynamic>,
          )
        : null;

    return ClinicianSyncPacket(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      packetId: json['packetId'] as String? ?? 'pkt_unknown',
      generatedAt: json['generatedAt'] != null
          ? DateTime.tryParse(json['generatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      patientDisplayName:
          json['patientDisplayName'] as String? ?? 'Shared Patient',
      patientAnonymousId:
          json['patientAnonymousId'] as String? ?? 'anon_patient',
      consentScope: scope,
      traces: parsedTraces,
      sharedCases: parsedCases,
      symptomReports: parsedSymptoms,
      profileSnapshot: parsedProfile,
      preVisitAgenda: parsedAgenda,
      integrityHash: json['integrityHash'] as String? ?? '',
    );
  }
}

/// Private consultation note kept exclusively inside the clinician workspace.
class ClinicianSessionNote {
  const ClinicianSessionNote({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.category = ClinicianNoteCategory.general,
    required this.content,
  });

  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ClinicianNoteCategory category;
  final String content;

  ClinicianSessionNote copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    ClinicianNoteCategory? category,
    String? content,
  }) {
    return ClinicianSessionNote(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      category: category ?? this.category,
      content: content ?? this.content,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'category': category.name,
    'content': content,
  };

  factory ClinicianSessionNote.fromJson(Map<String, dynamic> json) {
    return ClinicianSessionNote(
      id: json['id'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      category: ClinicianNoteCategory.fromString(json['category'] as String?),
      content: json['content'] as String? ?? '',
    );
  }
}

/// Practitioner identity metadata displayed in Practice settings & EHR headers.
class ClinicianProfile {
  const ClinicianProfile({
    this.doctorId = 'doc_mindora_primary',
    this.displayName = 'Dr. Salma Ben Amor',
    this.specialty = 'Psychiatrist',
    this.clinicName = 'Tunis Mindora Practice',
    this.licenseRef = '',
    this.clinicCode = '',
    this.clinicPhone = '',
    this.clinicAddress = '',
  });

  final String doctorId;
  final String displayName;
  final String specialty;
  final String clinicName;
  final String licenseRef;
  final String clinicCode;
  final String clinicPhone;
  final String clinicAddress;

  /// Returns a crisp, human-readable clinic pairing code for patients, falling back
  /// to a stable code derived from the practitioner/clinic name when unset.
  String get effectiveClinicCode {
    final trimmed = clinicCode.trim();
    if (trimmed.isNotEmpty) return trimmed.toUpperCase();
    final letters = displayName
        .replaceAll(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase())
        .take(3)
        .join();
    final prefix = letters.isEmpty ? 'CLN' : letters;
    final hash = (displayName.length * 17 + clinicName.length * 7) % 90 + 10;
    return 'MIND-$prefix-$hash';
  }

  ClinicianProfile copyWith({
    String? doctorId,
    String? displayName,
    String? specialty,
    String? clinicName,
    String? licenseRef,
    String? clinicCode,
    String? clinicPhone,
    String? clinicAddress,
  }) {
    return ClinicianProfile(
      doctorId: doctorId ?? this.doctorId,
      displayName: displayName ?? this.displayName,
      specialty: specialty ?? this.specialty,
      clinicName: clinicName ?? this.clinicName,
      licenseRef: licenseRef ?? this.licenseRef,
      clinicCode: clinicCode ?? this.clinicCode,
      clinicPhone: clinicPhone ?? this.clinicPhone,
      clinicAddress: clinicAddress ?? this.clinicAddress,
    );
  }

  Map<String, dynamic> toJson() => {
    'doctorId': doctorId,
    'displayName': displayName,
    'specialty': specialty,
    'clinicName': clinicName,
    'licenseRef': licenseRef,
    'clinicCode': clinicCode,
    'clinicPhone': clinicPhone,
    'clinicAddress': clinicAddress,
  };

  factory ClinicianProfile.fromJson(Map<String, dynamic> json) {
    return ClinicianProfile(
      doctorId: json['doctorId'] as String? ?? 'doc_mindora_primary',
      displayName: json['displayName'] as String? ?? 'Dr. Salma Ben Amor',
      specialty: json['specialty'] as String? ?? 'Psychiatrist',
      clinicName: json['clinicName'] as String? ?? 'Tunis Mindora Practice',
      licenseRef: json['licenseRef'] as String? ?? '',
      clinicCode: json['clinicCode'] as String? ?? '',
      clinicPhone: json['clinicPhone'] as String? ?? '',
      clinicAddress: json['clinicAddress'] as String? ?? '',
    );
  }
}

/// Stored clinician dossier for a single imported or demo patient.
class ClinicianPatientRecord {
  const ClinicianPatientRecord({
    required this.patientId,
    required this.displayName,
    this.isDemoCase = false,
    required this.importedAt,
    required this.lastSyncedAt,
    required this.latestPacket,
    this.previousPackets = const [],
    this.clinicianNotes = const [],
    this.clinicalRecord = const ClinicianClinicalRecord(),
    this.reviewedAt,
  });

  final String patientId;
  final String displayName;
  final bool isDemoCase;
  final DateTime importedAt;
  final DateTime lastSyncedAt;
  final ClinicianSyncPacket latestPacket;
  final List<ClinicianSyncPacket> previousPackets;
  final List<ClinicianSessionNote> clinicianNotes;
  final ClinicianClinicalRecord clinicalRecord;
  final DateTime? reviewedAt;

  /// True when any shared (non-private) reflection triggered a Level 2 safety pause.
  bool get hasSafetyPauseAlert =>
      latestPacket.sharedCases.any((c) => !c.isPrivate && c.isPausedForSafety);

  /// Active or in-remission clinician-documented diagnoses.
  List<ClinicianDiagnosisEntry> get activeDiagnoses => clinicalRecord.diagnoses
      .where((d) => d.status != DiagnosisStatus.resolved)
      .toList(growable: false);

  /// Active or tapering clinician-documented medications.
  List<ClinicianMedicationEntry> get activeMedications =>
      clinicalRecord.medications
          .where((m) => m.status != MedicationStatus.stopped)
          .toList(growable: false);

  VisitComparisonDiff? get visitDiff => previousPackets.isEmpty
      ? null
      : VisitComparisonDiff.compute(previousPackets.first, latestPacket);

  PersonalBaseline get baseline => PersonalBaseline.fromTraces(
    latestPacket.traces,
    baselineDays: latestPacket.consentScope.windowDays.clamp(1, 365),
    referenceDate: latestPacket.generatedAt,
  );

  PersonalBaseline get recentBaseline {
    if (latestPacket.traces.isEmpty) {
      return PersonalBaseline.fromTraces(const []);
    }
    final sorted = List<MindTraceModel>.from(latestPacket.traces)
      ..sort((a, b) => b.effectiveTimestamp.compareTo(a.effectiveTimestamp));
    final anchor = sorted.first.date;
    final cutoff = DateTime(
      anchor.year,
      anchor.month,
      anchor.day,
    ).subtract(const Duration(days: 6));
    final recentTraces = sorted
        .where((t) {
          final d = DateTime(t.date.year, t.date.month, t.date.day);
          return !d.isBefore(cutoff);
        })
        .toList(growable: false);
    return PersonalBaseline.fromTraces(
      recentTraces,
      baselineDays: 7,
      referenceDate: anchor,
    );
  }

  /// Last 7 calendar days ending today (or latest trace day if later), keeping
  /// the latest non-null sleep hours & mood per day so a later mood-only check-in
  /// never erases morning sleep logs.
  List<
    ({
      DateTime day,
      double? sleepHours,
      String? moodKey,
      int? moodIntensity,
      int? energyLevel,
    })
  >
  last7DaysTelemetry({DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    var endDay = DateTime(now.year, now.month, now.day);
    if (latestPacket.traces.isNotEmpty) {
      final sorted = List<MindTraceModel>.from(latestPacket.traces)
        ..sort((a, b) => a.effectiveTimestamp.compareTo(b.effectiveTimestamp));
      final latestDate = DateTime(
        sorted.last.date.year,
        sorted.last.date.month,
        sorted.last.date.day,
      );
      if (latestDate.isAfter(endDay)) {
        endDay = latestDate;
      }
      final byDay =
          <
            String,
            ({
              double? sleepHours,
              String? moodKey,
              int? moodIntensity,
              int? energyLevel,
            })
          >{};
      for (final t in sorted) {
        final prev = byDay[t.dateKey];
        byDay[t.dateKey] = (
          sleepHours: t.sleepHours ?? prev?.sleepHours,
          moodKey: t.hasExplicitMood ? t.overallMood : prev?.moodKey,
          moodIntensity: t.hasExplicitMood
              ? t.moodIntensity
              : prev?.moodIntensity,
          energyLevel: t.energyLevel ?? prev?.energyLevel,
        );
      }
      return List.generate(7, (idx) {
        final day = endDay.subtract(Duration(days: 6 - idx));
        final key =
            '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        final entry = byDay[key];
        return (
          day: day,
          sleepHours: entry?.sleepHours,
          moodKey: entry?.moodKey,
          moodIntensity: entry?.moodIntensity,
          energyLevel: entry?.energyLevel,
        );
      });
    }
    return List.generate(7, (idx) {
      final day = endDay.subtract(Duration(days: 6 - idx));
      return (
        day: day,
        sleepHours: null,
        moodKey: null,
        moodIntensity: null,
        energyLevel: null,
      );
    });
  }

  /// Terse, clinician-native 1-line shift signals with zero patient-facing prose
  /// or fabricated `/10` scores.
  List<({String title, String detail})> clinicianShiftSignals(
    AppStrings strings, {
    DateTime? referenceNow,
  }) {
    if (latestPacket.traces.isEmpty) return const [];
    final recent = recentBaseline;
    final base = baseline;
    final signals = <({String title, String detail})>[];

    final days7 = last7DaysTelemetry(referenceNow: referenceNow);
    final shortNights = days7
        .where((d) => d.sleepHours != null && d.sleepHours! < 6.0)
        .length;

    if (recent.averageSleepHours != null && base.averageSleepHours != null) {
      final diff = recent.averageSleepHours! - base.averageSleepHours!;
      if (diff <= -0.9 || shortNights >= 2) {
        final recStr = MindFormatters.hours(recent.averageSleepHours!, strings);
        final baseStr = MindFormatters.hours(base.averageSleepHours!, strings);
        final deltaStr = MindFormatters.signedDelta(diff, strings, unit: 'h');
        final suffix = shortNights >= 2
            ? ' · ${strings.shortNightsCountLabel(shortNights)}'
            : '';
        signals.add((
          title: '${strings.metricSleepLabel} ↓',
          detail:
              '${strings.usualComparisonFormat(recStr, baseStr)} ($deltaStr)$suffix',
        ));
      }
    } else if (shortNights >= 2) {
      signals.add((
        title: '${strings.metricSleepLabel} ↓',
        detail: strings.shortNightsCountLabel(shortNights),
      ));
    }

    if (recent.averageMoodIntensity != null &&
        base.averageMoodIntensity != null) {
      final diff = recent.averageMoodIntensity! - base.averageMoodIntensity!;
      final recW = strings.strengthWordForIntensity(
        recent.averageMoodIntensity!.round(),
      );
      final baseW = strings.strengthWordForIntensity(
        base.averageMoodIntensity!.round(),
      );
      if (diff.abs() >= 1.5 && recW != baseW) {
        final arrow = diff > 0 ? '↑' : '↓';
        signals.add((
          title: '${strings.metricMoodLabel} $arrow',
          detail: strings.usualComparisonFormat(recW, baseW),
        ));
      }
    }

    if (recent.averageEnergyLevel != null && base.averageEnergyLevel != null) {
      final diff = recent.averageEnergyLevel! - base.averageEnergyLevel!;
      final recW = strings.energyWordForLevel(
        recent.averageEnergyLevel!.round(),
      );
      final baseW = strings.energyWordForLevel(
        base.averageEnergyLevel!.round(),
      );
      if (diff.abs() >= 1.5 && recW != baseW) {
        final arrow = diff > 0 ? '↑' : '↓';
        signals.add((
          title: '${strings.metricEnergyLabel} $arrow',
          detail: strings.usualComparisonFormat(recW, baseW),
        ));
      }
    }

    if (recent.averageAnxietyLevel != null &&
        base.averageAnxietyLevel != null) {
      final diff = recent.averageAnxietyLevel! - base.averageAnxietyLevel!;
      final recW = strings.strengthWordForIntensity(
        recent.averageAnxietyLevel!.round(),
      );
      final baseW = strings.strengthWordForIntensity(
        base.averageAnxietyLevel!.round(),
      );
      if (diff >= 1.5 && recW != baseW) {
        signals.add((
          title: '${strings.metricAnxietyLabel} ↑',
          detail: strings.usualComparisonFormat(recW, baseW),
        ));
      }
    }

    return signals;
  }

  List<PatternDivergence> divergences(AppStrings strings) =>
      PatternAwarenessService.detectDivergences(
        traces: latestPacket.traces,
        baseline: baseline,
        strings: strings,
      );

  MindTraceModel? get latestTrace {
    if (latestPacket.traces.isEmpty) return null;
    final sorted = List<MindTraceModel>.from(latestPacket.traces)
      ..sort((a, b) => b.effectiveTimestamp.compareTo(a.effectiveTimestamp));
    return sorted.first;
  }

  bool get hasUnreviewedUpdate =>
      reviewedAt == null || lastSyncedAt.isAfter(reviewedAt!);

  ClinicianPatientRecord copyWith({
    String? patientId,
    String? displayName,
    bool? isDemoCase,
    DateTime? importedAt,
    DateTime? lastSyncedAt,
    ClinicianSyncPacket? latestPacket,
    List<ClinicianSyncPacket>? previousPackets,
    List<ClinicianSessionNote>? clinicianNotes,
    ClinicianClinicalRecord? clinicalRecord,
    DateTime? reviewedAt,
  }) {
    return ClinicianPatientRecord(
      patientId: patientId ?? this.patientId,
      displayName: displayName ?? this.displayName,
      isDemoCase: isDemoCase ?? this.isDemoCase,
      importedAt: importedAt ?? this.importedAt,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      latestPacket: latestPacket ?? this.latestPacket,
      previousPackets: previousPackets ?? this.previousPackets,
      clinicianNotes: clinicianNotes ?? this.clinicianNotes,
      clinicalRecord: clinicalRecord ?? this.clinicalRecord,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'patientId': patientId,
    'displayName': displayName,
    'isDemoCase': isDemoCase,
    'importedAt': importedAt.toIso8601String(),
    'lastSyncedAt': lastSyncedAt.toIso8601String(),
    'latestPacket': latestPacket.toJson(),
    'previousPackets': previousPackets
        .map((p) => p.toJson())
        .toList(growable: false),
    'clinicianNotes': clinicianNotes
        .map((n) => n.toJson())
        .toList(growable: false),
    'clinicalRecord': clinicalRecord.toJson(),
    'reviewedAt': reviewedAt?.toIso8601String(),
  };

  factory ClinicianPatientRecord.fromJson(Map<String, dynamic> json) {
    final packet = ClinicianSyncPacket.fromJson(
      (json['latestPacket'] as Map<String, dynamic>?) ?? const {},
    );
    return ClinicianPatientRecord(
      patientId: json['patientId'] as String? ?? packet.patientAnonymousId,
      displayName: json['displayName'] as String? ?? packet.patientDisplayName,
      isDemoCase: json['isDemoCase'] as bool? ?? false,
      importedAt: json['importedAt'] != null
          ? DateTime.tryParse(json['importedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      latestPacket: packet,
      previousPackets:
          (json['previousPackets'] as List<dynamic>?)
              ?.map(
                (e) => ClinicianSyncPacket.fromJson(e as Map<String, dynamic>),
              )
              .toList(growable: false) ??
          const [],
      clinicianNotes:
          (json['clinicianNotes'] as List<dynamic>?)
              ?.map(
                (e) => ClinicianSessionNote.fromJson(e as Map<String, dynamic>),
              )
              .toList(growable: false) ??
          const [],
      clinicalRecord: json['clinicalRecord'] != null
          ? ClinicianClinicalRecord.fromJson(
              json['clinicalRecord'] as Map<String, dynamic>,
            )
          : const ClinicianClinicalRecord(),
      reviewedAt: json['reviewedAt'] != null
          ? DateTime.tryParse(json['reviewedAt'] as String)
          : null,
    );
  }
}
