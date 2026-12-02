import 'package:flutter/material.dart';

import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_motion.dart';
import '../../app/theme/mind_tokens.dart';
import 'mind_pressable.dart';

/// iOS-inspired sliding capsule segmented selector driven strictly by [MindTokens].
///
/// Enforces minimum 48dp tap targets per option, non-color selection cues
/// (sliding elevated thumb + active border + font weight), reduced-motion safety,
/// and RTL directional sliding.
class MindSegmented extends StatelessWidget {
  const MindSegmented({
    super.key,
    required this.index,
    required this.labels,
    required this.onChanged,
    this.itemKeys,
  }) : assert(labels.length >= 2, 'MindSegmented requires at least two options'),
       assert(
         itemKeys == null || itemKeys.length == labels.length,
         'itemKeys length must match labels length',
       );

  final int index;
  final List<String> labels;
  final ValueChanged<int> onChanged;
  final List<Key?>? itemKeys;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final duration = MindMotion.duration(context, MindMotion.standard);
    final innerRadius = (tokens.buttonRadius - 3).clamp(8.0, 16.0);
    final clampedIndex = index.clamp(0, labels.length - 1);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        border: Border.all(color: tokens.line, width: MindTokens.hairline),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasFiniteWidth = constraints.maxWidth.isFinite &&
              constraints.maxWidth > 0;
          final segmentWidth =
              hasFiniteWidth ? constraints.maxWidth / labels.length : 0.0;

          return Stack(
            alignment: Alignment.center,
            children: [
              if (hasFiniteWidth)
                AnimatedPositionedDirectional(
                  duration: duration,
                  curve: MindMotion.iosCurve,
                  top: 0,
                  bottom: 0,
                  start: segmentWidth * clampedIndex,
                  width: segmentWidth,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.surface3,
                        borderRadius: BorderRadius.circular(innerRadius),
                        border: Border.all(
                          color: tokens.segmentedActiveBorder,
                          width: MindTokens.hairline,
                        ),
                        boxShadow: tokens.segmentedActiveShadows,
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++) ...[
                    if (i > 0)
                      AnimatedOpacity(
                        duration: duration,
                        opacity: (i == clampedIndex || i - 1 == clampedIndex)
                            ? 0.0
                            : 1.0,
                        child: Container(
                          width: MindTokens.hairline,
                          height: 16,
                          color: tokens.lineStrong,
                        ),
                      ),
                    Expanded(
                      child: MindPressable(
                        key: itemKeys?[i],
                        onPressed: () => onChanged(i),
                        selected: clampedIndex == i,
                        semanticLabel: labels[i],
                        excludeChildSemantics: true,
                        borderRadius: BorderRadius.circular(innerRadius),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: EdgeInsetsDirectional.symmetric(
                            horizontal: labels.length >= 4 ? 3 : 10,
                            vertical: 8,
                          ),
                          alignment: Alignment.center,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[i],
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: LabTheme.fontFamily,
                                fontFamilyFallback: LabTheme.fontFallback,
                                fontSize: labels.length >= 4 ? 12.5 : 13.5,
                                height: 1.2,
                                fontWeight: clampedIndex == i
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: clampedIndex == i
                                    ? tokens.ink
                                    : tokens.ink2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
