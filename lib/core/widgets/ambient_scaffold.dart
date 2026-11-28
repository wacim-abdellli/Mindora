import 'package:flutter/material.dart';

import '../../app/theme/mind_motion.dart';
import '../../app/theme/mind_tokens.dart';

/// Ambient theme-aware scaffold displaying a whisper-subtle top mood wash in
/// Warm Alabaster Light and Vercel Obsidian Dark while keeping surfaces crisp.
class AmbientScaffold extends StatelessWidget {
  const AmbientScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.extendBody = false,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final glowColor = tokens.glow > 0
        ? tokens.m1.withValues(alpha: tokens.glow)
        : Colors.transparent;

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: appBar,
      extendBody: extendBody,
      bottomNavigationBar: bottomNavigationBar,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (tokens.glow > 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 220,
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: glowColor),
                    duration: MindMotion.duration(context, MindMotion.gentle),
                    builder: (context, animatedGlow, _) {
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              animatedGlow ?? glowColor,
                              Colors.transparent,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          body,
        ],
      ),
    );
  }
}
