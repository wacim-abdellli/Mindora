import 'package:flutter/material.dart';

import 'mind_pressable.dart';

/// Legacy compatibility wrapper delegating directly to [MindPressable].
///
/// Gives existing callers keyboard focus, hover feedback, zero splash ripples,
/// reduced-motion awareness, and unified spring scale motion without spawning
/// a redundant [AnimationController].
class BouncingWidget extends StatelessWidget {
  const BouncingWidget({
    super.key,
    required this.child,
    required this.onTap,
    this.scaleDown = 0.96,
    this.duration = const Duration(milliseconds: 100),
    this.enableHaptic = true,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final Duration duration;
  final bool enableHaptic;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return MindPressable(
      onPressed: onTap,
      enabled: onTap != null,
      pressScale: scaleDown,
      enableHaptic: enableHaptic,
      semanticLabel: semanticLabel,
      borderRadius: BorderRadius.circular(16),
      child: child,
    );
  }
}

