import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/lab_theme.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../../investigation/presentation/widgets/vagal_breathing_visualizer.dart';

/// Opens a focused Quick Calm 4-4-4-4 box breathing modal bottom sheet with a
/// non-pressuring "stop anytime" control.
Future<void> showQuickCalmBreathingSheet(
  BuildContext context,
  AppStrings strings,
) {
  HapticFeedback.lightImpact();
  return showMindSheet<void>(
    context: context,
    title: strings.quickCalmTitle,
    subtitle: strings.quickCalmSub,
    showCloseButton: true,
    padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
    builder: (_) => QuickCalmBreathingSheet(strings: strings),
  );
}

class QuickCalmBreathingSheet extends StatefulWidget {
  const QuickCalmBreathingSheet({super.key, required this.strings});

  final AppStrings strings;

  @override
  State<QuickCalmBreathingSheet> createState() =>
      _QuickCalmBreathingSheetState();
}

class _QuickCalmBreathingSheetState extends State<QuickCalmBreathingSheet> {
  bool _isActive = false;
  int _phase = 0; // 0: Inhale, 1: Hold, 2: Exhale, 3: Rest
  int _secondsLeft = 4;
  Timer? _timer;

  void _toggle() {
    HapticFeedback.mediumImpact();
    if (_isActive) {
      _stop();
    } else {
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _isActive = true;
      _phase = 0;
      _secondsLeft = 4;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_secondsLeft > 1) {
          _secondsLeft--;
        } else {
          _phase = (_phase + 1) % 4;
          _secondsLeft = 4;
          HapticFeedback.lightImpact();
        }
      });
    });
  }

  void _stop() {
    _timer?.cancel();
    setState(() {
      _isActive = false;
      _phase = 0;
      _secondsLeft = 4;
    });
  }

  String _phaseLabel() {
    switch (_phase) {
      case 0:
        return widget.strings.breatheIn;
      case 1:
        return widget.strings.breatheHold;
      case 2:
        return widget.strings.breatheOut;
      case 3:
      default:
        return widget.strings.breatheRest;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final s = widget.strings;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        VagalBreathingVisualizer(
          phase: _phase,
          secondsLeft: _secondsLeft,
          phaseText: _phaseLabel(),
          isDark: tokens.isDark,
        ),
        const SizedBox(height: 12),
        Text(
          s.pacerSub,
          textAlign: TextAlign.center,
          style: LabTheme.textStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: tokens.ink2,
            isArabic: isRtl,
          ),
        ),
        const SizedBox(height: 18),
        MindButton(
          text: _isActive ? s.stopPacer : s.startPacer,
          leadingIcon:
              _isActive ? CupertinoIcons.stop : CupertinoIcons.play_arrow,
          variant:
              _isActive ? MindButtonVariant.secondary : MindButtonVariant.primary,
          isFullWidth: true,
          onPressed: _toggle,
        ),
      ],
    );
  }
}
