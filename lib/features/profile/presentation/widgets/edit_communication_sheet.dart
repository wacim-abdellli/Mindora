import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/lab_theme.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_pressable.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../controllers/profile_controller.dart';
import '../../domain/communication_preferences_catalog.dart';
import '../../domain/psychological_profile_model.dart';

class EditCommunicationSheet extends ConsumerStatefulWidget {
  const EditCommunicationSheet({
    super.key,
    required this.profile,
    this.showHeader = true,
  });

  final PsychologicalProfileModel profile;
  final bool showHeader;

  static Future<void> show(
    BuildContext context,
    PsychologicalProfileModel profile,
  ) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: strings.sectionCommunication,
      subtitle: strings.sectionCommunicationDesc,
      showCloseButton: true,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      builder: (_) =>
          EditCommunicationSheet(profile: profile, showHeader: false),
    );
  }

  @override
  ConsumerState<EditCommunicationSheet> createState() =>
      _EditCommunicationSheetState();
}

class _EditCommunicationSheetState extends ConsumerState<EditCommunicationSheet> {
  late String _selectedTone;
  late String _selectedLength;
  late Set<String> _distressPreferences;
  late Set<String> _dislikedApproaches;

  @override
  void initState() {
    super.initState();
    _selectedTone = widget.profile.communicationTone.isNotEmpty
        ? widget.profile.communicationTone
        : 'calm_analytical';
    _selectedLength = widget.profile.responseLength.isNotEmpty
        ? widget.profile.responseLength
        : 'balanced';
    _distressPreferences = Set.from(widget.profile.distressPreferences);
    _dislikedApproaches = Set.from(widget.profile.dislikedApproaches);
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    await ref.read(profileControllerProvider.notifier).updateCommunicationPreferences(
      communicationTone: _selectedTone,
      responseLength: _selectedLength,
      distressPreferences: _distressPreferences.toList(),
      dislikedApproaches: _dislikedApproaches.toList(),
    );

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    final border = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            MediaQuery.sizeOf(context).height *
            (widget.showHeader ? 0.85 : 0.72),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            Text(
              strings.sectionCommunication,
              style: LabTheme.textStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              strings.sectionCommunicationDesc,
              style: TextStyle(fontSize: 12.5, color: textSecondary),
            ),
            const SizedBox(height: 12),
          ],
          Divider(color: border, height: 1),
          const SizedBox(height: 12),

          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                // 1. Tone
                Text(
                  strings.isArabic
                      ? 'النبرة وأسلوب الحوار'
                      : (strings.isFrench
                          ? 'Ton du compagnon'
                          : 'Companion tone'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.tokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                ...CommunicationPreferencesCatalog.tones.map((tone) {
                  final isSelected = _selectedTone == tone.key;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: MindPressable(
                      selected: isSelected,
                      semanticLabel: tone.localized(strings),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedTone = tone.key);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? context.tokens.cardTint
                              : context.tokens.surface2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? context.tokens.ink : border,
                            width: isSelected ? 1.2 : 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (tone.icon != null) ...[
                              Icon(
                                tone.icon,
                                size: 16,
                                color: isSelected
                                    ? context.tokens.ink
                                    : textSecondary,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(
                                tone.localized(strings),
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                CupertinoIcons.checkmark,
                                size: 14,
                                color: context.tokens.ink,
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 18),

                // 2. Response Length
                Text(
                  strings.isArabic
                      ? 'طول الشروحات والردود'
                      : (strings.isFrench
                          ? 'Longueur des réponses'
                          : 'Response length'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.tokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: CommunicationPreferencesCatalog.responseLengths.map((len) {
                    final isSelected = _selectedLength == len.key;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: MindPressable(
                          selected: isSelected,
                          semanticLabel: len.localized(strings),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _selectedLength = len.key);
                          },
                          borderRadius: BorderRadius.circular(
                            context.tokens.chipRadius,
                          ),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? context.tokens.cardTint
                                  : context.tokens.surface2,
                              borderRadius: BorderRadius.circular(
                                context.tokens.chipRadius,
                              ),
                              border: Border.all(
                                color: isSelected ? context.tokens.ink : border,
                              ),
                            ),
                            child: Text(
                              len.localized(strings),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.0,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? context.tokens.ink
                                    : textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // 3. When distressed
                Text(
                  strings.isArabic
                      ? 'عندما أشعر بالتوتر أو الضيق، أفضّل'
                      : (strings.isFrench
                          ? 'En cas de détresse, je préfère'
                          : 'When I feel distressed, I prefer'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.tokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: CommunicationPreferencesCatalog.distressPreferences.map((pref) {
                    final isSelected = _distressPreferences.contains(pref.key);
                    return MindPressable(
                      selected: isSelected,
                      semanticLabel: pref.localized(strings),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (isSelected) {
                            _distressPreferences.remove(pref.key);
                          } else {
                            _distressPreferences.add(pref.key);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(
                        context.tokens.chipRadius,
                      ),
                      child: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? context.tokens.cardTint
                              : context.tokens.surface2,
                          borderRadius: BorderRadius.circular(
                            context.tokens.chipRadius,
                          ),
                          border: Border.all(
                            color: isSelected ? context.tokens.ink : border,
                            width: isSelected ? 1 : 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected) ...[
                              Icon(
                                CupertinoIcons.checkmark,
                                size: 12,
                                color: context.tokens.ink,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              pref.localized(strings),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? context.tokens.ink
                                    : textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // 4. What I dislike
                Text(
                  strings.isArabic
                      ? 'أساليب أنفر منها ولا تناسبني'
                      : (strings.isFrench
                          ? 'Ce que je préfère éviter'
                          : 'What I dislike or avoid'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: context.tokens.safety,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: CommunicationPreferencesCatalog.dislikedApproaches.map((item) {
                    final isSelected = _dislikedApproaches.contains(item.key);
                    return MindPressable(
                      selected: isSelected,
                      semanticLabel: item.localized(strings),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (isSelected) {
                            _dislikedApproaches.remove(item.key);
                          } else {
                            _dislikedApproaches.add(item.key);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(
                        context.tokens.chipRadius,
                      ),
                      child: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? context.tokens.safetySoft
                              : context.tokens.surface2,
                          borderRadius: BorderRadius.circular(
                            context.tokens.chipRadius,
                          ),
                          border: Border.all(
                            color: isSelected ? context.tokens.safety : border,
                            width: isSelected ? 1 : 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected) ...[
                              Icon(
                                CupertinoIcons.minus_circle,
                                size: 12,
                                color: context.tokens.safety,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              item.localized(strings),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? context.tokens.safety
                                    : textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),

          const SizedBox(height: 10),

          MindButton(
            text: strings.isArabic
                ? 'حفظ تفضيلات التواصل'
                : (strings.isFrench
                    ? 'Enregistrer les préférences'
                    : 'Save preferences'),
            isFullWidth: true,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

