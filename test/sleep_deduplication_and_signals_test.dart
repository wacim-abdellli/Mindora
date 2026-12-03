import 'package:flutter_test/flutter_test.dart';
import 'package:mind_forensics/app/localization/app_strings.dart';
import 'package:mind_forensics/features/clinician/domain/clinician_models.dart';
import 'package:mind_forensics/features/insights/domain/personal_baseline_model.dart';
import 'package:mind_forensics/features/mind_trace/domain/mind_trace_model.dart';

void main() {
  test(
    'PersonalBaseline & last7DaysTelemetry preserve morning sleep when evening mood-only check-in is logged',
    () {
      final today = DateTime(2026, 12, 2);
      final traces = <MindTraceModel>[];
      // 10 baseline days at 7.5h sleep + evening mood-only entry (sleepHours: null)
      for (var d = 10; d >= 3; d--) {
        final day = today.subtract(Duration(days: d));
        final morning = DateTime(day.year, day.month, day.day, 8, 30);
        final evening = DateTime(day.year, day.month, day.day, 20, 15);
        traces.add(
          MindTraceModel(
            id: 'm_$d',
            date: morning,
            overallMood: 'calm',
            moodIntensity: 3,
            energyLevel: 6,
            sleepHours: 7.5,
            createdAt: morning,
            updatedAt: morning,
          ),
        );
        traces.add(
          MindTraceModel(
            id: 'e_$d',
            date: evening,
            overallMood: 'calm',
            moodIntensity: 3,
            sleepHours: null,
            createdAt: evening,
            updatedAt: evening,
          ),
        );
      }
      // Last 3 nights short sleep (4.5h) + evening mood-only high intensity (9)
      for (var d = 2; d >= 0; d--) {
        final day = today.subtract(Duration(days: d));
        final morning = DateTime(day.year, day.month, day.day, 8, 30);
        final evening = DateTime(day.year, day.month, day.day, 20, 15);
        traces.add(
          MindTraceModel(
            id: 'm_$d',
            date: morning,
            overallMood: 'anxious',
            moodIntensity: 6,
            energyLevel: 3,
            sleepHours: 4.5,
            createdAt: morning,
            updatedAt: morning,
          ),
        );
        traces.add(
          MindTraceModel(
            id: 'e_$d',
            date: evening,
            overallMood: 'anxious',
            moodIntensity: 9,
            sleepHours: null,
            createdAt: evening,
            updatedAt: evening,
          ),
        );
      }

      final baseline = PersonalBaseline.fromTraces(
        traces,
        baselineDays: 30,
        referenceDate: today,
      );
      // Must count all 11 nights (8 at 7.5h + 3 at 4.5h) rather than dropping any day.
      expect(baseline.sleepObservationCount, equals(11));
      expect(baseline.averageSleepHours, equals(6.7));

      final record = ClinicianPatientRecord(
        patientId: 'test_p',
        displayName: 'Test Patient',
        importedAt: today,
        lastSyncedAt: today,
        latestPacket: ClinicianSyncPacket(
          schemaVersion: 2,
          packetId: 'pkt_1',
          generatedAt: today,
          patientDisplayName: 'Test Patient',
          patientAnonymousId: 'test_p',
          consentScope: const ClinicalConsentScope(),
          traces: traces,
          sharedCases: const [],
        ),
      );

      final last7 = record.last7DaysTelemetry(referenceNow: today);
      expect(last7, hasLength(7));
      // Even though each day ended with a sleepHours: null evening trace, sleep is intact.
      expect(last7.every((d) => d.sleepHours != null), isTrue);
      expect(last7.last.sleepHours, equals(4.5));
      expect(last7.last.moodKey, equals('anxious'));

      final signals = record.clinicianShiftSignals(
        const AppStrings('en'),
        referenceNow: today,
      );
      expect(signals, isNotEmpty);
      expect(signals.first.title, contains('Sleep'));
      expect(signals.first.detail, contains('3 nights < 6h'));
      for (final s in signals) {
        expect(s.detail, isNot(contains('/10')));
        expect(s.detail.toLowerCase(), isNot(contains('your ')));
      }
    },
  );
}
