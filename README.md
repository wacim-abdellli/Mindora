<div align="center">

# Mindora

**Dual-Workspace Mental Health Tracker & Zero-Cloud Psychiatric Care Loop**

*Log a real daily state (mood, sleep, and optional reflection) in 10 seconds at home; scan an accurate clinical picture in 5 seconds before or during a visit — built on an Elevated Minimalist, Options-First architecture with zero mandatory cloud dependency.*

[![Flutter](https://img.shields.io/badge/Flutter-3.38+-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10+-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![Tests](https://img.shields.io/badge/Tests-683%20Passing%20(100%20Suites)-34D399?style=flat-square)](test/)
[![Analysis](https://img.shields.io/badge/Analysis-0%20Issues-111114?style=flat-square)](lib/)
[![Theme](https://img.shields.io/badge/Theme-Warm%20Alabaster%20%7C%20Vercel%20Obsidian-111114?style=flat-square)]()
[![Languages](https://img.shields.io/badge/Languages-EN%20%7C%20FR%20%7C%20AR%20(RTL)-0F766E?style=flat-square)]()
[![License: MIT](https://img.shields.io/badge/License-MIT-34D399.svg?style=flat-square)]()

</div>

---

## Interface Showcase (`Warm Alabaster` Daylight & `Vercel Obsidian` Dark)

All screenshots below are rendered directly from the live widgets by [`test/full_app_visual_audit_capture_test.dart`](test/full_app_visual_audit_capture_test.dart) using bundled **Inter**, **Noto Sans Arabic**, **MaterialIcons**, and **CupertinoIcons** font assets across mobile (`412x915`), tablet/desktop split-pane (`>= 840dp`), and narrow accessibility stress viewports (`320px` Arabic RTL).

### Entry, Clinic Handoff & Welcome

| **Single-Screen Welcome (Warm Alabaster)** | **Welcome Arabic RTL (Vercel Obsidian)** | **Clinic QR & PIN Sign-In (Vercel Obsidian)** | **Clinic Provisioned Welcome (Warm Alabaster)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/01_onboarding_light.png" width="200" /> | <img src="screenshots/vqa_ios/01b_onboarding_ar_dark.png" width="200" /> | <img src="screenshots/vqa_ios/02_auth_dark.png" width="200" /> | <img src="screenshots/vqa_ios/22_clinic_welcome_light.png" width="200" /> |

### Patient Sanctuary (`Today`, `My days`, `Talk`, `Patterns`, `Me`)

| **Today (Warm Alabaster)** | **Today (Vercel Obsidian)** | **My days (Warm Alabaster)** | **Talk Sanctuary (Warm Alabaster)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/03_today_home_light.png" width="200" /> | <img src="screenshots/vqa_ios/04_today_home_dark.png" width="200" /> | <img src="screenshots/vqa_ios/05_my_days_track_light.png" width="200" /> | <img src="screenshots/vqa_ios/06_talk_light.png" width="200" /> |

| **Patterns & 7-Day Sleep (Warm Alabaster)** | **Me & Settings (Warm Alabaster)** | **Simple Mode 3-Tab Dock (Vercel Obsidian)** | **Today 320px Arabic RTL Stress** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/07_patterns_insights_light.png" width="200" /> | <img src="screenshots/vqa_ios/09_me_settings_light.png" width="200" /> | <img src="screenshots/vqa_ios/19_patient_simple_mode_shell_dark.png" width="200" /> | <img src="screenshots/vqa_ios/15_today_amel_ar_rtl_320.png" width="200" /> |

### Psychiatrist Workspace ([`lib/main_clinician.dart`](lib/main_clinician.dart) & `/clinician`)

| **Clinician Auth Gate (Warm Alabaster)** | **Patients Triage Roster (Warm Alabaster)** | **Patient Dossier (Vercel Obsidian)** | **Desktop Split-Pane >= 840dp (Vercel Obsidian)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/20_doctor_auth_light.png" width="190" /> | <img src="screenshots/vqa_ios/11_doctor_roster_light.png" width="190" /> | <img src="screenshots/vqa_ios/13_doctor_dossier_dark.png" width="190" /> | <img src="screenshots/vqa_ios/14_doctor_desktop_split_dark.png" width="340" /> |

---

## Executive Overview & Strict Minimalist Standard

**Mindora** bridges daily self-tracking at home and collaborative psychiatric consultations in-clinic — without forcing patients or doctors onto a centralized server.

Following a 4-phase strict minimalist overhaul across both editions, every flow follows four engineering rules:

1. **Options-First, Zero-Compulsory-Typing:** Primary interactions start with crisp choices (mood, energy/intensity words, situation tags, reflection paths) instead of blank text essays.
2. **Real Clinical Signals — Zero Fabricated Precision:** Displays human-bucket mood/anxiety/tension scales (`A little / Medium / A lot`), energy labels (`Low / Okay / Full`), and actual logged sleep hours (`< 6h` safety highlighting) — never synthetic `/10` estimates.
3. **Flat Elevated Hairlines — Zero Nested Box Clutter:** Uses elevated `Warm Alabaster` (`#FAF9F6` / `#FFFFFF`) and `Vercel Obsidian` (`#09090B` / `#111114`) cards with `0.5dp` `tokens.line` dividers instead of boxes-inside-boxes or filler copy.
4. **Progressive Disclosure:** Surface essentials first, tuck advanced setup or secondary trends behind deliberate sheets and disclosures.

### Dual-Edition Feature Summary

#### Patient Edition ([`lib/main.dart`](lib/main.dart))
- **Single-Screen Welcome (`OnboardingScreen`):** Brand emblem, 1-line summary, instant `English | Français | العربية` switcher, privacy lock note, and direct `Start` (`/`) or `Sign in` (`/auth`) actions.
- **Period-Aligned `Today` Home:** Synchronizes time-of-day periods (`5–11` Morning, `12–17` Afternoon, `18–4` Evening) across greetings, `DailyRoutineCard`, and `HomeClinicalPulseCard`, paired with a compact bottom utility row (`1-min breather` and `Crisis helplines`).
- **Streamlined `My days`, `Talk` & `Patterns`:** Single `+ Log` primary trigger and hairline-divided timeline rows in `My days`; clean canvas with accessible clock history action in `Talk`; 7-day real sleep bar strip, flattened `ObservedStabilizersCard`, and progressive detail disclosure in `Patterns`.
- **Focused `Me` Settings & Cross-Generational Accessibility:** Compact header, `Daylight | Dark | Auto` theme control, 3-tier `Text size`, `Language` switcher, and an `Accessibility` sheet housing **Comfort & Clarity Mode** and **Simple Mode** (reducing navigation to 3 tabs: `Today`, `My days`, `Me` with `60dp` dock targets).

#### Psychiatrist Edition ([`lib/main_clinician.dart`](lib/main_clinician.dart) & `/clinician`)
- **10-Second Patient Account Creation & Zero-Scroll QR Handover:** Requires only 3 visible inputs (`Patient Name`, `Phone / Login ID`, `AR | FR | EN`) with optional condition/track settings collapsed inside `Clinical setup (optional)`, followed by a single-screen QR + 6-digit PIN + `Save PDF` / `Copy PIN` / `Done` handover (`CreatePatientAccountSheet`).
- **3-Tab Adaptive Workspace (`Patients`, `Overview`, `Practice`):** Phone dock switches automatically to a master-detail split-pane workspace at `>= 840dp` (`ClinicianShellScreen.splitBreakpoint`).
- **Fast-Scan 4-Tab Patient Dossier (`Overview`, `Timeline`, `Cases`, `Notes`):**
  - `Overview`: 7-night deduplicated sleep bar chart (`< 6h` safety warning), delta table + terse clinical signals, **Since Last Visit** diff + **Pre-Visit Brief** (when present), compact clinical chart (`Diagnoses`, `Medications`, `Allergies / NKA`, `Active Focus Plan`), and collapsed `More patterns & details`.
  - `Timeline` & `Cases`: Nightly sleep surfaced once per day header; strictly non-private shared cognitive sessions (`Trigger -> Thought -> Takeaway`) with privacy lock assurance (`CaseModel.isPrivate == true` stays hidden).
  - `Notes`: `+ Add clinical note` and SOAP notes rendered first, followed by inline `Next appointment`, `Send Focus Plan`, and collapsed account management controls.
- **Deterministic Multi-State Test Cohort (`RichTestCohortSeeder`):** Clears stale test accounts and seeds 6 clinical & onboarding test profiles (`yasmine.k`, `mehdi.t`, `salma.r`, `amine.b`, `ines.m`, `karim.d`) spanning escalating shifts, improving NKA, Arabic safety alerts, paused access, pending first login, and minimal consent.

---

## Dual-Workspace & Zero-Cloud Architecture

```text
+-----------------------------------+         In-Room QR / Copy         +---------------------------------------+
|         PATIENT EDITION           |    MF-CLINIC-V1 (Gzip + AES-GCM)   |        PSYCHIATRIST EDITION           |
|           (main.dart)             |  ===============================> |         (main_clinician.dart)         |
|                                   |                                   |                                       |
|  * Period-Aligned Daily Check-In  |      Provisioning & Care Plan     |  * Triage Roster + >=840dp Split Pane  |
|  * Options-First Cognitive Talk   |  <=============================== |  * 7-Night Sleep & Visit Diff         |
|  * Real Sleep + Observed Relief   |   MF-CAREPLAN-V1 / MF-INVITE-V1   |  * SOAP Notes, Dx/Meds & NKA Chart    |
|  * Pre-Visit Clinical Brief       |     (Gzip + PBKDF2 + AES-GCM)     |  * 1-Page Printable A4 Brief PDF      |
+-----------------------------------+        Camera Scan / Paste        +---------------------------------------+
```

- **Zero-Cloud Encrypted Exchange (`MF-CLINIC-V1:` / `MF-CAREPLAN-V1:` / `MF-INVITE-V1:`):** Compresses (`gzip`), digests (`SHA-256`), and encrypts (`PBKDF2-SHA256` + `AES-256-GCM`) locally on-device; renders ISO/IEC 18004 QR codes (`MindQrCodeEncoder`, Byte-mode Versions 1–40 EC-L).
- **Structural Privacy Isolation:** Exploration records marked `CaseModel.isPrivate == true` are stripped from serializers, EHR clipboard summaries, clinic packets, and printable PDFs.
- **Cross-Platform A4 PDF Export:** Pure-Dart PDF 1.4 generator (`595x842 pt`) supporting Latin and RTL Arabic layouts, optional clinician-notes exclusion for patient handouts, Android `MediaStore.Downloads` export, iOS Files exposure, Desktop Save As, and OS print/share.

---

## Design System: `Warm Alabaster` & `Vercel Obsidian`

Tokens live in [`lib/app/theme/mind_tokens.dart`](lib/app/theme/mind_tokens.dart) with zero purple anywhere, zero `#000000` surfaces, zero emojis in UI chrome, sentence case everywhere, `>= 56dp` primary buttons (`>= 48dp` interactive targets), and a `12.0sp` hard font floor:

| Token | Light (`Warm Alabaster`) | Dark (`Vercel Obsidian`) | Role |
|:---|:---|:---|:---|
| `bg` | `#FAF9F6` | `#09090B` | Ground canvas |
| `surface` | `#FFFFFF` | `#111114` | Elevated cards & sheets |
| `surface2` | `#F3F1EC` | `#18181C` | Wells, fields & tracks |
| `surface3` | `#EBE8E1` | `#222228` | Active segmented thumbs & deep wells |
| `line` | `rgba(17, 17, 20, 0.09)` | `rgba(255, 255, 255, 0.09)` | `0.5dp` structural hairlines |
| `ink` | `#111114` | `#FAFAFA` | Primary typography |
| `ink2` | `#52525B` | `#A1A1AA` | Secondary descriptive copy |
| `safety` | `#BE123C` | `#FB7185` | Crisis shield & low-sleep alerts |

**Mood Accents:** `Good #FFC93C`, `Calm #2DD4BF`, `Worried #38BDF8`, `Annoyed #FF7A59`, `Low #94A3B8`, `Restless #FBBF24` — paired with drawn `MoodFace` vectors and accessible contrast mappings.

---

## Architecture & Repository Layout

```text
docs/
├── IOS_UI_UX_TRANSFORMATION_AUDIT.md        # Screen-by-screen iOS audit findings
├── MINDORA_APPLE_IOS_MASTER_HANDOFF_PLAN.md # Execution roadmap for patient & clinician craft
├── MINDORA_IOS_DESIGN_SYSTEM.md             # Formal token, component & motion contracts
├── PRODUCTION_LAUNCH_CHECKLIST.md           # Pre-user billing/privacy gate & clinic demo script
├── production_roadmap/                      # Production audit & phased roadmap notes
└── ux_overhaul/                             # UX overhaul, OpenSpec specs & minimalism prompts
lib/
├── main.dart                                # Patient Edition entrypoint
├── main_clinician.dart                      # Standalone Psychiatrist / Clinician Edition entrypoint
├── app/
│   ├── config/                              # Edition config (`app_edition.dart`)
│   ├── localization/                        # Trilingual EN/FR/Arabic dictionaries & RTL helpers
│   ├── router/                              # GoRouter navigation & adaptive mobile/rail shell
│   └── theme/                               # MindTokens, lab_theme, motion & comfort controllers
├── core/
│   ├── diagnostics/                         # Zero-PHI reliability & storage quarantine telemetry
│   ├── export/                              # Cross-platform PDF & PNG exporter abstraction
│   ├── notifications/                       # Local gentle check-in reminders
│   ├── safety/                              # Offline crisis regex detector & Tunisian hotlines
│   ├── security/                            # Biometric lock, PBKDF2-SHA256 & AES-GCM encryption
│   └── widgets/                             # MindCard, MindButton, MindPressable, MindSheet, QR view
└── features/
    ├── auth/                                # Clinic QR/PIN login, first-login PIN update & lock
    ├── backup/                              # Password-encrypted offline backup export/restore
    ├── case_file/                           # Cognitive reflection archive & sanitized exports
    ├── clinic_sync/                         # Offline clinic accounts, invite tokens & sync inbox
    ├── clinician/                           # Psychiatrist Workspace, QR bridge, A4 PDF & test seeder
    ├── home/                                # Period-synced Today check-in, focus plan & weekly rhythm
    ├── insights/                            # 7-day sleep bars, observed stabilizers & pattern trends
    ├── investigation/                       # Options-first cognitive companion & repository
    ├── journal/                             # Local compressed journal memory vault
    ├── journey/                             # Reflective progression & preferences
    ├── mind_trace/                          # Multi-moment check-in, affect taxonomy & context tags
    ├── observatory/                         # Non-diagnostic symptom log & 300+ catalog explorer
    ├── onboarding/                          # Single-screen welcome (EN/FR/AR, Start & Sign in)
    ├── profile/                             # Psychological profile overview & consent preferences
    ├── progress/                            # Longitudinal observation analytics helpers
    ├── settings/                            # Compact header, Theme/Text/Language & Accessibility sheet
    ├── support/                             # Grounding exercises, breather timer & relief micro-checks
    ├── tools/                               # Quick calm breathing sheet & cognitive reframe drills
    └── track/                               # Month calendar, human-word mood/energy logs & timeline
test/                                        # 100 test suites (683 unit, widget, accessibility & VQA tests)
```

- **SDK & State:** Flutter (`Dart >= 3.10.0 < 4.0.0`), `flutter_riverpod`, `go_router`
- **Hardware & Document I/O:** `mobile_scanner`, `share_plus`, `pdf`, `printing`, `file_selector`, `path_provider`
- **Storage, Lock & Crypto:** `shared_preferences`, `flutter_secure_storage`, `cryptography`, `crypto`, `local_auth`, `flutter_local_notifications`

---

## Getting Started & Verification

```powershell
# 1. Install dependencies
flutter pub get

# 2. Run static analysis (0 issues required)
flutter analyze --no-pub

# 3. Run full unit, widget, accessibility & integration test suite (683 tests across 100 files)
flutter test

# 4. Regenerate canonical iOS & clinician VQA renders (screenshots/vqa_ios/)
flutter test test/full_app_visual_audit_capture_test.dart --dart-define=VQA_OUT_DIR=screenshots/vqa_ios

# 5. Launch Patient or Psychiatrist Edition locally
flutter run
flutter run -t lib/main_clinician.dart

# 6. Build Android debug APK & install over ADB
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

---

## Pre-Launch Gate & Ethical Guardrails

Before onboarding **any** real user or clinic account, teams MUST complete [`docs/PRODUCTION_LAUNCH_CHECKLIST.md`](docs/PRODUCTION_LAUNCH_CHECKLIST.md):

- **AI Billing & Data Protection:** Development runs on the free Firebase Spark tier using local offline mock responses (`MockInvestigatorService`) by default. Free-tier AI endpoints must NEVER receive real personal data; production launch requires moving to a paid tier with Cloud Billing spend caps and a server-side proxy.
- **Clinical & Ethical Scope:** Mindora is a self-observation and clinical communication tool **inspired by CBT** principles. It is not a medical device, never diagnoses, never predicts relapse, and never offers diet, calorie, or weight advice.
- **Crisis Safety Net:** Offline keyword detection in [`crisis_keywords.dart`](lib/core/safety/crisis_keywords.dart) and [`safety_interceptor.dart`](lib/core/safety/safety_interceptor.dart) surfaces immediate callable Tunisian emergency hotlines (`80 10 50 50`, `190`, `198`).
- **Clinically Dignified UI:** Strict zero-emoji policy across all application widgets, bottom sheets, clinical PDFs, and EHR clipboard summaries.

---

## License

This project is licensed under the MIT License (no standalone `LICENSE` file is included in this repository).
