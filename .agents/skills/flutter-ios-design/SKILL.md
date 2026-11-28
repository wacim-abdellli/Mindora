---
name: flutter-ios-design
description: Enforces Apple Human Interface Guidelines, Flutter Cupertino conventions, native iOS interaction & motion physics, Inset Grouped list hierarchy, Warm Alabaster Daylight & Vercel Obsidian Dark token fidelity, accessibility, and production Flutter UI craft across Mindora.
---

# Flutter iOS Design & Architecture Standard (Mindora Edition)

Use this skill whenever designing, refactoring, or reviewing any screen, navigation shell, sheet, dialog, or widget in Mindora.

## 1. Visual Philosophy: Native iOS Tranquility + Mindora Identity

Mindora unites **Apple Human Interface Guidelines (HIG)** craft with Mindora's signature **Warm Alabaster Daylight** and **Vercel Obsidian Dark** identity:

- **Default Light — Warm Alabaster Daylight:**
  - Canvas (`bg`): `#FAF9F6`, Surface (`surface`): `#FFFFFF`, Secondary well (`surface2`): `#F3F1EC`, Tertiary well (`surface3`): `#EBE8E1`
  - Primary ink (`ink`): `#111114`, Secondary (`ink2`): `#52525B`, Muted (`ink3`): `#5E5E68`
  - Primary CTA (`primary` / `onPrimary`): `#111114` / `#FFFFFF`
  - Interactive focus & iOS accent ink (`focusRing` / `accentInk`): `#0D9488` / `#0F766E`
- **Dark Mode — Vercel Obsidian Dark (zero `#000000` pure black):**
  - Canvas (`bg`): `#09090B`, Surface (`surface`): `#111114`, Secondary well (`surface2`): `#18181C`, Tertiary well (`surface3`): `#222228`
  - Primary ink (`ink`): `#FAFAFA`, Secondary (`ink2`): `#A1A1AA`, Muted (`ink3`): `#8B8B96`
  - Primary CTA (`primary` / `onPrimary`): `#FAFAFA` / `#09090B`
  - Interactive focus & iOS accent ink (`focusRing` / `accentInk`): `#2DD4BF`
- **Six Clinical Mood Accents:** `Good #FFC93C`, `Calm #2DD4BF`, `Anxious #38BDF8`, `Frustrated #FF7A59`, `Heavy #94A3B8`, `Restless #FBBF24`.
- **Hard Bans:** Zero purple anywhere, zero `#000000` pure pitch black surfaces, zero decorative full-bleed background gradients behind readable screens, zero Material ink ripples (`NoSplash.splashFactory`), zero Unicode emojis anywhere in widgets or strings.

## 2. Apple HIG Hierarchy & Component Conventions

1. **Navigation & Chromes:**
   - Top-level screens use generous **Large Title** headers (`MindLargeTitleHeader`, `30–32sp`, `FontWeight.w700`, tight `-0.6` LTR / `0.0` AR tracking) with clear whitespace and subtle trailing utility pills or icon actions.
   - Pushed sub-screens use translucent frosted **`MindNavBar`** (`BackdropFilter(sigmaX: 24, sigmaY: 24)`, `tokens.navGlass`, `0.5px` bottom hairline `tokens.line`, RTL-aware `CupertinoIcons.back`).
   - Primary navigation uses a frosted translucent anchored bottom tab bar (`BackdropFilter(sigmaX: 28, sigmaY: 28)`, `0.5px` top hairline, `CupertinoIcons` outline/filled pairs, `>= 54dp` touch height, always-visible `>= 12.0sp` labels) on mobile, and a translucent sidebar rail with `0.5px` hairline dividers on wide viewports (`>= 840dp`).
   - Push navigation uses `CupertinoPageRoute` (or `CupertinoPageTransitionsBuilder` globally) so iOS swipe-back gestures work everywhere.

2. **Inset Grouped Lists Over Card Clutter:**
   - Prefer **`MindSectionHeader`** + **`MindInsetGroup`** + **`MindListRow`** over stacking multiple isolated bordered cards for settings, records, history items, timeline logs, or form groups.
   - Rows inside an inset group share one rounded container (`cardRadius: 20.0`, `0.5px` `tokens.line` border) separated by `0.5px` inset hairlines (`indent: 52dp` when leading icon badge is present, `16dp` otherwise).
   - Reserve standalone **`MindCard`** for genuine primary hero modules (check-in card, active clinical focus plan, primary chart).

3. **Cupertino-Consistent Controls:**
   - **Spinners:** Always use **`MindSpinner`** (`CupertinoActivityIndicator`, `animating: !reduceMotion`) instead of `CircularProgressIndicator`.
   - **Segmented Controls:** **`MindSegmented`** uses an iOS sliding elevated thumb (`AnimatedAlign` with `MindMotion`) over a recessed `surface2` track.
   - **Toggles:** **`MindSwitch`** matches iOS proportions (`51x31dp` visual pill centered in a `60x48dp` accessible target).
   - **Buttons:** **`MindButton`** wraps **`MindPressable`** (scale `0.975` + opacity `0.86`, zero splash ripples, optional haptic tick). Primary buttons `>= 56dp` tall; secondary controls `>= 48dp` tall.
   - **Sheets & Dialogs:** **`showMindSheet` / `MindSheet`** (`sheetRadius: 24dp`, `36x5dp` centered grabber, `0.5px` top hairline, `CupertinoIcons.xmark` close target `48x48dp`) and **`MindDialog` / `showMindConfirmDialog`** (`rowRadius: 16dp` or `20dp`, `0.5px` border, crisp `>= 48dp` buttons). Never call raw `AlertDialog` or unstyled `showModalBottomSheet`.
   - **Iconography:** Prefer `CupertinoIcons` across navigation, toolbars, chevrons (`CupertinoIcons.chevron_forward` with RTL direction awareness), privacy locks (`CupertinoIcons.lock_fill`), and status indicators.

## 3. Token & Geometry Discipline

- Never hardcode hex colors, `Colors.*`, ad-hoc box shadows, or arbitrary radii inside feature screens. Read exclusively from `context.tokens` and `Theme.of(context).textTheme`.
- Spacing adheres to the 4pt/8pt grid (`4, 8, 12, 16, 20, 24, 32`).
- Hairline borders & separators default to `MindTokens.hairline` (`0.5dp`), scaling up to `1.0dp+` automatically when Display Comfort Mode is enabled.
- Typography respects the `12.0sp` hard minimum floor everywhere, `16.0sp` default body, and `letterSpacing: 0.0` for Arabic.

## 4. Motion & Haptics Grammar (`MindMotion`)

- Fast press feedback: `140ms` (`MindMotion.fast`), `Curves.easeOutCubic`.
- Control transitions (segments, switches, expansions): `220ms` (`MindMotion.standard`), `Curves.easeOutCubic`.
- Sheets & overlays: `320ms` (`MindMotion.sheet`), `Curves.fastOutSlowIn`.
- Always pass `MindMotion.duration(context, ...)` so `MediaQuery.disableAnimationsOf(context)` cleanly collapses durations to `Duration.zero`.
- Never leave infinite repeating idle animations running inside screen views where tests settle UI frames.
- Pair discrete iOS state switches & primary saves with subtle `HapticFeedback.selectionClick()` or `lightImpact()`.

## 5. Accessibility, Safe Areas & Complete States

- Minimum interactive target: `>= 48x48dp` (`>= 56dp` height for primary CTAs).
- Wrap every custom tap target with explicit `Semantics(button: true, label: ..., selected: ...)`.
- Always handle loading (`MindSpinner` / `MindSkeleton`), empty (`MindEmptyState`), error (`MindErrorState` with retry), and success feedback (`showMindToast`).
- Honor `SafeArea` (especially top notch / Dynamic Island and bottom home indicator), `MediaQuery.viewInsetsOf(context).bottom` inside forms/sheets, and `EdgeInsetsDirectional` for seamless `EN / FR / AR (RTL)` rendering from `320px` narrow viewports up to `1440px` desktop splits.
