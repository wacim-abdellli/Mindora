import 'package:flutter/material.dart';

/// Centralized iOS-inspired motion tokens for Mindora.
///
/// Honors accessibility reduced-motion globally via [duration] and avoids
/// lingering idle animations so interactions remain snappy and calm.
abstract final class MindMotion {
  /// Tactile button/row press compression (`140ms`).
  static const Duration fast = Duration(milliseconds: 140);

  /// Discrete UI control state shifts: switches, segments, pills (`220ms`).
  static const Duration standard = Duration(milliseconds: 220);

  /// Card expansions and moderate content transitions (`280ms`).
  static const Duration medium = Duration(milliseconds: 280);

  /// Bottom sheet, overlay, and modal transitions (`320ms`).
  static const Duration sheet = Duration(milliseconds: 320);

  /// Subtle mood/surface color settle (`380ms`).
  static const Duration gentle = Duration(milliseconds: 380);

  /// Native iOS deceleration curve for pushes, sheets, and switches.
  static const Curve curve = Curves.easeOutCubic;

  /// Smooth asymmetric curve for modal & switcher crossfades.
  static const Curve iosCurve = Curves.fastOutSlowIn;

  /// Resolves [normal] to [Duration.zero] when Reduce Motion is active.
  static Duration duration(BuildContext context, Duration normal) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : normal;
  }

  /// Resolves [fast] with reduced-motion awareness.
  static Duration fastFor(BuildContext context) => duration(context, fast);

  /// Resolves [standard] with reduced-motion awareness.
  static Duration standardFor(BuildContext context) =>
      duration(context, standard);

  /// Resolves [medium] with reduced-motion awareness.
  static Duration mediumFor(BuildContext context) => duration(context, medium);
}
