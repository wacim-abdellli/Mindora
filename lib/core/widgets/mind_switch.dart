import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/mind_motion.dart';
import '../../app/theme/mind_tokens.dart';

/// Accessible iOS-proportioned toggle switch reading [MindTokens] exclusively
/// (`51x31` visual track inside a `58x48dp` hit target).
///
/// Supports pointer hover, keyboard focus (`Tab` + `Enter`/`Space`), RTL thumb
/// travel, and WCAG 1.4.11 compliant track/thumb contrast in both themes.
class MindSwitch extends StatefulWidget {
  const MindSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.semanticLabel,
    this.focusNode,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;
  final String? semanticLabel;
  final FocusNode? focusNode;

  @override
  State<MindSwitch> createState() => _MindSwitchState();
}

class _MindSwitchState extends State<MindSwitch> {
  bool _focused = false;
  bool _hovered = false;

  void _toggle() {
    if (!widget.enabled || widget.onChanged == null) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final interactive = widget.enabled && widget.onChanged != null;
    final duration = MindMotion.duration(context, MindMotion.standard);

    return Semantics(
      toggled: widget.value,
      enabled: interactive,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: interactive,
        focusNode: widget.focusNode,
        mouseCursor: interactive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        onShowHoverHighlight: (hovered) {
          if (_hovered != hovered) setState(() => _hovered = hovered);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: interactive ? _toggle : null,
          child: SizedBox(
            width: 58,
            height: 48,
            child: Center(
              child: Opacity(
                opacity: interactive ? 1.0 : 0.42,
                child: AnimatedContainer(
                  duration: duration,
                  curve: MindMotion.iosCurve,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                    border: Border.all(
                      color: _focused && interactive
                          ? tokens.focusRing
                          : Colors.transparent,
                      width: 2.0,
                    ),
                  ),
                  child: AnimatedContainer(
                    duration: duration,
                    curve: MindMotion.iosCurve,
                    width: 51,
                    height: 31,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: widget.value
                          ? tokens.switchOnTrack
                          : (_hovered && interactive
                                ? Color.alphaBlend(
                                    tokens.surfaceHover,
                                    tokens.switchOffTrack,
                                  )
                                : tokens.switchOffTrack),
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                      border: Border.all(
                        color: widget.value
                            ? tokens.accentInk
                            : tokens.lineStrong,
                        width: widget.value ? 1.0 : MindTokens.hairline,
                      ),
                    ),
                    child: AnimatedAlign(
                      duration: duration,
                      curve: MindMotion.iosCurve,
                      alignment: widget.value
                          ? AlignmentDirectional.centerEnd
                          : AlignmentDirectional.centerStart,
                      child: Container(
                        width: 25,
                        height: 25,
                        decoration: BoxDecoration(
                          color: widget.value
                              ? tokens.switchThumbOn
                              : tokens.ink3,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: tokens.ink.withValues(alpha: 0.14),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
