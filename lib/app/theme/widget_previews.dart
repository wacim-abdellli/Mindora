import 'package:flutter/cupertino.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/mind_badge.dart';
import '../../core/widgets/mind_card.dart';
import '../../core/widgets/mind_button.dart';
import '../../core/widgets/mind_inset_group.dart';
import '../../core/widgets/mind_pill.dart';
import '../../core/widgets/mind_segmented.dart';
import '../../core/widgets/mind_switch.dart';
import '../../core/widgets/mood_face.dart';
import 'lab_theme.dart';
import 'mind_tokens.dart';

/// Top-level theme builder for Flutter Widget Previewer.
PreviewThemeData mindPreviewTheme() => PreviewThemeData(
  materialLight: buildMindTheme(Brightness.light),
  materialDark: buildMindTheme(Brightness.dark),
);

/// Top-level wrapper injecting Riverpod + Mindora scaffold surface.
Widget mindPreviewWrapper(Widget child) => ProviderScope(
  child: Builder(
    builder: (context) => ColoredBox(
      color: context.tokens.bg,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Center(child: child),
      ),
    ),
  ),
);

/// Multi-brightness preview annotation using Daylight and Obsidian Dark tokens.
final class MindBrightnessPreview extends MultiPreview {
  const MindBrightnessPreview({required this.label, this.group = 'Mindora DS'});

  final String label;
  final String group;

  @override
  List<Preview> get previews => [
    Preview(
      name: '$label · Light',
      group: group,
      brightness: Brightness.light,
      theme: mindPreviewTheme,
      wrapper: mindPreviewWrapper,
    ),
    Preview(
      name: '$label · Dark',
      group: group,
      brightness: Brightness.dark,
      theme: mindPreviewTheme,
      wrapper: mindPreviewWrapper,
    ),
  ];
}

@MindBrightnessPreview(label: 'Buttons')
Widget previewMindButtons() => SizedBox(
  width: 340,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MindButton(text: 'Primary CTA', onPressed: () {}),
      const SizedBox(height: 10),
      MindButton(
        text: 'Secondary Action',
        variant: MindButtonVariant.secondary,
        onPressed: () {},
      ),
      const SizedBox(height: 10),
      MindButton(
        text: 'Emergency Line',
        variant: MindButtonVariant.danger,
        leadingIcon: CupertinoIcons.phone,
        onPressed: () {},
      ),
      const SizedBox(height: 10),
      MindButton(
        text: 'Quiet Ghost Action',
        variant: MindButtonVariant.ghost,
        onPressed: () {},
      ),
    ],
  ),
);

@MindBrightnessPreview(label: 'Inset Grouped Rows')
Widget previewMindInsetGroup() => SizedBox(
  width: 360,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const MindSectionHeader(title: 'Preferences'),
      MindInsetGroup(
        children: [
          MindListRow(
            icon: CupertinoIcons.lock_shield,
            title: 'Biometric privacy lock',
            subtitle: 'Lock Mindora automatically when leaving the app',
            showChevron: false,
            trailing: MindSwitch(value: true, onChanged: (_) {}),
          ),
          MindListRow(
            icon: CupertinoIcons.globe,
            title: 'Language',
            trailingText: 'English',
            showChevron: true,
            onTap: () {},
          ),
        ],
      ),
    ],
  ),
);

@MindBrightnessPreview(label: 'Mood Faces & Badges')
Widget previewMoodFaces() => SizedBox(
  width: 360,
  child: MindCard(
    child: Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        for (final mood in AppMood.values)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MoodFace(mood: mood, size: 42),
              const SizedBox(height: 6),
              MindBadge(label: mood.key),
            ],
          ),
      ],
    ),
  ),
);

@MindBrightnessPreview(label: 'Pills & Segmented')
Widget previewPillsAndSegmented() => SizedBox(
  width: 360,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MindSegmented(
        index: 1,
        onChanged: (_) {},
        labels: const ['Day', 'Week', 'Month'],
      ),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          MindPill(label: 'Calm', isSelected: true, onTap: () {}),
          MindPill(label: 'Slept well', isSelected: false, onTap: () {}),
          MindPill(
            label: 'Talked with family',
            isSelected: false,
            onTap: () {},
          ),
        ],
      ),
    ],
  ),
);
