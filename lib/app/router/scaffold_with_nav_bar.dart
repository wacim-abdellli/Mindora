import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_strings.dart';
import '../theme/display_comfort_controller.dart';
import '../theme/lab_theme.dart';
import '../theme/mind_motion.dart';
import '../theme/mind_tokens.dart';
import '../../core/widgets/mind_page_container.dart';

/// Native iOS-style frosted translucent 5-tab bar (`Today`, `My days`, `Talk`,
/// `Patterns`, `Me`) built for high legibility (`>= 54dp` hit height,
/// always-visible `>= 12sp` labels, hairline top separator, SF/Cupertino icons).
class ScaffoldWithNavBar extends ConsumerWidget {
  const ScaffoldWithNavBar({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final simpleMode = ref.watch(simpleModeProvider);
    final currentBranch = navigationShell.currentIndex;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final isExpanded = MindBreakpoints.isExpanded(width);

    final allTabs = [
      (
        branchIndex: 0,
        icon: CupertinoIcons.sun_max,
        activeIcon: CupertinoIcons.sun_max_fill,
        label: strings.navToday,
      ),
      (
        branchIndex: 1,
        icon: CupertinoIcons.calendar,
        activeIcon: CupertinoIcons.calendar_today,
        label: strings.navMyDays,
      ),
      (
        branchIndex: 2,
        icon: CupertinoIcons.chat_bubble,
        activeIcon: CupertinoIcons.chat_bubble_fill,
        label: strings.navTalk,
      ),
      (
        branchIndex: 3,
        icon: CupertinoIcons.chart_bar,
        activeIcon: CupertinoIcons.chart_bar_fill,
        label: strings.navPatterns,
      ),
      (
        branchIndex: 4,
        icon: CupertinoIcons.person,
        activeIcon: CupertinoIcons.person_fill,
        label: strings.navMe,
      ),
    ];

    final tabs = simpleMode
        ? [allTabs[0], allTabs[1], allTabs[4]]
        : allTabs;
    final matchedIdx = tabs.indexWhere((t) => t.branchIndex == currentBranch);
    final selectedTabIndex = matchedIdx >= 0 ? matchedIdx : 0;

    if (isExpanded) {
      return Scaffold(
        backgroundColor: tokens.bg,
        body: SafeArea(
          child: Row(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          key: const ValueKey<String>('patient-nav-rail'),
                          selectedIndex: selectedTabIndex,
                          onDestinationSelected: (idx) =>
                              _onTap(tabs[idx].branchIndex),
                          extended: width >= 1140,
                          backgroundColor: tokens.surface,
                          indicatorColor: tokens.navCapsuleFill,
                          selectedIconTheme: IconThemeData(
                            color: tokens.primary,
                            size: 22,
                          ),
                          unselectedIconTheme: IconThemeData(
                            color: tokens.ink2,
                            size: 21,
                          ),
                          selectedLabelTextStyle: TextStyle(
                            fontFamily: LabTheme.fontFamily,
                            fontFamilyFallback: LabTheme.fontFallback,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: tokens.primary,
                          ),
                          unselectedLabelTextStyle: TextStyle(
                            fontFamily: LabTheme.fontFamily,
                            fontFamilyFallback: LabTheme.fontFallback,
                            fontSize: 13.0,
                            fontWeight: FontWeight.w600,
                            color: tokens.ink2,
                          ),
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 12,
                            ),
                            child: Text(
                              'Mindora',
                              style: LabTheme.textStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: tokens.primary,
                              ),
                            ),
                          ),
                          destinations: [
                            for (final tab in tabs)
                              NavigationRailDestination(
                                icon: Icon(tab.icon),
                                selectedIcon: Icon(tab.activeIcon),
                                label: Text(tab.label),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              VerticalDivider(
                width: 1,
                thickness: MindTokens.hairline,
                color: tokens.line,
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: tokens.bg,
      body: navigationShell,
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.90,
        maxScaleFactor: 1.25,
        child: RepaintBoundary(
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.navGlass,
                  border: Border(
                    top: BorderSide(
                      color: tokens.line,
                      width: MindTokens.hairline,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          _buildNavItem(
                            index: tabs[i].branchIndex,
                            currentIndex: currentBranch,
                            icon: tabs[i].icon,
                            activeIcon: tabs[i].activeIcon,
                            label: tabs[i].label,
                            tokens: tokens,
                            reduceMotion: reduceMotion,
                            minHeight: simpleMode ? 60 : 54,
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
    );
  }

  Widget _buildNavItem({
    required int index,
    required int currentIndex,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required MindTokens tokens,
    required bool reduceMotion,
    double minHeight = 54,
  }) {
    final isSelected = index == currentIndex;
    final duration = reduceMotion ? Duration.zero : MindMotion.fast;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: MergeSemantics(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _onTap(index),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: MindMotion.iosCurve,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? tokens.navCapsuleFill
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: AnimatedScale(
                        scale: isSelected && !reduceMotion ? 1.05 : 1.0,
                        duration: duration,
                        curve: MindMotion.iosCurve,
                        child: Icon(
                          isSelected ? activeIcon : icon,
                          size: 22,
                          color: isSelected ? tokens.primary : tokens.ink2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      curve: MindMotion.iosCurve,
                      style: TextStyle(
                        fontFamily: LabTheme.fontFamily,
                        fontFamilyFallback: LabTheme.fontFallback,
                        fontSize: 12.0,
                        height: 1.15,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? tokens.primary : tokens.ink2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
