import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kDisplayComfortPrefKey = 'mf_display_comfort_v1';
const String kTextScaleTierPrefKey = 'mf_text_scale_tier_v1';
const String kSimpleModePrefKey = 'mf_simple_mode_v1';

/// Readability text-scaling tiers (Phase 4/5): Normal `1.0x`, Large `1.15x`,
/// Biggest `1.30x` (clamped with OS accessibility scale up to `2.0x`).
enum TextScaleTier {
  normal(1.0),
  large(1.15),
  extraLarge(1.30);

  const TextScaleTier(this.factor);

  final double factor;

  static TextScaleTier fromString(String? raw) {
    return switch ((raw ?? '').trim().toLowerCase()) {
      'large' => TextScaleTier.large,
      'extralarge' || 'extra_large' || 'biggest' => TextScaleTier.extraLarge,
      _ => TextScaleTier.normal,
    };
  }
}

/// Overridden at app startup so Comfort & Clarity Mode renders cleanly
/// from Frame 1 with zero visual jump.
final initialComfortModeProvider = Provider<bool>((ref) => false);

/// Overridden at app startup so the chosen 3-tier text size renders from Frame 1.
final initialTextScaleTierProvider = Provider<TextScaleTier>((ref) {
  return ref.watch(initialComfortModeProvider)
      ? TextScaleTier.large
      : TextScaleTier.normal;
});

final displayComfortProvider =
    NotifierProvider<DisplayComfortController, bool>(
  DisplayComfortController.new,
);

final textScaleTierProvider =
    NotifierProvider<TextScaleTierController, TextScaleTier>(
  TextScaleTierController.new,
);

/// Overridden at app startup so Dual-Density Simple Mode renders from Frame 1.
final initialSimpleModeProvider = Provider<bool>((ref) => false);

final simpleModeProvider = NotifierProvider<SimpleModeController, bool>(
  SimpleModeController.new,
);

/// Controls universal Comfort & Clarity Mode (+15% or +30% clamped readable
/// text and boosted borders/contrast) for older eyes, tired evenings, and bright rooms.
class DisplayComfortController extends Notifier<bool> {
  static Future<bool> loadInitial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(kDisplayComfortPrefKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  bool build() => ref.watch(initialComfortModeProvider);

  void _setRaw(bool enabled) {
    if (state != enabled) {
      state = enabled;
    }
  }

  Future<void> setComfortMode(bool enabled) async {
    state = enabled;
    final nextTier = enabled
        ? (ref.read(textScaleTierProvider) == TextScaleTier.extraLarge
            ? TextScaleTier.extraLarge
            : TextScaleTier.large)
        : TextScaleTier.normal;
    ref.read(textScaleTierProvider.notifier)._setRaw(nextTier);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kDisplayComfortPrefKey, enabled);
      await prefs.setString(kTextScaleTierPrefKey, nextTier.name);
    } catch (_) {
      // Best-effort local persistence; in-memory state remains responsive.
    }
  }

  Future<void> toggle() => setComfortMode(!state);
}

/// Manages 3-tier live text scaling (`normal` 1.0x, `large` 1.15x, `extraLarge` 1.30x)
/// while keeping [displayComfortProvider] synchronized for high-contrast borders.
class TextScaleTierController extends Notifier<TextScaleTier> {
  static Future<TextScaleTier> loadInitial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedTier = prefs.getString(kTextScaleTierPrefKey);
      if (savedTier != null && savedTier.isNotEmpty) {
        return TextScaleTier.fromString(savedTier);
      }
      final comfort = prefs.getBool(kDisplayComfortPrefKey) ?? false;
      return comfort ? TextScaleTier.large : TextScaleTier.normal;
    } catch (_) {
      return TextScaleTier.normal;
    }
  }

  @override
  TextScaleTier build() => ref.watch(initialTextScaleTierProvider);

  void _setRaw(TextScaleTier tier) {
    if (state != tier) {
      state = tier;
    }
  }

  Future<void> setTier(TextScaleTier tier) async {
    state = tier;
    final comfortEnabled = tier != TextScaleTier.normal;
    ref.read(displayComfortProvider.notifier)._setRaw(comfortEnabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kTextScaleTierPrefKey, tier.name);
      await prefs.setBool(kDisplayComfortPrefKey, comfortEnabled);
    } catch (_) {
      // Best-effort local persistence; in-memory state remains responsive.
    }
  }
}

/// Controls Version C Simple Mode: giant >= 64dp routine options on Today,
/// 3-tab bottom bar (Today, My days, Me), zero secondary clutter, and prominent crisis access.
class SimpleModeController extends Notifier<bool> {
  static Future<bool> loadInitial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(kSimpleModePrefKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  bool build() => ref.watch(initialSimpleModeProvider);

  Future<void> setSimpleMode(bool enabled) async {
    state = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kSimpleModePrefKey, enabled);
    } catch (_) {
      // Best-effort local persistence; in-memory state remains responsive.
    }
  }

  Future<void> toggle() => setSimpleMode(!state);
}
