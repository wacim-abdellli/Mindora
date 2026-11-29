# Mindora — Master Roadmap: Reliability, Illness-Adaptive Tracking & Apple iOS Minimalism

**Chosen Plan Version:** **Version C (Adaptive Dual-Density Apple Mode)** — Apple Health-inspired 5-tab clarity ([`AGENTS.md`](file:///d:/Projects/mind_forensics/AGENTS.md)-compliant) layered with an optional 1-tap **Simple Mode** for 65+, first-time smartphone users, and high-intensity care days.

---

## Phased Delivery Schedule

| Phase | Scope | Key Goals |
| :--- | :--- | :--- |
| **Phase 0** | Zero-Crash & Data Safety | Global error boundary, recoverable Keystore-rotation storage reads across all patient & backup repos, element-by-element JSON parsing with corrupt-snapshot quarantine, `SecureKeyManager` retry + persistence flag, `Isolate.run` PBKDF2 + PIN brute-force cooldowns, honest `BackupOperationResult` skipped-item reporting, persistent `PendingSync` queue, empty-catch cleanup. |
| **Phase 1** | Edge-Case Resilience Tests | Automated tests covering midnight/timezone rollovers, 0/1/1,000+ record scale, out-of-range clamping, expired/reused/malformed QR invites, camera/notification/biometric permission fallbacks, offline AI fallback, EN/FR/Tunisian AR crisis interception, 320px/200%/RTL stress checks. |
| **Phase 2** | Illness x Intensity Engine | Extend existing `AdaptiveTrackingEngine` (`12 ClinicalTracks`), `PsychologicalProfileModel`, `ClinicPatientAccount`, and `MindTraceModel` with `CareIntensityTier` (`steady` 3 taps / `watchful` 4-5 taps / `closerCare` 3 AM + 3 PM), `trackMedicationCheck`, `simpleModeEnabled`, `textScaleTier`, and Doctor controls. Never predict relapse or include diet/weight advice. |
| **Phase 3** | Unified "One Job" Routine (`Today`) | Merge `HomeDailyCheckInCard` + `HomeClinicalPulseCard` into one `<30s` step-by-step `DailyRoutineCard` (1 question per screen, `>= 56dp` targets, progress dots, `Skip`, zero mandatory typing, calm Done state). |
| **Phase 4** | Zero-Yapping Apple HIG Diet | Enforced copy budget (`copy_budget_guard_test.dart`: titles `<= 3` words, questions `<= 7` words, buttons `1-2` words, unified `Check-in` wording EN/FR/AR), slim `Patterns` to 2 primary blocks + `More details >`, slim `Me` to 6 Apple Settings rows + `Data & Advanced >`, tighten `Onboarding` to 4 steps with Step 1 Language + Text Size preview. |
| **Phase 5** | Simple Mode (Version C) | Add 1-tap `Simple Mode` (`64dp` giant full-screen 1-question cards, `+30%` Biggest text option, simplified bottom bar when enabled, auto-suggested for `65+` and `closerCare`). |
| **Phase 6** | Clinical Copy & Usability Gate | Psychiatrist review of EN/FR/Tunisian AR tracking wording (especially Bipolar, Psychosis, Trauma, Medication) + 6-person unassisted usability check across ages. |
