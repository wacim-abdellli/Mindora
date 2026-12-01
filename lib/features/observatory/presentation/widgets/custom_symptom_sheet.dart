import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_chip.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../controllers/observatory_controllers.dart';
import '../../domain/symptom_entry.dart';

class CustomSymptomSheet extends ConsumerStatefulWidget {
  const CustomSymptomSheet({super.key, this.showHeader = true});

  final bool showHeader;

  static String _title(AppStrings strings) => strings.isArabic
      ? 'إضافة تجربة أو عرض خاص'
      : (strings.isFrench
            ? 'Ajouter un ressenti personnalisé'
            : 'Add Custom Symptom / Experience');

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: _title(strings),
      showCloseButton: true,
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      builder: (_) => const CustomSymptomSheet(showHeader: false),
    );
  }

  @override
  ConsumerState<CustomSymptomSheet> createState() => _CustomSymptomSheetState();
}

class _CustomSymptomSheetState extends ConsumerState<CustomSymptomSheet> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  SymptomDomain _selectedDomain = SymptomDomain.mood;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _saveSymptom() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    HapticFeedback.mediumImpact();
    final now = DateTime.now();
    final customEntry = SymptomEntry(
      id: 'custom_sym_${now.millisecondsSinceEpoch}',
      titleEn: title,
      titleFr: title,
      titleAr: title,
      descriptionEn: _descController.text.trim(),
      descriptionFr: _descController.text.trim(),
      descriptionAr: _descController.text.trim(),
      domain: _selectedDomain,
      isCustom: true,
      createdAt: now,
    );

    ref.read(symptomListControllerProvider.notifier).addCustomSymptom(customEntry);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final isAr = strings.isArabic;

    final borderColor = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    CustomSymptomSheet._title(strings),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.closeBtn,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    CupertinoIcons.xmark,
                    size: 20,
                    color: textSecondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Domain selection pills
          Text(
            isAr
                ? 'المجال:'
                : (strings.isFrench ? 'Domaine :' : 'Category Domain:'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SymptomDomain.values.map((d) {
              final isSelected = d == _selectedDomain;
              return MindChip(
                label: d.localized(strings),
                selected: isSelected,
                onTap: () => setState(() => _selectedDomain = d),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

              // Title input
              Text(
                isAr
                    ? 'تسمية العرض أو الصعوبة:'
                    : (strings.isFrench
                        ? 'Nom du ressenti / symptôme :'
                        : 'Symptom / Experience Name:'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textSecondary),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _titleController,
                style: TextStyle(color: textPrimary, fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: isAr
                      ? 'مثلاً: ثقل غير معتاد في الرأس بعد الغداء'
                      : (strings.isFrench
                          ? 'ex. Brouillard mental l’après-midi'
                          : 'e.g., Afternoon mental fog'),
                  hintStyle: TextStyle(color: tokens.ink3, fontSize: 12.5),
                  filled: true,
                  fillColor: tokens.surface2,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    borderSide: BorderSide(color: tokens.focusRing, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Description input (Optional)
              Text(
                isAr
                    ? 'ملاحظة توضيحية (اختياري):'
                    : (strings.isFrench
                        ? 'Contexte ou nuance (optionnel) :'
                        : 'Optional Context / Cue:'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textSecondary),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _descController,
                maxLines: 2,
                style: TextStyle(color: textPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: isAr
                      ? 'كيف تحس بالتجربة وما الذي يلازمها؟'
                      : (strings.isFrench
                          ? 'Comment se manifeste ce ressenti ?'
                          : 'How does it usually manifest?'),
                  hintStyle: TextStyle(color: tokens.ink3, fontSize: 12),
                  filled: true,
                  fillColor: tokens.surface2,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    borderSide: BorderSide(color: tokens.focusRing, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action button
              MindButton(
                text: isAr
                    ? 'حفظ العرض في المرصد'
                    : (strings.isFrench
                        ? 'Enregistrer dans l’Observatoire'
                        : 'Save to Observatory'),
                isFullWidth: true,
                onPressed: _saveSymptom,
              ),
            ],
          ),
        );
  }
}

