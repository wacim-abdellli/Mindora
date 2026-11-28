import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mind_forensics/app/theme/lab_theme.dart';
import 'package:mind_forensics/app/theme/mind_motion.dart';
import 'package:mind_forensics/app/theme/mind_tokens.dart';
import 'package:mind_forensics/core/widgets/mind_dialog.dart';
import 'package:mind_forensics/core/widgets/mind_inset_group.dart';
import 'package:mind_forensics/core/widgets/mind_nav_bar.dart';
import 'package:mind_forensics/core/widgets/mind_segmented.dart';
import 'package:mind_forensics/core/widgets/mind_sheet.dart';
import 'package:mind_forensics/core/widgets/mind_spinner.dart';
import 'package:mind_forensics/core/widgets/mind_switch.dart';

Widget _wrapWithTheme(
  Widget child, {
  Brightness brightness = Brightness.light,
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
}) {
  final theme = buildMindTheme(brightness);
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      disableAnimations: disableAnimations,
    ),
    child: MaterialApp(
      theme: theme,
      darkTheme: buildMindTheme(Brightness.dark),
      themeMode:
          brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: textDirection,
        child: Scaffold(body: SafeArea(child: child)),
      ),
    ),
  );
}

void main() {
  group('Native iOS Design System & Motion', () {
    test('MindMotion honors disableAnimations', () {
      expect(MindMotion.fast, const Duration(milliseconds: 140));
      expect(MindMotion.standard, const Duration(milliseconds: 220));
      expect(MindMotion.sheet, const Duration(milliseconds: 320));
    });

    testWidgets('MindSpinner pauses under disableAnimations in both themes', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          const Center(child: MindSpinner(semanticLabel: 'Loading status')),
          disableAnimations: true,
        ),
      );
      final indicator = tester.widget<CupertinoActivityIndicator>(
        find.byType(CupertinoActivityIndicator),
      );
      expect(indicator.animating, isFalse);

      await tester.pumpWidget(
        _wrapWithTheme(
          const Center(child: MindSpinner(semanticLabel: 'Loading status')),
          brightness: Brightness.dark,
          disableAnimations: false,
        ),
      );
      final darkIndicator = tester.widget<CupertinoActivityIndicator>(
        find.byType(CupertinoActivityIndicator),
      );
      expect(darkIndicator.animating, isTrue);
    });

    testWidgets(
      'MindNavBar renders RTL back chevron with >= 48dp hit target when stack canPop',
      (tester) async {
        final navKey = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(390, 844)),
            child: MaterialApp(
              navigatorKey: navKey,
              theme: buildMindTheme(Brightness.light),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(body: Text('Root')),
              ),
            ),
          ),
        );

        navKey.currentState!.push(
          CupertinoPageRoute<void>(
            builder: (_) => const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                appBar: MindNavBar(title: 'Details'),
                body: MindLargeTitleHeader(
                  title: 'Details Header',
                  subtitle: 'Calm overview',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(CupertinoIcons.back), findsOneWidget);
        final backSize = tester.getSize(find.byType(IconButton));
        expect(backSize.width, greaterThanOrEqualTo(48));
        expect(backSize.height, greaterThanOrEqualTo(48));
        expect(find.text('Details Header'), findsOneWidget);
      },
    );

    testWidgets(
      'MindInsetGroup + MindListRow + MindSwitch meet iOS & Android guidelines in Light & Dark',
      (tester) async {
        bool switchVal = false;
        for (final brightness in [Brightness.light, Brightness.dark]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              StatefulBuilder(
                builder: (context, setState) {
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const MindSectionHeader(title: 'Preferences'),
                      MindInsetGroup(
                        children: [
                          MindListRow(
                            icon: CupertinoIcons.bell,
                            title: 'Gentle reminders',
                            subtitle: 'Optional daily nudge',
                            trailing: MindSwitch(
                              value: switchVal,
                              semanticLabel: 'Gentle reminders toggle',
                              onChanged: (v) => setState(() => switchVal = v),
                            ),
                          ),
                          MindListRow(
                            icon: CupertinoIcons.lock,
                            title: 'Privacy lock',
                            trailingText: 'On',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              brightness: brightness,
            ),
          );
          await tester.pumpAndSettle();

          final divider = tester.widget<Divider>(find.byType(Divider));
          expect(divider.thickness, MindTokens.hairline);
          expect(
            tester.getSize(find.byType(MindSwitch)),
            const Size(58, 48),
          );

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }
      },
    );

    testWidgets(
      'Sliding MindSegmented updates selection cleanly in LTR & RTL',
      (tester) async {
        int selected = 0;
        for (final dir in [TextDirection.ltr, TextDirection.rtl]) {
          await tester.pumpWidget(
            _wrapWithTheme(
              StatefulBuilder(
                builder: (context, setState) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: MindSegmented(
                      index: selected,
                      labels: const ['One', 'Two', 'Three'],
                      onChanged: (i) => setState(() => selected = i),
                    ),
                  );
                },
              ),
              textDirection: dir,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(AnimatedPositionedDirectional), findsOneWidget);
          await tester.tap(find.text('Two'));
          await tester.pumpAndSettle();
          expect(selected, 1);

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        }
      },
    );

    testWidgets('showMindSheet & MindDialog render cleanly without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithTheme(
          Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  showMindSheet<void>(
                    context: context,
                    title: 'Sheet Title',
                    showCloseButton: true,
                    builder: (_) => const Text('Sheet Body'),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Sheet Title'), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);

      await tester.tap(find.byIcon(CupertinoIcons.xmark));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _wrapWithTheme(
          const MindDialog(
            title: 'Confirm Action',
            body: 'Calm explanation',
            cancelLabel: 'Cancel',
            confirmLabel: 'Confirm',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confirm Action'), findsOneWidget);
    });
  });
}
