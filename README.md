<div align="center">

# Mindora

**Dual-Workspace Mental Health Sanctuary, Cognitive Deconstruction & Zero-Cloud Clinical Care Loop**

*A privacy-first, options-first psychological platform uniting condition-adaptive daily tracking, cognitive clarity tools, offline crisis protection, and an encrypted zero-cloud clinician companion workspace — built with native iOS visual craft and cross-generational accessibility (ages 18 to 80).*

[![Flutter](https://img.shields.io/badge/Flutter-3.38+-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10+-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![Tests](https://img.shields.io/badge/Tests-683%20Passing-34D399?style=flat-square)](test/)
[![Analysis](https://img.shields.io/badge/Analysis-0%20Issues-111114?style=flat-square)](lib/)
[![Theme](https://img.shields.io/badge/Theme-Warm%20Alabaster%20%7C%20Vercel%20Obsidian-111114?style=flat-square)]()
[![Languages](https://img.shields.io/badge/Languages-EN%20%7C%20FR%20%7C%20AR%20(RTL)-0F766E?style=flat-square)]()
[![License: MIT](https://img.shields.io/badge/License-MIT-34D399.svg?style=flat-square)]()

</div>

---

## Interface Showcase (Warm Alabaster Daylight & Vercel Obsidian Dark)

All screenshots below are rendered directly by automated headless Flutter tests using bundled **Inter**, **Noto Sans Arabic**, **MaterialIcons**, and **CupertinoIcons** font assets across phones (`412x915`), adaptive tablet/desktop panes (`1180x820` / `1280x820`), and narrow accessibility stress viewports (`320px` + Larger/Comfort Arabic RTL).

### Patient Sanctuary & Entry Experience

| **Onboarding Step 0 (Warm Alabaster)** | **Clinic QR & PIN Auth (Vercel Obsidian)** | **Today Check-In (Warm Alabaster)** | **My Days Calendar (Warm Alabaster)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/01_onboarding_light.png" width="200" /> | <img src="screenshots/vqa_ios/02_auth_dark.png" width="200" /> | <img src="screenshots/vqa_ios/03_today_home_light.png" width="200" /> | <img src="screenshots/vqa_ios/05_my_days_track_light.png" width="200" /> |

| **Talk Sanctuary (Warm Alabaster)** | **Patterns & Insights (Warm Alabaster)** | **Me & Comfort Settings (Warm Alabaster)** | **Onboarding Arabic RTL (Vercel Obsidian)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/06_talk_light.png" width="200" /> | <img src="screenshots/vqa_ios/07_patterns_insights_light.png" width="200" /> | <img src="screenshots/vqa_ios/09_me_settings_light.png" width="200" /> | <img src="screenshots/vqa_ios/01b_onboarding_ar_dark.png" width="200" /> |

### Psychiatrist Workspace (`main_clinician.dart` & `/clinician`)

| **Cohort Roster (Warm Alabaster)** | **Patient Dossier (Vercel Obsidian)** | **Adaptive Desktop Split-Pane (Vercel Obsidian)** |
|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/11_doctor_roster_light.png" width="220" /> | <img src="screenshots/vqa_ios/13_doctor_dossier_dark.png" width="220" /> | <img src="screenshots/vqa_ios/14_doctor_desktop_split_dark.png" width="380" /> |

---

## Executive Overview

**Mindora** bridges daily self-observation at home and collaborative psychiatric consultations in-clinic — without forcing either side onto a centralized cloud server.

Built around a strict **Options-First, Zero-Yapping** UX standard, Mindora pairs a calm **Patient Sanctuary** ([`lib/main.dart`](lib/main.dart)) with a dedicated **Psychiatrist Workspace** ([`lib/main_clinician.dart`](lib/main_clinician.dart)) connected via encrypted offline QR codes, printable 1-page A4 consultation briefs, and bidirectional care plans:

- **Patient Sanctuary (`Today`, `My days`, `Talk`, `Patterns`, `Me`):** Condition- and care-tier-adaptive daily check-ins, nuanced 2-tier affect taxonomy, optional daily context tags, CBT-inspired cognitive deconstruction (`Fact` / `Assumption` / `Interpretation`), empirical self-stabilizer tracking, and personalized longitudinal baselines.
- **Psychiatrist Workspace (`Patients`, `Overview`, `Practice`):** Adaptive phone and tablet/desktop split-pane cohort console (`ClinicianShellScreen`) with compact 3-line triage cards, per-night deduplicated sleep bar charts (`< 6h` alert highlighting), truthful human-bucket intensity/energy telemetry (zero fabricated `/10` scores), streamlined 4-tab dossier (`Overview`, `Timeline`, `Cases`, `Notes`), longitudinal **Since Last Visit** clinical diffs, **Observed Forensic Loop** synthesis, clinician record editors (diagnoses, medications, allergies + NKA, demographics, SOAP session notes), hardware camera QR import (`MF-CLINIC-V1:`), clinic account provisioning & PIN management (`MF-INVITE-V1:`), audit logging, and printable A4 consultation briefs (`MF-CAREPLAN-V1:`).
- **Dual-Density & Cross-Generational Accessibility:** Supports **Simple Mode** (3-tab simplified dock, `64dp` selection tiles, direct crisis action), **Comfort & Clarity Mode**, 3-tier **Text size** (`Normal`, `Larger text`, `Biggest`), reduced-motion safety, WCAG AA/AAA verified contrast in Light & Dark modes, keyboard `Tab`/`Enter`/`Space` dual-ring focus halos, persistent patient & clinician login sessions across restarts (until explicit sign-out or workspace lock), and native **Modern Standard Arabic (العربية الفصحى)** RTL mirroring (with Tunisian + Fos7a crisis keyword detection).

---

## Dual-Workspace & Zero-Cloud Architecture

```text
+-----------------------------------+         In-Room QR / Copy         +---------------------------------------+
|         PATIENT SANCTUARY         |    MF-CLINIC-V1 (Gzip + AES-GCM)   |        PSYCHIATRIST WORKSPACE         |
|           (main.dart)             |  ===============================> |         (main_clinician.dart)         |
|                                   |                                   |                                       |
|  * Adaptive Home + Focus Plan     |    Care Provisioning & Focus      |  * Responsive Roster + Split Dossier  |
|  * Nuanced Track + Context Tags   |  <=============================== |  * Visit-to-Visit Clinical Diff       |
|  * Observed Stabilizers Ledger    |   MF-CAREPLAN-V1 / MF-INVITE-V1   |  * Observed Forensic Loop Map         |
|  * 2-Minute Pre-Visit Brief       |     (Gzip + PBKDF2 + AES-GCM)     |  * Diagnoses/Meds/Notes + A4 Brief    |
+-----------------------------------+        Camera Scan / Paste        +---------------------------------------+
```

### Core Capabilities Across Releases

1. **Zero-Cloud Encrypted Care Loop (`MF-CLINIC-V1:` / `MF-CAREPLAN-V1:` / `MF-INVITE-V1:`):**
   - Patients explicitly choose `ClinicalConsentScope` permissions before generating an encrypted packet or in-room ISO/IEC 18004 QR code (`MindQrCodeEncoder`, Byte-mode Versions 1–40 EC-L).
   - Packets compress (`gzip`), hash (`SHA-256`), and encrypt (`PBKDF2-SHA256` + `AES-256-GCM`) locally on-device using a spoken room PIN or provisioned clinic invite token.
   - `CaseModel.isPrivate == true` exploration records are structurally stripped across serializers, UI summaries, EHR plain-text copies, and printable A4 PDFs.
2. **Condition- & Intensity-Aware Daily Rituals (`AdaptiveTrackingEngine`):**
   - Clinician-assigned or self-selected care tiers (`Steady`, `Watchful`, `Closer Care`) and 300+ catalogued experiences dynamically tailor daily pulse steps without compulsory blank text boxes.
3. **2-Minute Pre-Visit Brief, Visit Diff & Forensic Loop Map:**
   - Synthesizes mood/sleep averages, top observed stabilizers, focus plan feedback, and consultation topics (`PreVisitBriefSheet`) before clinic visits.
   - Archives prior imported packets (`previousPackets`) so psychiatrists review **Since Last Visit** deltas alongside **Observed Forensic Loop Map** chains (`Context/Trigger -> Diurnal Pattern -> Thought Chain [F]/[A]/[I] -> Stabilizer`).
4. **Empirical Recovery Ledger (`ObservedStabilizersCard`) & Closed-Loop Relief Micro-Checks:**
   - Computes real within-day peak-to-later-entry calming shifts (`last - earlierPeak`) and co-occurring lower intensity days tied to user coping actions, breathing resets (`4-4-4-4`), and sensory grounding (`5-4-3-2-1`).
5. **1-Page Printable A4 Consultation Brief & Cross-Platform Export:**
   - Pure-Dart PDF 1.4 generator (`595x842 pt`, RTL-aware Arabic/Latin typography, optional doctor-notes exclusion toggle before patient handouts) with native **Save to public Downloads** on Android (`MediaStore.Downloads`), Files app exposure on iOS (`UIFileSharingEnabled`), Desktop native Save As dialogs, direct Web download, and OS print/share via `share_plus` and `printing`.
6. **iOS-Inspired Craft & WCAG Hardening:**
   - Unified `MindTokens`, `MindSheet`, `MindNavBar`, `MindInsetGroup`, `MindButton`, `MindSegmented`, `MindToast`, `MindBanner`, and `CupertinoIcons` with `matchTextDirection`-safe directional navigation arrows (`CupertinoIcons.back` / `CupertinoIcons.forward`), adaptive dark calendar luminance contrast, semantic sliders (`SmoothSplineChart`, `MindIntensityPicker`), and `>= 48dp` (`>= 56dp` primary) tap targets.

---

## Feature & Stress QA Matrices

### Zero-Typing Clarity & Closed Relief Loop (`screenshots/vqa_phase8/`)

| **Context-Aware Check-In Bridge (Dark EN)** | **3-Pill Thought Sorter & Sparks (Dark EN)** | **Closed-Loop Relief Micro-Check (Light EN)** | **Clarity Card 320px AR RTL (Dark)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_phase8/01_companion_context_bridge_dark.png" width="200" /> | <img src="screenshots/vqa_phase8/02_companion_thought_sorter_sparks_dark.png" width="200" /> | <img src="screenshots/vqa_phase8/03_support_relief_micro_check_light.png" width="200" /> | <img src="screenshots/vqa_phase8/04_clarity_anchor_card_ar_rtl_320_dark.png" width="200" /> |

### Cross-Generational Joy & Comfort Mode (`screenshots/vqa_phase7/`)

| **Home Tactile Orb & Quick Sparks (Dark EN)** | **Track Vivid Calendar & Logging (Light EN)** | **Discovery Milestones 5/5 Unlocked (Dark EN)** |
|:---:|:---:|:---:|
| <img src="screenshots/vqa_phase7/01_home_orb_sparks_dark.png" width="250" /> | <img src="screenshots/vqa_phase7/02_track_tactile_steppers_light.png" width="250" /> | <img src="screenshots/vqa_phase7/03_discovery_milestones_history_dark.png" width="250" /> |

| **Generative 1080x1350 Mood Aura Poster (Dark EN)** | **Comfort Mode ON + 320px Arabic RTL (Light AR)** |
|:---:|:---:|
| <img src="screenshots/vqa_phase7/04_generative_mood_aura_poster_dark.png" width="250" /> | <img src="screenshots/vqa_phase7/05_comfort_mode_ar_rtl_320_light.png" width="250" /> |

### Clinical Differentiators & Handoff (`screenshots/vqa_phase5/` & `vqa_phase4/`)

| **Insights Recovery & Loop Map (Dark EN)** | **2-Minute Pre-Visit Brief Sheet (Dark EN)** | **Clinician Dossier Loop Map (Warm Alabaster EN)** |
|:---:|:---:|:---:|
| <img src="screenshots/vqa_phase5/01_patient_insights_recovery_loop_dark.png" width="250" /> | <img src="screenshots/vqa_phase5/02_pre_visit_brief_sheet_dark.png" width="250" /> | <img src="screenshots/vqa_phase5/03_clinician_dossier_diff_loop_light.png" width="250" /> |

| **Printable A4 Brief + QR (Dark EN)** | **Forensic Loop 320px AR RTL (Dark AR)** | **Clinician Tablet Split-Pane (1180x820)** | **Dossier 320px AR RTL Stress (Dark AR)** |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_phase5/04_clinical_a4_brief_preview_dark.png" width="190" /> | <img src="screenshots/vqa_phase5/05_forensic_loop_320_ar_rtl_dark.png" width="190" /> | <img src="screenshots/vqa_phase4/06_clinician_tablet_split_dark.png" width="280" /> | <img src="screenshots/vqa_phase4/07_clinician_dossier_320_ar_rtl_dark.png" width="190" /> |

---

## Design System: Warm Alabaster Daylight & Vercel Obsidian Dark

Mindora enforces strict token discipline via **`MindTokens`** ([`lib/app/theme/mind_tokens.dart`](lib/app/theme/mind_tokens.dart)) with zero purple anywhere and zero `#000000` pitch-black UI surfaces:

| Token | Light ("Warm Alabaster") | Dark ("Vercel Obsidian") | Role |
|:---|:---|:---|:---|
| `bg` | `#FAF9F6` | `#09090B` | Ground canvas |
| `surface` | `#FFFFFF` | `#111114` | Elevated cards & modal sheets |
| `surface2` | `#F3F1EC` | `#18181C` | Wells, input fields & tracks |
| `surface3` | `#EBE8E1` | `#222228` | Active segmented thumbs & deep wells |
| `line` | `rgba(17, 17, 20, 0.09)` | `rgba(255, 255, 255, 0.09)` | `0.5dp` hairline structural borders |
| `ink` | `#111114` | `#FAFAFA` | Primary typography |
| `ink2` | `#52525B` | `#A1A1AA` | Secondary descriptive copy |
| `safety` | `#BE123C` | `#FB7185` | Crisis shield & emergency hotlines |

**Mood Accents:** `Good #FFC93C`, `Calm #2DD4BF`, `Worried #38BDF8`, `Annoyed #FF7A59`, `Low #94A3B8`, `Restless #FBBF24` — automatically paired with vector `MoodFace` expressions, plain text labels, and Daylight AA foreground mappings (`moodForeground` / `readableAccent`).

---

## Architecture & Repository Layout

```text
docs/
├── IOS_UI_UX_TRANSFORMATION_AUDIT.md        # Screen-by-screen iOS UI/UX audit findings
├── MINDORA_APPLE_IOS_MASTER_HANDOFF_PLAN.md # Execution roadmap for patient & clinician craft
├── MINDORA_IOS_DESIGN_SYSTEM.md             # Formal token, component & motion contracts
├── PRODUCTION_LAUNCH_CHECKLIST.md           # Pre-user billing/privacy gate & clinic demo script
├── production_roadmap/                      # Production audit & phased roadmap notes
└── ux_overhaul/                             # UX overhaul & minimalism specs
lib/
├── main.dart                                # Patient Sanctuary entrypoint
├── main_clinician.dart                      # Standalone Doctor / Psychiatrist edition entrypoint
├── app/
│   ├── config/                              # Edition config (patient vs clinician)
│   ├── localization/                        # Trilingual EN/FR/Modern Standard Arabic (Fos7a) strings & RTL helpers
│   ├── router/                              # GoRouter navigation & adaptive mobile/rail shell
│   └── theme/                               # MindTokens, lab_theme, mind_motion, display comfort & previews
├── core/
│   ├── diagnostics/                         # Zero-PHI reliability & storage quarantine telemetry
│   ├── export/                              # Cross-platform PDF & PNG exporter abstraction
│   ├── notifications/                       # Local daily gentle check-in reminders
│   ├── safety/                              # Offline crisis regex detector & unblockable Tunisian hotlines
│   ├── security/                            # Biometric app lock, PBKDF2-SHA256 & AES-GCM cipher
│   └── widgets/                             # MindButton, MindPressable, MindSheet, MindToast, MindQrCodeView, etc.
└── features/
    ├── auth/                                # Clinic QR/PIN login, first-login PIN update & lock setup
    ├── backup/                              # Password-encrypted offline backup export/restore
    ├── case_file/                           # Deconstruction archives & sanitized case summaries
    ├── clinic_sync/                         # Offline clinic account, invite tokens & sync inbox repository
    ├── clinician/                           # Psychiatrist Workspace, QR scanner/bridge, A4 PDF, EHR record sheets
    ├── home/                                # Adaptive daily check-in, post-visit focus card & weekly rhythm
    ├── insights/                            # PersonalBaseline, Recovery Ledger, Forensic Loop Map & milestones
    ├── investigation/                       # Options-first AI cognitive deconstruction & case repository
    ├── journal/                             # Local compressed journal memory vault
    ├── journey/                             # Reflective activity detail & progression flows
    ├── mind_trace/                          # Multi-moment daily tracking, affect taxonomy & context tags
    ├── observatory/                         # Non-diagnostic symptom log & 300+ catalog explorer
    ├── onboarding/                          # Single-screen accessible welcome (EN/FR/AR, Start -> /, Sign in -> /auth)
    ├── profile/                             # Psychological profile overview & sharing preferences
    ├── progress/                            # Longitudinal observation analytics helpers
    ├── settings/                            # Compact 1-row header, Daylight/Dark/Auto, Text size, Language & Accessibility sheet
    ├── support/                             # Grounding exercises, micro-actions, routine anchors & relief checks
    ├── tools/                               # Quick calm breathing sheet & cognitive reframe drills
    └── track/                               # Month calendar, mood picker, somatic sliders & intraday timeline
```

- **Framework:** Flutter (`Dart >= 3.10.0 < 4.0.0`)
- **State Management:** `flutter_riverpod` (`NotifierProvider`, `AsyncNotifierProvider`)
- **Navigation:** `go_router`
- **Hardware & Document I/O:** `mobile_scanner`, `share_plus`, `pdf`, `printing`, `file_selector`, `path_provider`
- **Storage, Lock & Crypto:** `shared_preferences`, `flutter_secure_storage`, `cryptography`, `crypto`, `local_auth`, `flutter_local_notifications`

---

## Getting Started & Verification

```powershell
# 1. Fetch dependencies
flutter pub get

# 2. Static analysis (0 issues required)
flutter analyze --no-pub

# 3. Run full test suite (683 passing tests)
flutter test

# 4. Run Patient or Psychiatrist Edition locally
flutter run
flutter run -t lib/main_clinician.dart

# 5. Build debug APK with native QR camera & PDF share plugins
flutter build apk --debug
```

---

## Pre-Launch Gate & Ethical Guardrails

Before onboarding **any** real user or clinic account, teams MUST complete [`docs/PRODUCTION_LAUNCH_CHECKLIST.md`](docs/PRODUCTION_LAUNCH_CHECKLIST.md):

- **AI Billing & Data Protection:** Development runs on the free Firebase Spark tier with `MockInvestigatorService` (`DEV_MOCK_GEMINI_KEY`) as default. Free-tier AI endpoints must NEVER receive real personal data; production launch requires moving to a paid tier with Cloud Billing spend caps and a server-side proxy (`AI_PROXY_URL`).
- **Clinical & Ethical Scope:** Mindora is a reflective self-awareness tool **inspired by CBT** principles. It is not a medical device, never diagnoses, never predicts relapse, and never provides diet, weight, or calorie advice.
- **Crisis Safety Net:** Offline regex detection in [`crisis_keywords.dart`](lib/core/safety/crisis_keywords.dart) and [`safety_interceptor.dart`](lib/core/safety/safety_interceptor.dart) surfaces immediate callable Tunisian emergency support (`80 10 50 50`, `190`, `198`).
- **Clinically Dignified UI:** Strict zero-emoji policy across all application widgets, sheets, clinical PDFs, and EHR exports.

---

## License

This project is licensed under the MIT License (no standalone `LICENSE` file is included in this repository).
