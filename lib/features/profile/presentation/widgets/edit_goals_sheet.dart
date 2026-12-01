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
import '../../domain/profile_goals_catalog.dart';
import '../../domain/psychological_profile_model.dart';

class EditGoalsSheet extends ConsumerStatefulWidget {
  const EditGoalsSheet({
    super.key,
    required this.profile,
    this.showHeader = true,
  });

  final PsychologicalProfileModel profile;
  final bool showHeader;

  static String _subtitle(AppStrings strings) => strings.isArabic
      ? 'ما الذي ترغب في استيعابه أو تطويره من خلال Mindora؟'
      : (strings.isFrench
            ? 'Que souhaitez-vous mieux comprendre ou améliorer avec Mindora ?'
            : 'What would you like to understand or improve through Mindora?');

  static Future<void> show(
    BuildContext context,
    PsychologicalProfileModel profile,
  ) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: strings.sectionGoals,
      subtitle: _subtitle(strings),
      showCloseButton: true,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      builder: (_) => EditGoalsSheet(profile: profile, showHeader: false),
    );
  }

  @override
  ConsumerState<EditGoalsSheet> createState() => _EditGoalsSheetState();
}

class _EditGoalsSheetState extends ConsumerState<EditGoalsSheet> {
  late Set<String> _selectedGoals;
  late TextEditingController _customGoalController;

  @override
  void initState() {
    super.initState();
    _selectedGoals = Set.from(widget.profile.selectedGoals);
    _customGoalController = TextEditingController(
      text: widget.profile.customGoal,
    );
  }

  @override
  void dispose() {
    _customGoalController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    await ref
        .read(profileControllerProvider.notifier)
        .updateGoals(
          selectedGoals: _selectedGoals.toList(),
          customGoal: _customGoalController.text.trim(),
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
              strings.sectionGoals,
              style: LabTheme.textStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              EditGoalsSheet._subtitle(strings),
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
                ...ProfileGoalsCatalog.standardGoals.map((goal) {
                  final label = goal.localized(strings);
                  final isSelected =
                      _selectedGoals.contains(label) ||
                      _selectedGoals.contains(goal.english) ||
                      _selectedGoals.contains(goal.french) ||
                      _selectedGoals.contains(goal.arabic);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: MindPressable(
                      selected: isSelected,
                      semanticLabel: label,
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (isSelected) {
                            _selectedGoals.remove(label);
                            _selectedGoals.remove(goal.english);
                            _selectedGoals.remove(goal.french);
                            _selectedGoals.remove(goal.arabic);
                          } else {
                            _selectedGoals.add(label);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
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
                            Icon(
                              isSelected
                                  ? CupertinoIcons.check_mark_circled_solid
                                  : CupertinoIcons.circle,
                              size: 18,
                              color: isSelected
                                  ? context.tokens.ink
                                  : textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 13.0,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? context.tokens.ink
                                      : textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(height: 14),

                // Custom Goal Input
                Text(
                  strings.isArabic
                      ? 'هدف شخصي مخصص'
                      : (strings.isFrench
                            ? 'Objectif personnel personnalisé'
                            : 'Custom personal goal'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _customGoalController,
                  style: TextStyle(fontSize: 13.0, color: textPrimary),
                  decoration: InputDecoration(
                    hintText: strings.isArabic
                        ? 'أضف هدفاً إضافياً خاصاً بك...'
                        : (strings.isFrench
                              ? 'Saisissez tout autre objectif important pour vous...'
                              : 'Enter any other goal meaningful to you...'),
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: textSecondary.withValues(alpha: 0.6),
                    ),
                    filled: true,
                    fillColor: context.tokens.surface2,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: context.tokens.ink),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Save Button
          MindButton(
            text: strings.isArabic
                ? 'حفظ الأهداف'
                : (strings.isFrench
                      ? 'Enregistrer les objectifs'
                      : 'Save goals'),
            isFullWidth: true,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
