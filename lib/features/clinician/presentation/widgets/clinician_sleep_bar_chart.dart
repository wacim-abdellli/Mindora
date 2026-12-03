import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/localization/mind_formatters.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../track/presentation/widgets/track_mood_utils.dart';

/// Clean 7-night visual sleep bar chart + mood dot strip built for 2-second
/// visual clinical scanning. Highlights short sleep (< 6.0h) in `tokens.safety`
/// and draws an explicit hour value above each logged night.
class ClinicianSleepBarChart extends StatelessWidget {
  const ClinicianSleepBarChart({
    super.key,
    required this.days,
    required this.strings,
  });

  final List<
    ({
      DateTime day,
      double? sleepHours,
      String? moodKey,
      int? moodIntensity,
      int? energyLevel,
    })
  >
  days;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    const double maxBarHeight = 52.0;
    const double maxHours = 10.0;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final item in days)
            Expanded(
              child: _DaySleepColumn(
                day: item.day,
                sleepHours: item.sleepHours,
                moodKey: item.moodKey,
                maxBarHeight: maxBarHeight,
                maxHours: maxHours,
                strings: strings,
                tokens: tokens,
              ),
            ),
        ],
      ),
    );
  }
}

class _DaySleepColumn extends StatelessWidget {
  const _DaySleepColumn({
    required this.day,
    required this.sleepHours,
    required this.moodKey,
    required this.maxBarHeight,
    required this.maxHours,
    required this.strings,
    required this.tokens,
  });

  final DateTime day;
  final double? sleepHours;
  final String? moodKey;
  final double maxBarHeight;
  final double maxHours;
  final AppStrings strings;
  final MindTokens tokens;

  @override
  Widget build(BuildContext context) {
    final h = sleepHours;
    final hasSleep = h != null;
    final isShort = hasSleep && h < 6.0;
    final barHeight = hasSleep
        ? ((h / maxHours) * maxBarHeight).clamp(8.0, maxBarHeight)
        : 4.0;
    final barColor = !hasSleep
        ? tokens.lineStrong
        : (isShort ? tokens.safety : tokens.accentInk);
    final labelStr = hasSleep ? MindFormatters.hours(h, strings) : '–';
    final moodColor = moodKey != null
        ? tokens.readableAccent(trackMoodOptionFor(moodKey!).color)
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              labelStr,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: hasSleep ? FontWeight.w600 : FontWeight.w400,
                color: isShort
                    ? tokens.safety
                    : (hasSleep ? tokens.ink : tokens.ink3),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: maxBarHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 14,
                height: barHeight,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (moodColor != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: moodColor,
                  ),
                ),
                const SizedBox(width: 3),
              ],
              Text(
                strings.weekdayInitial(day.weekday),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w500,
                  color: tokens.ink3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
