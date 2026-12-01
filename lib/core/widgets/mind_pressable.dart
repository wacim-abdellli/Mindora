import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/mind_motion.dart';
import '../../app/theme/mind_tokens.dart';

/// House tactile pressable for Mindora.
///
/// Replaces stock Material ink splash ripples with crisp iOS scale + subtle
/// opacity motion, desktop pointer hover & keyboard focus ring (`Enter`/`Space`
/// activation via [FocusableActionDetector]), and optional light haptic tick.
/// Honors reduced-motion accessibility.
class MindPressable extends StatefulWidget {
  const MindPressable({
    super.key,
    required this.child,
    this.onPressed,
    this.enabled = true,
    this.semanticLabel,
    this.selected,
    this.checked,
    this.expanded,
    this.excludeChildSemantics = false,
    this.pressScale = 0.975,
    this.pressOpacity = 0.86,
    this.enableHaptic = true,
    this.borderRadius,
    this.focusNode,
    this.autofocus = false,
    this.showHoverHighlight = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final bool enabled;
  final String? semanticLabel;
  final bool? selected;
  final bool? checked;
  final bool? expanded;
  final bool excludeChildSemantics;
  final double pressScale;
  final double pressOpacity;
  final bool enableHaptic;
  final BorderRadius? borderRadius;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool showHoverHighlight;

  @override
  State<MindPressable> createState() => _MindPressableState();
}

class _MindPressableState extends State<MindPressable> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  void _handleActivate() {
    if (!widget.enabled || widget.onPressed == null) return;
    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final bool interactive = widget.enabled && widget.onPressed != null;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final tokens = context.tokens;
    final Duration duration = MindMotion.duration(context, MindMotion.fast);
    final bool isPressed = _pressed && interactive;
    final bool showHover = _hovered && interactive && widget.showHoverHighlight;
    final bool showFocus = _focused && interactive;

    Widget result = widget.child;

    if (showHover) {
      result = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: tokens.surfaceHover,
          borderRadius: widget.borderRadius,
        ),
        child: result,
      );
    }

    if (showFocus) {
      // Contrasting dual-ring halo (bg separator + focusRing) maintains >= 3.5:1
      // WCAG 1.4.11 contrast over light, dark, primary, and safety fills.
      result = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          border: Border.all(color: tokens.bg, width: 1.5),
        ),
        child: result,
      );
      result = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          border: Border.all(color: tokens.focusRing, width: 2.0),
        ),
        child: result,
      );
    }

    result = AnimatedScale(
      scale: reduceMotion ? 1.0 : (isPressed ? widget.pressScale : 1.0),
      duration: duration,
      curve: MindMotion.iosCurve,
      child: AnimatedOpacity(
        opacity: isPressed ? widget.pressOpacity : 1.0,
        duration: duration,
        curve: MindMotion.iosCurve,
        child: result,
      ),
    );

    if (widget.borderRadius != null) {
      result = ClipRRect(borderRadius: widget.borderRadius!, child: result);
    }

    result = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: interactive
          ? (_) {
              if (widget.enableHaptic) {
                HapticFeedback.selectionClick();
              }
              setState(() => _pressed = true);
            }
          : null,
      onTapUp: interactive ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: interactive ? () => setState(() => _pressed = false) : null,
      onTap: interactive ? widget.onPressed : null,
      child: result,
    );

    result = FocusableActionDetector(
      enabled: interactive,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      mouseCursor: interactive
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onShowHoverHighlight: (hovered) {
        if (_hovered != hovered) {
          setState(() => _hovered = hovered);
        }
      },
      onShowFocusHighlight: (focused) {
        if (_focused != focused) {
          setState(() => _focused = focused);
        }
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _handleActivate();
            return null;
          },
        ),
      },
      child: result,
    );

    if (interactive ||
        widget.semanticLabel != null ||
        widget.selected != null ||
        widget.checked != null ||
        widget.expanded != null) {
      return Semantics(
        container: true,
        button: interactive,
        enabled: interactive,
        selected: widget.selected,
        checked: widget.checked,
        expanded: widget.expanded,
        excludeSemantics: widget.excludeChildSemantics,
        label: widget.semanticLabel,
        child: result,
      );
    }

    return result;
  }
}
