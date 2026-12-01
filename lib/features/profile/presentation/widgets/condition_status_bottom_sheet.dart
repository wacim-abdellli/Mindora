import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_pressable.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../controllers/profile_controller.dart';
import '../../domain/condition_type.dart';
import '../../domain/diagnostic_status.dart';

/// Modal bottom sheet allowing users to set or edit the evaluation status
/// and personal notes for a selected condition or experience.
class ConditionStatusBottomSheet extends ConsumerStatefulWidget {
  const ConditionStatusBottomSheet({
    super.key,
    required this.condition,
    this.initialStatus = DiagnosticStatus.selfIdentifiedExploring,
    this.initialNote = '',
    this.isSelected = false,
    this.showHeader = true,
  });

  final ConditionType condition;
  final DiagnosticStatus initialStatus;
  final String initialNote;
  final bool isSelected;
  final bool showHeader;

  static Future<void> show(
    BuildContext context, {
    required ConditionType condition,
    DiagnosticStatus initialStatus = DiagnosticStatus.selfIdentifiedExploring,
    String initialNote = '',
    bool isSelected = false,
  }) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: strings.conditionName(condition),
      subtitle: strings.conditionsSectionSubtitle,
      showCloseButton: true,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      builder: (ctx) => ConditionStatusBottomSheet(
        condition: condition,
        initialStatus: initialStatus,
        initialNote: initialNote,
        isSelected: isSelected,
        showHeader: false,
      ),
    );
  }

  @override
  ConsumerState<ConditionStatusBottomSheet> createState() =>
      _ConditionStatusBottomSheetState();
}

class _ConditionStatusBottomSheetState
    extends ConsumerState<ConditionStatusBottomSheet> {
  late DiagnosticStatus _selectedStatus;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    final border = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            Text(
              strings.conditionName(widget.condition),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              strings.conditionsSectionSubtitle,
              style: TextStyle(
                fontSize: 12.5,
                color: textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Status Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                strings.statusTitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                ),
              ),
              if (widget.isSelected)
                MindButton(
                  text: strings.isArabic
                      ? 'إزالة من الملف'
                      : (strings.isFrench ? 'Retirer' : 'Remove'),
                  variant: MindButtonVariant.ghost,
                  size: MindButtonSize.sm,
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    ref
                        .read(profileControllerProvider.notifier)
                        .toggleCondition(widget.condition);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),

          Column(
            children: DiagnosticStatus.values.map((status) {
              final isCurrent = _selectedStatus == status;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: MindPressable(
                  selected: isCurrent,
                  semanticLabel: strings.statusName(status),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedStatus = status);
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
                      color: isCurrent
                          ? context.tokens.cardTint
                          : context.tokens.surface2,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCurrent ? context.tokens.ink : border,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            strings.statusName(status),
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isCurrent ? textPrimary : textSecondary,
                            ),
                          ),
                        ),
                        if (isCurrent)
                          Icon(
                            CupertinoIcons.check_mark_circled_solid,
                            size: 18,
                            color: context.tokens.ink,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          // Optional note input
          Text(
            strings.conditionNoteLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            style: TextStyle(fontSize: 13.0, color: textPrimary),
            maxLines: 2,
            decoration: InputDecoration(
              hintText: strings.isArabic
                  ? 'ملاحظة خاصة إن وجدت (مثل: تتكرر في المواقف الاجتماعية)...'
                  : (strings.isFrench
                      ? 'Note personnelle (ex: principalement en public)...'
                      : 'Personal nuance (e.g., primarily in social contexts)...'),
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
                borderSide: BorderSide(color: border, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: border, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: textPrimary, width: 1),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Save button
          MindButton(
            text: widget.isSelected
                ? (strings.isArabic
                    ? 'تحديث الحالة'
                    : (strings.isFrench ? 'Mettre à jour' : 'Update Status'))
                : (strings.isArabic
                    ? 'إضافة إلى الملف'
                    : (strings.isFrench
                        ? 'Ajouter au profil'
                        : 'Add to Profile')),
            isFullWidth: true,
            onPressed: () {
              HapticFeedback.mediumImpact();
              final notifier = ref.read(profileControllerProvider.notifier);
              if (widget.isSelected) {
                notifier.updateConditionStatus(
                  widget.condition,
                  _selectedStatus,
                  note: _noteController.text.trim(),
                );
              } else {
                notifier.toggleCondition(
                  widget.condition,
                  status: _selectedStatus,
                );
                if (_noteController.text.trim().isNotEmpty) {
                  notifier.updateConditionStatus(
                    widget.condition,
                    _selectedStatus,
                    note: _noteController.text.trim(),
                  );
                }
              }
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

