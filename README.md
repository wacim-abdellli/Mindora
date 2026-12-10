<div align="center">

# Mindora

**Dual-Edition Mental Health Companion & Zero-Cloud Psychiatric Care Platform**

*Patients log a real daily state (mood, sleep, and optional reflection) in under 10 seconds.<br/>Psychiatrists scan an accurate 7-day clinical picture in 5 seconds before or during a visit — offline-first, trilingual (EN / FR / AR RTL), and privacy-isolated by design.*

<p>
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.38.7-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter 3.38.7" /></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.10+-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart 3.10+" /></a>
  <a href="test/"><img src="https://img.shields.io/badge/Tests-683%20Passing%20(100%20Suites)-34D399?style=flat-square" alt="Tests Passing" /></a>
  <a href="lib/"><img src="https://img.shields.io/badge/Analyzer-0%20Issues-111114?style=flat-square" alt="Zero Analyzer Issues" /></a>
  <a href="lib/app/theme/mind_tokens.dart"><img src="https://img.shields.io/badge/Design-Warm%20Alabaster%20%7C%20Vercel%20Obsidian-111114?style=flat-square" alt="Design System" /></a>
  <a href="lib/app/localization/app_strings.dart"><img src="https://img.shields.io/badge/i18n-EN%20%7C%20FR%20%7C%20AR%20(RTL)-0F766E?style=flat-square" alt="Trilingual Support" /></a>
  <a href="#license"><img src="https://img.shields.io/badge/License-MIT-34D399?style=flat-square" alt="MIT License" /></a>
</p>

<p>
  <a href="#interface-showcase">Showcase</a> ·
  <a href="#product-editions">Product Editions</a> ·
  <a href="#zero-cloud-architecture--encryption">Architecture</a> ·
  <a href="#design-system">Design System</a> ·
  <a href="#qa--seeded-test-cohort">Test Cohort</a> ·
  <a href="#getting-started">Getting Started</a> ·
  <a href="#pre-launch-gate--guardrails">Launch Gate</a>
</p>

</div>

---

## Why Mindora Exists

Most mental health tools either overwhelm distressed users with questionnaires and gamified clutter, or scatter unverified chat transcripts into cloud servers that clinicians cannot safely review in a consultation room.

Mindora splits responsibilities cleanly into **two dedicated Flutter editions** backed by an **offline-first encrypted care loop**:

- **For Patients ([`lib/main.dart`](lib/main.dart)):** **Options-first, zero-compulsory-typing** check-ins built around human words (`A little / Medium / A lot`, `Low / Okay / Full`), real sleep hours, optional structured cognitive reflection (`Talk`), and unblockable crisis hotlines (`80 10 50 50`, `190`, `198`).
- **For Psychiatrists ([`lib/main_clinician.dart`](lib/main_clinician.dart)):** **10-second** patient provisioning (3 fields + single-screen QR/PIN handover), 7-night sleep & visit-to-visit diff charts, SOAP clinical notes, `isPrivate` structural vault isolation, and 1-page printable A4 consultation briefs.

---

## Interface Showcase

All visuals below are rendered automatically from live application widgets by [`test/full_app_visual_audit_capture_test.dart`](test/full_app_visual_audit_capture_test.dart) using bundled **Inter** and **Noto Sans Arabic** font assets across mobile (`412x915`), tablet/desktop split-pane (`>= 840dp`), and narrow `320px` Arabic RTL stress viewports.

### Onboarding, Clinic Auth & Provisioned Welcome

| Welcome (`Warm Alabaster`) | Welcome (`AR RTL` · `Obsidian`) | Clinic QR & PIN Sign-In | Provisioned Clinic Welcome |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/01_onboarding_light.png" width="195" alt="Onboarding Welcome Light" /> | <img src="screenshots/vqa_ios/01b_onboarding_ar_dark.png" width="195" alt="Onboarding Welcome Arabic RTL Dark" /> | <img src="screenshots/vqa_ios/02_auth_dark.png" width="195" alt="Clinic Auth Dark" /> | <img src="screenshots/vqa_ios/22_clinic_welcome_light.png" width="195" alt="Clinic Welcome Light" /> |

### Patient Sanctuary (`Today`, `My days`, `Talk`, `Patterns`, `Me`)

| `Today` (`Warm Alabaster`) | `Today` (`Vercel Obsidian`) | `My days` Calendar & Logs | `Talk` Reflection Canvas |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/03_today_home_light.png" width="195" alt="Today Home Light" /> | <img src="screenshots/vqa_ios/04_today_home_dark.png" width="195" alt="Today Home Dark" /> | <img src="screenshots/vqa_ios/05_my_days_track_light.png" width="195" alt="My days Light" /> | <img src="screenshots/vqa_ios/06_talk_light.png" width="195" alt="Talk Light" /> |

| `Patterns` & 7-Day Sleep | `Me` Settings | `Simple Mode` (3-Tab Dock) | `Today` 320px Arabic RTL |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/07_patterns_insights_light.png" width="195" alt="Patterns Insights Light" /> | <img src="screenshots/vqa_ios/09_me_settings_light.png" width="195" alt="Me Settings Light" /> | <img src="screenshots/vqa_ios/19_patient_simple_mode_shell_dark.png" width="195" alt="Simple Mode 3-Tab Shell Dark" /> | <img src="screenshots/vqa_ios/15_today_amel_ar_rtl_320.png" width="195" alt="320px Arabic RTL Stress Render" /> |

### Psychiatrist Workspace ([`lib/main_clinician.dart`](lib/main_clinician.dart) & `/clinician`)

| Clinician Access Gate | `Patients` Triage Roster | Patient Dossier (`Obsidian`) | Adaptive Desktop Split (`>= 840dp`) |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/vqa_ios/20_doctor_auth_light.png" width="185" alt="Doctor Auth Light" /> | <img src="screenshots/vqa_ios/11_doctor_roster_light.png" width="185" alt="Doctor Roster Light" /> | <img src="screenshots/vqa_ios/13_doctor_dossier_dark.png" width="185" alt="Doctor Dossier Dark" /> | <img src="screenshots/vqa_ios/14_doctor_desktop_split_dark.png" width="340" alt="Doctor Desktop Split Dark" /> |

---

## Product Editions

Both editions adhere strictly to the **Elevated Minimalist Standard**: flat `0.5dp` hairline dividers inside top-level `MindCard` surfaces (zero nested box clutter), human-word scales instead of synthetic `/10` estimates, zero filler copy, and progressive disclosure for secondary analytics and configuration.

### 1. Patient Edition (`lib/main.dart`)

| Tab / Surface | Key Capabilities |
|:---|:---|
| **Welcome & Auth** | Single-screen `OnboardingScreen` with instant `English \| Français \| العربية` switch, `Start` (`/`), and `Sign in` (`/auth`) with clinic QR/PIN verification & forced first-login PIN rotation. |
| **`Today` (`/home`)** | Period-synchronized home (`5–11` Morning, `12–17` Afternoon, `18–4` Evening) aligning greetings, `DailyRoutineCard`, and `HomeClinicalPulseCard`, plus a compact bottom utility row (`1-min breather` and `Crisis helplines`). |
| **`My days` (`/track`)** | Single `+ Log` primary action, month heatmap, hairline-divided intraday check-in timeline, sleep hour tracking, and human-bucket intensity/energy pickers (`A little / Medium / A lot`, `Low / Okay / Full`). |
| **`Talk` (`/companion`)** | Options-first reflection companion inspired by CBT (`Fact` / `Assumption` / `Interpretation`), zero sticky banner clutter, accessible clock history button, and full local privacy toggle (`CaseModel.isPrivate`). |
| **`Patterns` (`/insights`)** | 7-day real sleep bar strip (`< 6h` alert highlighting), flattened `ObservedStabilizersCard` relief deltas, and expandable deeper longitudinal trends (`PersonalBaseline`). |
| **`Me` (`/profile`)** | Compact 1-row header, `Daylight \| Dark \| Auto` switcher, 3-tier text scale (`Normal`, `Larger`, `Biggest`), language selector, biometric app lock, and `Accessibility` bottom sheet (**Comfort & Clarity** + **Simple Mode** 3-tab dock). |

### 2. Psychiatrist Edition (`lib/main_clinician.dart` & `--dart-define=MINDORA_EDITION=clinician`)

| Surface | Key Capabilities |
|:---|:---|
| **10-Second Account Provisioning** | `CreatePatientAccountSheet` asks for 3 fields (`Name`, `Phone / Login ID`, `AR \| FR \| EN`), collapses age/condition/track presets into `Clinical setup (optional)`, and outputs a zero-scroll 1-screen QR + 6-digit PIN + PDF card handover (`MF-INVITE-V1:`). |
| **`Patients`, `Overview`, `Practice`** | Compact triage roster with sleep sparkstrips and unread indicators; daily clinical queue; practice profile, multi-tenant doctor isolation, audit log, and deterministic QA cohort seeder. Adapts automatically to master-detail split view at `>= 840dp` (`ClinicianShellScreen.splitBreakpoint`). |
| **Fast-Scan 4-Tab Patient Dossier** | **`Overview`**: 7-night deduplicated sleep bar chart (`< 6h` highlights), baseline diff table + terse signals, **Since Last Visit** delta & **Pre-Visit Brief** (when shared), diagnoses/medications/allergies (`NKA`) chart, and collapsed `More patterns & details`. **`Timeline` / `Cases`**: day-grouped sleep headers & privacy-screened cognitive reflections. **`Notes`**: `+ Add clinical note` + SOAP history rendered first, inline `Next appointment`, `Send Focus Plan`, and collapsed account management controls. |
| **1-Page Printable A4 Brief** | Pure-Dart PDF 1.4 (`595x842 pt`) supporting RTL Arabic and Latin layouts, optional clinician-notes exclusion for handouts, Android `MediaStore.Downloads` export, iOS Files exposure, Desktop Save As, and OS print/share. |

---

## Zero-Cloud Architecture & Encryption

```text
+-----------------------------------+         In-Room QR / Copy         +---------------------------------------+
|          PATIENT EDITION          |    MF-CLINIC-V1 (Gzip + AES-GCM)   |         PSYCHIATRIST EDITION          |
|         (lib/main.dart)           |  ===============================> |      (lib/main_clinician.dart)        |
|                                   |                                   |                                       |
|  * Period-Aligned Daily Check-In  |    Account Invite & Focus Plan    |  * Triage Roster + >=840dp Split Pane  |
|  * Options-First Cognitive Talk   |  <=============================== |  * 7-Night Sleep & Visit Diff Chart   |
|  * Real Sleep & Stabilizer Deltas |   MF-CAREPLAN-V1 / MF-INVITE-V1   |  * SOAP Notes, Dx / Meds / NKA Chart  |
|  * Pre-Visit Clinical Brief       |     (Gzip + PBKDF2 + AES-GCM)     |  * 1-Page Printable A4 Brief PDF      |
+-----------------------------------+        Camera Scan / Paste        +---------------------------------------+
```

- **Local Cryptographic Packets:** Packets prefixed `MF-CLINIC-V1:`, `MF-CAREPLAN-V1:`, and `MF-INVITE-V1:` compress payloads via `gzip`, verify integrity with `SHA-256`, derive keys via `PBKDF2-SHA256`, encrypt with `AES-256-GCM`, and encode ISO/IEC 18004 Byte-mode QR matrices (`MindQrCodeEncoder`).
- **Hard Privacy Firewall (`isPrivate == true`):** Exploration entries marked private are stripped structurally across sync packet builders, `ClinicSimulator`, EHR clipboard notes, `ForensicLoopLink` synthesis, and A4 PDF generation.
- **Firebase & App Check Gateway Ready (`firebase/` & `proxy/`):** Ships with local simulator defaults (`ClinicBackendMode.offlineSimulator`) alongside deployment-ready `firestore.rules`, `firestore.indexes.json`, Node 20 `mindora-clinic-functions` (`firebase/functions/`), and a TypeScript App Check AI proxy (`proxy/`, built with `npm --prefix proxy run build`).

---

## Design System

All colors, radii, elevations, and spacing derive strictly from [`MindTokens`](lib/app/theme/mind_tokens.dart) — enforcing **zero purple**, **zero `#000000` surfaces**, **zero UI emojis**, sentence-case copy, `>= 56dp` primary CTAs (`>= 48dp` interactive targets), and a `12.0sp` hard typography floor.

| Token | `Warm Alabaster` (Light Default) | `Vercel Obsidian` (Dark) | Semantic Role |
|:---|:---|:---|:---|
| `bg` | `#FAF9F6` | `#09090B` | Ground canvas |
| `surface` | `#FFFFFF` | `#111114` | Elevated cards & sheets |
| `surface2` | `#F3F1EC` | `#18181C` | Wells, fields & tracks |
| `surface3` | `#EBE8E1` | `#222228` | Active segmented thumbs & deep wells |
| `line` | `rgba(17, 17, 20, 0.09)` | `rgba(255, 255, 255, 0.09)` | `0.5dp` hairline structural borders |
| `ink` | `#111114` | `#FAFAFA` | Primary typography |
| `ink2` | `#52525B` | `#A1A1AA` | Secondary descriptive copy |
| `safety` | `#BE123C` | `#FB7185` | Crisis shield, safety alerts & `< 6h` sleep bars |

**Six Accessible Mood Accents:** `Good #FFC93C` · `Calm #2DD4BF` · `Worried #38BDF8` · `Annoyed #FF7A59` · `Low #94A3B8` · `Restless #FBBF24` (paired with drawn vector `MoodFace` geometry and readable foreground mappings).

---

## QA & Seeded Test Cohort

[`RichTestCohortSeeder`](lib/features/clinician/data/rich_test_cohort_seeder.dart) provides a deterministic 1-tap reset in the Clinician `Practice` tab (and on first debug launch) seeding 6 distinct patient states across lifecycle and consent boundaries:

| Login Identifier | Patient | Clinical & Access Scenario Covered |
|:---|:---|:---|
| `yasmine.k` | Yasmine K. | Active access · Escalating mood/sleep shifts · Visit-to-visit diff · Full chart & SOAP notes |
| `mehdi.t` | Mehdi T. | Active access · Improving trajectory · Documented `NKA` · Reviewed status |
| `salma.r` | Salma R. | Active access · Arabic RTL logs · Unreviewed status · Safety keyword alert |
| `amine.b` | Amine B. | Paused clinic access · Historical chart + preserved clinical notes |
| `ines.m` | Ines M. | Pending first login · Ready for provisional 6-digit PIN / QR onboarding verification |
| `karim.d` | Karim D. | Active access · Minimal consent scope (`notes` & `cases` hidden from clinic packet) |

---

## Repository Map & Tech Stack

```text
mind_forensics/                      # 240 lib/*.dart files · 100 test/*_test.dart suites
├── AGENTS.md                        # Operational directives, clinical safety & cost gates
├── android/ ios/ linux/ macos/ windows/  # Native multi-platform Flutter build targets
├── docs/
│   ├── IOS_UI_UX_TRANSFORMATION_AUDIT.md
│   ├── MINDORA_APPLE_IOS_MASTER_HANDOFF_PLAN.md
│   ├── MINDORA_IOS_DESIGN_SYSTEM.md
│   ├── PRODUCTION_LAUNCH_CHECKLIST.md
│   ├── production_roadmap/
│   └── ux_overhaul/                 # Research rules, overhaul specs & master prompts
├── openspec/specs/                  # 7 OpenSpec specs (clinical-sharing, cognitive-deconstruction,
│                                    # cost-and-data, crisis-safety, navigation-and-tabs,
│                                    # somatosensory-radar, ui-system)
├── firebase/                        # Firestore rules, indexes & Node 20 clinic functions
├── proxy/                           # App Check Paid-tier AI gateway (companionTurn)
├── integration_test/                # 4 emulator E2E scenarios (Welcome, Today, Tabs, Clinician)
├── screenshots/vqa_ios/             # Canonical VQA captures across phones, split-pane & 320px RTL
├── lib/
│   ├── main.dart                    # Patient Edition entrypoint
│   ├── main_clinician.dart          # Psychiatrist / Clinician Edition entrypoint
│   ├── app/                         # app_edition, localization (EN/FR/AR), GoRouter, MindTokens
│   ├── core/                        # diagnostics, export, notifications, safety, security, widgets
│   └── features/                    # auth, backup, case_file, clinic_sync, clinician, home,
│                                    # insights, investigation, journal, journey, mind_trace,
│                                    # observatory, onboarding, profile, progress, settings,
│                                    # support, tools, track
└── test/                            # 683 passing automated tests
```

- **Core Framework:** Flutter `3.38.7` (`Dart >= 3.10.0 < 4.0.0`), `flutter_riverpod`, `go_router`
- **Targets & Typography:** Android, iOS, Windows, macOS, Linux · Bundled `Inter` & `Noto Sans Arabic` fonts
- **Hardware & Document I/O:** `mobile_scanner`, `share_plus`, `pdf`, `printing`, `file_selector`, `path_provider`
- **Security & Local Storage:** `shared_preferences`, `flutter_secure_storage`, `cryptography`, `crypto`, `local_auth`, `flutter_local_notifications`

---

## Getting Started

### Prerequisites & Setup

```powershell
# 1. Install Flutter dependencies
flutter pub get

# 2. Verify static analysis (0 issues required)
flutter analyze --no-pub

# 3. Run the full automated test suite (683 tests across 100 suites)
flutter test
```

### Run & Build Commands

```powershell
# Launch Patient Edition (offline mock AI by default)
flutter run --flavor patient -t lib/main.dart

# Launch Psychiatrist / Clinician Edition
flutter run --flavor clinician -t lib/main_clinician.dart

# Regenerate VQA showcase captures into screenshots/vqa_ios/
flutter test test/full_app_visual_audit_capture_test.dart --dart-define=VQA_OUT_DIR=screenshots/vqa_ios

# Build side-by-side Android Debug APKs (com.mindforensics.mindora & .doctor) & install over USB/ADB
flutter build apk --debug --flavor patient -t lib/main.dart
flutter build apk --debug --flavor clinician -t lib/main_clinician.dart
adb install -r build/app/outputs/flutter-apk/app-patient-debug.apk
adb install -r build/app/outputs/flutter-apk/app-clinician-debug.apk

# Build the Firebase App Check AI proxy (production launch gateway)
npm --prefix proxy run build
```

<details>
<summary><strong>Compile-Time Environment Flags (<code>--dart-define</code>)</strong></summary>

| Flag | Default | Purpose |
|:---|:---|:---|
| `MINDORA_EDITION` | `patient` | Switches boot target (`patient` vs `clinician`). |
| `CLINIC_BACKEND_MODE` | `offline_simulator` | Selects offline clinic simulator vs Firebase production tenant mode. |
| `PAID_AI_BILLING_VERIFIED` | `false` | Launch gate assertion required before enabling non-simulator backend mode. |
| `AI_PROXY_URL` | `""` | HTTPS Cloud Function URL ([`proxy/README.md`](proxy/README.md)) so release binaries never embed API secrets. |
| `GEMINI_API_KEY` | `DEV_MOCK_GEMINI_KEY` | Synthetic dev-only test key (never for real patient text on free tier). |
| `GROQ_API_KEY` | `""` | Optional dev fallback key; keep disabled in favor of ZDR-enabled proxy for real users. |

</details>

---

## Pre-Launch Gate & Guardrails

Before onboarding **any** real patient or clinic cohort, deployers must complete [`docs/PRODUCTION_LAUNCH_CHECKLIST.md`](docs/PRODUCTION_LAUNCH_CHECKLIST.md) and [`AGENTS.md`](AGENTS.md):

1. **AI Billing & Data Terms:** Stay on Firebase Spark + `MockInvestigatorService` during offline development. Free-tier AI APIs must **never** receive real personal data. Production launch requires Firebase Blaze, Linked Cloud Billing + spend caps (`50% / 80% / 100%` alerts), Paid zero-training AI terms, and App Check proxy routing via `AI_PROXY_URL`.
2. **Non-Diagnostic Scope:** Mindora is a self-observation and consultation-prep companion **inspired by CBT**. It never provides diagnoses, relapse predictions, or diet/calorie/weight advice.
3. **Offline Crisis Protection:** Keyword interception in [`crisis_keywords.dart`](lib/core/safety/crisis_keywords.dart) and [`safety_interceptor.dart`](lib/core/safety/safety_interceptor.dart) surfaces immediate callable Tunisian helplines (`80 10 50 50` Ligne Verte, `190` SAMU, `198` Protection Civile).

---

## License

This project is licensed under the MIT License (no standalone `LICENSE` file is included in this repository).
