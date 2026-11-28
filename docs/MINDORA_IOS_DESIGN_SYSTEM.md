# Mindora — Native iOS Design System (`MindTokens` + `MindMotion`)

This specification defines the unified native iOS design language for both the **Mindora Patient Sanctuary** and the **Mindora Psychiatrist Workspace**, combining Apple Human Interface Guidelines with Mindora's Warm Alabaster Daylight and Vercel Obsidian Dark palettes.

---

## 1. Color System (Zero Purple, Zero `#000000`)

| Token | Daylight (`ThemeMode.light`) | Obsidian Dark (`ThemeMode.dark`) | Role |
| :--- | :--- | :--- | :--- |
| `bg` | `#FAF9F6` | `#09090B` | Primary screen canvas |
| `surface` | `#FFFFFF` | `#111114` | Primary cards, inset list groups, sheet surface |
| `surface2` | `#F3F1EC` | `#18181C` | Recessed inputs, segmented tracks, secondary wells |
| `surface3` | `#EBE8E1` | `#222228` | Pressed/tertiary nested controls |
| `line` | `rgba(17,17,20,0.09)` | `rgba(255,255,255,0.09)` | `0.5dp` iOS hairline borders & inset row dividers |
| `lineStrong` | `rgba(17,17,20,0.18)` | `rgba(255,255,255,0.18)` | Strong interactive outlines & Comfort Mode hairline |
| `ink` | `#111114` | `#FAFAFA` | Primary headings & body ink (WCAG AAA) |
| `ink2` | `#52525B` | `#A1A1AA` | Secondary subtitles, section headers |
| `ink3` | `#5E5E68` | `#8B8B96` | Chevrons, timestamps, subtle metadata (`>= 4.5:1`) |
| `primary` / `onPrimary` | `#111114` / `#FFFFFF` | `#FAFAFA` / `#09090B` | Primary CTA fill & foreground |
| `accentInk` / `focusRing` | `#0F766E` / `#0D9488` | `#2DD4BF` / `#2DD4BF` | iOS interactive tint, links, toggles, keyboard focus ring |
| `safety` / `safetySoft` | `#BE123C` / `#FFF1F2` | `#FB7185` / `#2C1219` | Crisis shield, destructive confirmation, clinical alerts |
| `navGlass` | `rgba(250,249,246,0.88)` | `rgba(17,17,20,0.86)` | Translucent `BackdropFilter` top/bottom chrome |

**Six Clinical Mood Accents (paired always with vector `MoodFace` + label):**
`Good #FFC93C` · `Calm #2DD4BF` · `Anxious #38BDF8` · `Frustrated #FF7A59` · `Heavy #94A3B8` · `Restless #FBBF24`

---

## 2. Typography (`Inter` LTR · `Noto Sans Arabic` RTL)

- Arabic always enforces `letterSpacing: 0.0` so cursive ligatures remain unbroken.
- Hard minimum floor across the entire app: `12.0sp` (no micro-labels below `12sp`).

| Style Role | Font Size | Weight | Line Height | Tracking (LTR) | Usage |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Large Title (`displayLarge`) | `31sp` | `w700` | `1.12` | `-0.7` | Top-level iOS screen titles (`Today`, `My days`, `Me`, `Patients`) |
| Title 2 (`headlineMedium`) | `21sp` | `w700` | `1.20` | `-0.4` | Modal titles, onboarding questions |
| Headline (`titleLarge`) | `17sp` | `w600` | `1.25` | `-0.25` | Inline `MindNavBar` titles, primary card titles |
| Subhead / Section (`titleMedium`) | `16sp` | `w600` | `1.30` | `-0.15` | Hero module headers |
| Body (`bodyLarge`) | `16sp` | `w400` | `1.50` | `0.0` | Primary prose, notes, chat messages |
| Callout (`bodyMedium`) | `15sp` | `w400` | `1.46` | `0.0` | Secondary body copy & descriptions |
| Subheadline / Row (`titleSmall`) | `14sp` | `w600` | `1.35` | `0.0` | Settings group headers, chip labels |
| Footnote (`bodySmall`) | `13.5sp` | `w400` | `1.45` | `0.0` | Supporting hints & timestamps |
| Caption (`labelSmall`) | `12.0sp` | `w600` | `1.25` | `0.0` | Tab bar labels, badges, metadata floor |

---

## 3. Spacing, Geometry, Materials & Iconography

- **4pt / 8pt Spacing Scale (`MindTokens`):** `sp4 = 4`, `sp8 = 8`, `sp12 = 12`, `sp16 = 16`, `sp20 = 20`, `sp24 = 24`, `sp32 = 32`.
- **Corner Radii:**
  - `cardRadius`: `20.0` (hero cards & `MindInsetGroup`)
  - `tileRadius`: `16.0` (mood selector tiles & embedded callouts)
  - `rowRadius`: `16.0` (dialogs & action list rows)
  - `buttonRadius`: `14.0` (CTAs & segmented controls)
  - `inputRadius`: `12.0` (fields, banners, toasts)
  - `sheetRadius`: `24.0` (bottom sheet top corners)
  - `chipRadius`: `99.0` (pills & filter chips)
- **Hairlines & Elevation:** `MindTokens.hairline = 0.5dp` for iOS dividers and dark/light borders; Light mode cards use whisper-subtle elevation (`opacity 0.035–0.055`, no heavy muddy drop shadows).
- **Frosted Bars:** `BackdropFilter(filter: ImageFilter.blur(sigmaX: 24–28, sigmaY: 24–28))` over `tokens.navGlass` bounded by a `0.5dp` `tokens.line` edge.
- **Iconography:** Unified `CupertinoIcons` stroke language across navigation bars, bottom tabs, chevrons (`CupertinoIcons.chevron_forward` RTL-aware), switches, locks, and actions.

---

## 4. Motion Grammar (`MindMotion`)

- `fast`: `140ms`, `Curves.easeOutCubic` — tactile `MindPressable` scale (`0.975`) & opacity (`0.86`).
- `standard`: `220ms`, `Curves.easeOutCubic` — `MindSegmented` sliding thumb, `MindSwitch` thumb travel, accordion expand/collapse.
- `sheet`: `320ms`, `Curves.fastOutSlowIn` — bottom sheets & overlay entrances.
- `gentle`: `380ms`, `Curves.easeOutCubic` — state reveals & toast settle.
- **Page Transitions:** Global `CupertinoPageTransitionsBuilder()` on all platforms enabling horizontal parallax push & edge swipe-back.
- **Reduced Motion:** `MindMotion.duration(context, ...)` always resolves to `Duration.zero` when `MediaQuery.disableAnimationsOf(context)` is enabled.
