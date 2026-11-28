import 'package:flutter/cupertino.dart';

import '../../app/theme/mind_tokens.dart';

/// Calm native-iOS loading indicator wrapping [CupertinoActivityIndicator].
///
/// Automatically pauses spinning when reduced-motion accessibility is enabled.
class MindSpinner extends StatelessWidget {
  const MindSpinner({
    super.key,
    this.radius = 10.0,
    this.size,
    this.color,
    this.semanticLabel,
  });

  final double radius;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final effectiveRadius = size != null ? size! / 2 : radius;
    final indicator = CupertinoActivityIndicator(
      radius: effectiveRadius,
      animating: !reduceMotion,
      color: color ?? tokens.ink2,
    );
    if (semanticLabel == null || semanticLabel!.trim().isEmpty) {
      return indicator;
    }
    return Semantics(
      label: semanticLabel,
      child: indicator,
    );
  }
}
