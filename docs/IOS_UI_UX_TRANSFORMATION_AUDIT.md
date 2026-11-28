# Mindora — Complete UI/UX Audit & Screen Inventory (Pre-iOS Transformation)

**Scope:** Read-only structural, visual, interaction, motion, and accessibility audit of `d:\Projects\mind_forensics` across both **Patient Edition** ([`lib/main.dart`](file:///d:/Projects/mind_forensics/lib/main.dart)) and **Doctor / Psychiatrist Edition** ([`lib/main_clinician.dart`](file:///d:/Projects/mind_forensics/lib/main_clinician.dart)), executed prior to Phase 5 UI/UX transformation. Business logic, Riverpod providers, safety interception (`crisis_keywords.dart`, `safety_interceptor.dart`), local AES-GCM storage, and localization (`app_strings.dart`) remain untouched.

---

## 1. Architecture, State, Routing & Assets Snapshot

- **Architecture:** Clean feature-first modular layout (`lib/app/`, `lib/core/`, `lib/features/<feature>/{domain,data,controllers,presentation}`).
- **State Management:** Riverpod 3 (`NotifierProvider`, `AsyncNotifierProvider`, `Provider`) with AES-256-GCM encrypted persistence (`SharedPreferences` + `FlutterSecureStorage` + `SecureKeyManager`).
- **Routing:** `GoRouter` (`lib/app/router/app_router.dart`) with strict dual-edition isolation (`AppEditionConfig`), 5 persistent Patient branches (`Today /home`, `My days /track`, `Talk /companion`, `Patterns /insights`, `Me /profile`), pushed patient sub-routes (`/observatory`, `/case/:id`, `/profile/conditions`), auth routes (`/auth`, `/clinic-welcome`, `/onboarding`), and Clinician routes (`/clinician-auth`, `/clinician`, `/clinician/patient/:id`).
- **Localization & Typography:** Trilingual `EN / FR / Tunisian AR (RTL)` dictionary (`lib/app/localization/app_strings.dart`); bundled `Inter` (weights 400–700) and `Noto Sans Arabic` (weights 400, 600, 700), plus `cupertino_icons: ^1.0.8`.
- **Palette Guardrails (`AGENTS.md` Rule 6):** Warm Alabaster Daylight (`#FAF9F6` ground, `#FFFFFF` surface, `#F3F1EC` surface2, `#111114` carbon primary, `#0D9488`/`#0F766E` teal focus/accent) and Vercel Obsidian Dark (`#09090B` ground, `#111114` surface, `#18181C` surface2, `#FAFAFA` primary, `#2DD4BF` teal focus/accent), zero purple, zero `#000000`, zero emojis.

---

## 2. Complete Screen & Modal Inventory (76 Presentation Files)

### A. Entry, Auth & Onboarding (4 files)
1. `lib/features/auth/presentation/auth_screen.dart` — Clinic-only patient login (QR scanner hero, fallback QR code dialog, ID + PIN form, language/comfort strip, emergency link).
2. `lib/features/auth/presentation/clinic_welcome_screen.dart` — First-login safety notice & optional PIN update.
3. `lib/features/clinician/presentation/clinician_auth_screen.dart` — Doctor workspace clinic PIN setup/unlock & biometric gate.
4. `lib/features/onboarding/presentation/onboarding_screen.dart` — 5-step options-first personalization flow.

### B. Primary Patient Tabs & Cards (18 files)
5. `lib/app/router/scaffold_with_nav_bar.dart` — 5-tab mobile dock + expanded desktop `NavigationRail`.
6. `lib/features/home/presentation/home_screen.dart` (`Today`) + `home_daily_check_in_card.dart`, `home_post_visit_focus_card.dart`, `home_clinical_pulse_card.dart`, `home_weekly_rhythm_card.dart`, `home_active_case_card.dart`, `home_organic_exercise_art.dart`.
7. `lib/features/track/presentation/track_screen.dart` (`My days`) + `track_month_calendar.dart`, `track_mood_picker.dart`, `track_mood_utils.dart`, `progressive_details_sheet.dart`, `track_entry_detail_sheet.dart`.
8. `lib/features/insights/presentation/insights_screen.dart` (`Patterns`) + `forensic_loop_map_card.dart`, `observed_stabilizers_card.dart`, `discovery_milestones_card.dart`, `mood_aura_poster_sheet.dart`.

### C. Talk, Case Report, Observatory, Profile, Settings & Support (39 files)
9. **Talk (`flash_case_screen.dart`):** `ai_companion_hub_view.dart`, `live_dialogue_view.dart`, `companion_context_bridge_card.dart`, `ai_engine_config_sheet.dart`, `custom_ai_instructions_sheet.dart`, `vagal_breathing_visualizer.dart`.
10. **Case Report & Journal:** `case_report_screen.dart`, `clinical_export_preview_sheet.dart`, `journal_memory_sheet.dart`.
11. **Observatory & Journey:** `inner_observatory_screen.dart`, `journey_activity_detail_screen.dart`, `add_discovery_sheet.dart`, `custom_perspective_sheet.dart`, `custom_symptom_sheet.dart`, `symptom_assessment_sheet.dart`, `symptom_library_view.dart`.
12. **Support & Tools:** `contextual_support_sheet.dart`, `breathing_exercise_card.dart`, `grounding_exercise_card.dart`, `micro_action_card.dart`, `perspective_exploration_card.dart`, `relief_micro_check_card.dart`, `routine_anchor_card.dart`, `quick_calm_breathing_sheet.dart`, `reframe_drill_card.dart`.
13. **Mind Trace legacy sheets:** `daily_mind_trace_stepper.dart`, `thought_trace_detail_sheet.dart`, `trace_entry_detail_sheet.dart`, `trace_investigation_sheet.dart`.
14. **Profile (`My Story`):** `psychological_profile_screen.dart`, `psychological_profile_view.dart`, `clinical_condition_search_sheet.dart`, `condition_status_bottom_sheet.dart`, `edit_about_me_sheet.dart`, `edit_communication_sheet.dart`, `edit_experiences_sheet.dart`, `edit_goals_sheet.dart`, `edit_personal_context_sheet.dart`, `edit_symptoms_sheet.dart`, `privacy_management_sheet.dart`.
15. **Settings (`Me`):** `settings_screen.dart`, `clinical_sharing_history_sheet.dart`.

### D. Doctor / Psychiatrist Edition & Clinic Handoff Modals (11 files)
16. `lib/features/clinician/presentation/clinician_shell_screen.dart` (3-tab `Patients`, `Overview`, `Practice` + tablet/desktop master-detail split).
17. `lib/features/clinician/presentation/clinician_patient_detail_screen.dart` (4-tab clinical dossier: `Overview`, `Timeline`, `Cases`, `Notes`).
18. `lib/features/clinician/presentation/widgets/create_patient_account_sheet.dart`, `clinician_record_editor_sheets.dart`, `compose_post_visit_focus_sheet.dart`, `clinical_brief_preview_sheet.dart`, `import_patient_packet_sheet.dart`, `import_care_focus_sheet.dart`, `mind_qr_scanner_sheet.dart`, `pre_visit_brief_sheet.dart`, `share_with_psychiatrist_sheet.dart`.

*(Plus `lib/core/safety/` emergency dialogs and `lib/core/security/lock_overlay.dart`.)*

---

## 3. Prioritized UI/UX Audit Findings

| Priority | Category | Verified Evidence in Codebase | Root Cause / Impact | Resolution Target |
| :--- | :--- | :--- | :--- | :--- |
| **P0** | Material vs. iOS Fragmentation | `cupertino_icons` has only 1 usage in `lib/`; `13` raw `CircularProgressIndicator`, `18` raw `showModalBottomSheet`, `3` raw `AlertDialog`, `4` `MaterialPageRoute` | Inconsistent Android/Material widgets (`ElevatedButton`, flat `AppBar`, Android transitions) break native iOS feel and swipe-back ergonomics. | Introduce `MindSpinner`, `MindNavBar`, `MindLargeTitleHeader`, `MindInsetGroup`, `CupertinoIcons`, `CupertinoPageTransitionsBuilder`, and `CupertinoPageRoute`. |
| **P0** | Over-Boxed Cards & Missing Inset Groups | Repeated `1px`-bordered `MindCard` stacks in `SettingsScreen`, `PsychologicalProfileView`, `InsightsScreen`, `InnerObservatoryScreen`, `ClinicianPatientDetailScreen` | Creates heavy visual boxes instead of calm Apple HIG grouped list hierarchy with `0.5px` inset hairlines. | Build `MindInsetGroup` + `MindListRow` + `MindSectionHeader` and convert list/settings/history/dossier sections. |
| **P0** | Decorative Gradient Noise | `AmbientScaffold` renders a `440px` `RadialGradient` mood wash at the top of `Home`, `Track`, `Auth`, `ClinicWelcome` | Adds decorative haze behind primary typography; Apple HIG favors pure quiet ground surfaces (`#FAF9F6` / `#09090B`). | Replace `AmbientScaffold` gradient with pure `tokens.bg` ground while keeping animated active mood accents focused on mood controls and charts. |
| **P1** | Navigation Chrome | `ScaffoldWithNavBar` & `ClinicianShellScreen` use rounded floating pills (`26–28dp`) + heavy shadow + Material-style capsule indicators | Floating Material/custom pill eats screen bottom margin and feels un-native compared to iOS translucent anchored bottom bars. | Refactor mobile nav into frosted translucent anchored iOS tab bars (`BackdropFilter`, `0.5px` top hairline, `CupertinoIcons`), preserving wide `NavigationRail`. |
| **P1** | Segmented Control & Switch Craft | `MindSegmented` draws static bordered cells instead of a sliding iOS thumb; `MindSwitch` has heavy `1.5px` borders & flat styling | Lacks signature tactile iOS sliding-thumb motion and crisp Apple control proportions. | Upgrade `MindSegmented` with `AnimatedAlign` sliding thumb + RTL support; refine `MindSwitch` to `51x31` pill inside `60x48` target. |
| **P1** | Incomplete Loading/Error States & Legacy Files | `PsychologicalProfileView` renders raw `Text('Error: $err')` & bare `CircularProgressIndicator`; `CaseReportScreen` & `InnerObservatoryScreen` use old font sizes (`13px`, uppercase `letterSpacing: 1.0`), raw `AlertDialog`s | Visual inconsistency on secondary routes; poor recovery UX on errors. | Replace raw errors/spinners with `MindErrorState` & `MindSpinner`; harmonize secondary screens to `MindNavBar`, `MindInsetGroup`, `MindDialog`. |
| **P1** | Centralized Motion Grammar | Timing constants scattered (`110ms`, `180ms`, `200ms`, `700ms`); Android page transitions default on Android | Transitions feel uneven across push routes, sheets, and micro-interactions. | Create `MindMotion` durations & curves with global `MindMotion.duration(context, ...)` reduced-motion gating and `CupertinoPageTransitionsBuilder`. |
