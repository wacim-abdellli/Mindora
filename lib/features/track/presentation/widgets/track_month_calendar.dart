import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_card.dart';
import '../../../../core/widgets/mind_pressable.dart';
import '../../../../core/widgets/mood_emblem.dart';
import '../../../mind_trace/domain/mind_trace_model.dart';
import 'track_mood_utils.dart';

/// Calming open circular monthly calendar with subtle mood halos, dot leading
/// anchors, and day-filter selection strip shared across Track & Progress views.
class TrackMonthCalendar extends StatelessWidget {
  const TrackMonthCalendar({
    super.key,
    required this.month,
    required this.traces,
    required this.selectedDateKey,
    required this.strings,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.canGoNextMonth,
    required this.onSelectDateKey,
    this.onInspectTrace,
  });

  final DateTime month;
  final List<MindTraceModel> traces;
  final String? selectedDateKey;
  final AppStrings strings;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final bool canGoNextMonth;
  final ValueChanged<String?> onSelectDateKey;
  final ValueChanged<MindTraceModel>? onInspectTrace;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final firstDayOffset = DateTime(month.year, month.month, 1).weekday - 1;
    final totalCells = ((daysInMonth + firstDayOffset + 6) ~/ 7) * 7;
    final now = DateTime.now();

    final groupedByDayKey = <String, List<MindTraceModel>>{};
    for (final t in traces) {
      groupedByDayKey.putIfAbsent(t.dateKey, () => []).add(t);
    }
    for (final list in groupedByDayKey.values) {
      list.sort((a, b) => a.effectiveTimestamp.compareTo(b.effectiveTimestamp));
    }

    final selectedList = selectedDateKey != null
        ? (groupedByDayKey[selectedDateKey] ?? const <MindTraceModel>[])
        : const <MindTraceModel>[];
    final selectedTrace = selectedList.isNotEmpty ? selectedList.last : null;
    final weekdays = strings.weekdayShortLabels;

    return MindCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${strings.monthName(month.month)} ${month.year}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ),
              IconButton(
                onPressed: onPreviousMonth,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  CupertinoIcons.back,
                  size: 20,
                  color: tokens.ink2,
                ),
                tooltip: strings.previousMonthTooltip,
              ),
              IconButton(
                onPressed: canGoNextMonth ? onNextMonth : null,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  CupertinoIcons.forward,
                  size: 20,
                  color: canGoNextMonth
                      ? tokens.ink2
                      : tokens.ink3.withValues(alpha: 0.35),
                ),
                tooltip: strings.nextMonthTooltip,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final w in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          RepaintBoundary(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 0.80,
            ),
            itemBuilder: (context, index) {
              if (index < firstDayOffset ||
                  index >= firstDayOffset + daysInMonth) {
                return const SizedBox.shrink();
              }

              final day = index - firstDayOffset + 1;
              final todayOnly = DateTime(now.year, now.month, now.day);
              final cellDate = DateTime(month.year, month.month, day);
              final isFuture = cellDate.isAfter(todayOnly);
              final dayKey =
                  '${month.year}-${month.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
              final dayList =
                  groupedByDayKey[dayKey] ?? const <MindTraceModel>[];
              final matchedTrace = dayList.isNotEmpty ? dayList.last : null;
              final isLogged = matchedTrace != null;
              final isSelected = !isFuture && selectedDateKey == dayKey;
              final isToday = day == now.day &&
                  month.month == now.month &&
                  month.year == now.year;

              final mood = isLogged
                  ? AppMood.fromKey(matchedTrace.overallMood)
                  : null;
              final moodColor = mood != null
                  ? MindTokens.moodColor(mood)
                  : tokens.m1;
              final moodFill = isLogged
                  ? tokens.moodDayColor(moodColor, matchedTrace.moodIntensity)
                  : tokens.surface2;

              Color circleBg;
              Color textColor;
              Border? circleBorder;

              if (isFuture) {
                circleBg = Colors.transparent;
                textColor = tokens.ink3.withValues(
                  alpha: tokens.isDark ? 0.68 : 0.58,
                );
                circleBorder = null;
              } else if (isSelected) {
                circleBg = isLogged ? moodFill : tokens.primary;
                textColor = isLogged
                    ? (ThemeData.estimateBrightnessForColor(circleBg) ==
                              Brightness.light
                          ? tokens.onMood
                          : tokens.ink)
                    : tokens.onPrimary;
                circleBorder = Border.all(
                  color: isLogged ? tokens.ink : tokens.primary,
                  width: 2.2,
                );
              } else if (isLogged) {
                circleBg = moodFill;
                textColor =
                    ThemeData.estimateBrightnessForColor(circleBg) ==
                        Brightness.light
                    ? tokens.onMood
                    : tokens.ink;
                circleBorder = Border.all(
                  color: moodColor.withValues(alpha: isToday ? 0.9 : 0.45),
                  width: isToday ? 1.8 : 1.2,
                );
              } else if (isToday) {
                circleBg = Colors.transparent;
                textColor = tokens.ink;
                circleBorder = Border.all(color: tokens.m1, width: 1.6);
              } else {
                // Open typographic calendar field — no rectangular grid cages.
                circleBg = Colors.transparent;
                textColor = tokens.ink2;
                circleBorder = null;
              }

              return MindPressable(
                borderRadius: BorderRadius.circular(14),
                enabled: !isFuture,
                selected: isSelected,
                excludeChildSemantics: true,
                semanticLabel:
                    '$day ${strings.monthName(month.month)}${isLogged ? ' · ${trackMoodLabel(matchedTrace.overallMood, strings)}' : ''}',
                onPressed: isFuture
                    ? null
                    : () {
                        onSelectDateKey(isSelected ? null : dayKey);
                      },
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: circleBg,
                            shape: BoxShape.circle,
                            border: circleBorder,
                          ),
                          child: Text(
                            '$day',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: (isLogged || isToday || isSelected)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: textColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        SizedBox(
                          height: 6,
                          child: isLogged
                              ? Center(
                                  child: dayList.length == 1
                                      ? Container(
                                          width: 5,
                                          height: 5,
                                          decoration: BoxDecoration(
                                            color: tokens.readableAccent(
                                              moodColor,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            for (int mIdx = 0;
                                                mIdx < dayList.take(3).length;
                                                mIdx++) ...[
                                              if (mIdx > 0)
                                                const SizedBox(width: 2),
                                              Container(
                                                width: 4.5,
                                                height: 4.5,
                                                decoration: BoxDecoration(
                                                  color: tokens.readableAccent(
                                                    MindTokens.moodColor(
                                                      AppMood.fromKey(
                                                        dayList[mIdx]
                                                            .overallMood,
                                                      ),
                                                    ),
                                                  ),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
            ),
          ),
          if (selectedDateKey != null) ...[
            const SizedBox(height: 12),
            _SelectedDayBanner(
              tokens: tokens,
              strings: strings,
              dateKey: selectedDateKey!,
              trace: selectedTrace,
              dayCount: selectedList.length,
              onInspectTrace: onInspectTrace,
              onClear: () => onSelectDateKey(null),
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectedDayBanner extends StatelessWidget {
  const _SelectedDayBanner({
    required this.tokens,
    required this.strings,
    required this.dateKey,
    required this.trace,
    required this.dayCount,
    required this.onClear,
    this.onInspectTrace,
  });

  final MindTokens tokens;
  final AppStrings strings;
  final String dateKey;
  final MindTraceModel? trace;
  final int dayCount;
  final VoidCallback onClear;
  final ValueChanged<MindTraceModel>? onInspectTrace;

  @override
  Widget build(BuildContext context) {
    final hasTrace = trace != null;
    final moodColor = hasTrace
        ? MindTokens.moodColor(AppMood.fromKey(trace!.overallMood))
        : tokens.ink2;

    final bannerText = hasTrace
        ? '${strings.filteredByDateLabel(dateKey)} · ${trackMoodLabel(trace!.overallMood, strings)} (${strings.strengthWordForIntensity(trace!.moodIntensity)})${dayCount > 1 ? ' · ${strings.momentsCountLabel(dayCount)}' : ''}'
        : strings.filteredByDateLabel(dateKey);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(
          height: 1,
          thickness: MindTokens.hairline,
          color: tokens.line,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            children: [
              if (hasTrace) ...[
                MoodEmblem(
                  moodKey: trace!.overallMood,
                  size: 18,
                  color: tokens.readableAccent(moodColor),
                ),
                const SizedBox(width: 8),
              ] else ...[
                Icon(
                  CupertinoIcons.calendar,
                  size: 16,
                  color: tokens.ink2,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: hasTrace && onInspectTrace != null
                    ? MindPressable(
                        semanticLabel: bannerText,
                        excludeChildSemantics: true,
                        borderRadius: BorderRadius.circular(10),
                        onPressed: () => onInspectTrace!(trace!),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              bannerText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.0,
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Text(
                        bannerText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: MindPressable(
                  onPressed: onClear,
                  semanticLabel: strings.showAllEntriesBtn,
                  excludeChildSemantics: true,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      maxWidth: 120,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surface2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: tokens.line,
                        width: MindTokens.hairline,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      strings.showAllEntriesBtn,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
