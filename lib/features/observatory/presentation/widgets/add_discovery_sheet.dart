import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_chip.dart';
import '../../../../core/widgets/mind_pill.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../../../core/widgets/mind_toast.dart';
import '../../../journey/controllers/journey_controller.dart';

class AddDiscoverySheet extends ConsumerStatefulWidget {
  const AddDiscoverySheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return showMindSheet(
      context: context,
      showGrabHandle: true,
      showCloseButton: true,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      builder: (_) => const AddDiscoverySheet(),
    );
  }

  @override
  ConsumerState<AddDiscoverySheet> createState() => _AddDiscoverySheetState();
}

class _AddDiscoverySheetState extends ConsumerState<AddDiscoverySheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String _selectedCategory = 'Thought Shift';

  final List<({String key, String en, String fr, String ar})> _categories = const [
    (key: 'Thought Shift', en: 'Thought Shift', fr: 'Recadrage', ar: 'تغيير فكري'),
    (key: 'Body Wisdom', en: 'Body Wisdom', fr: 'Signal corporel', ar: 'إشارة جسدية'),
    (key: 'Grounded Boundary', en: 'Boundary', fr: 'Limite saine', ar: 'رسم حدود'),
    (key: 'Gentle Reminder', en: 'Gentle Reminder', fr: 'Rappel doux', ar: 'تذكير رفيق'),
  ];

  final List<({String titleEn, String titleFr, String titleAr, String notesEn, String notesFr, String notesAr})> _suggestions = const [
    (
      titleEn: 'Pausing is intentional, not avoidance',
      titleFr: 'Faire une pause est intentionnel, pas une fuite',
      titleAr: 'التوقف اختيار واعٍ موش هروب',
      notesEn: 'I do not have to react instantly to sudden worries or unanswered texts.',
      notesFr: 'Je n’ai pas à réagir dans l’instant aux inquiétudes soudaines ou aux messages sans réponse.',
      notesAr: 'مانيش مجبر نجاوب ولا نتفاعل مباشرة مع كل فكرة مقلقة أو مساج معلق.',
    ),
    (
      titleEn: 'Energy fluctuates naturally',
      titleFr: 'L’énergie fluctue naturellement',
      titleAr: 'طاقتي تتبدل طبيعياً',
      notesEn: 'Low physical stamina in the morning does not dictate how the entire day unfolds.',
      notesFr: 'Un manque d’entrain le matin ne détermine pas le reste de ma journée.',
      notesAr: 'تعب الصباح ما يعنيش اللي النهار كامل ضاع؛ نعدل نسقي برفق.',
    ),
    (
      titleEn: 'Feedback is collaboration, not a verdict',
      titleFr: 'Les retours sont une collaboration, pas un jugement',
      titleAr: 'الملاحظات عمل مشترك موش حكم',
      notesEn: 'Critique on my work reflects collaborative refinement, not my personal value.',
      notesFr: 'Les remarques visent à améliorer le travail, elles ne mesurent pas ma valeur personnelle.',
      notesAr: 'التعديلات في الخدمة فرصة للتحسين، موش مقياس لقيمتي كشخص.',
    ),
    (
      titleEn: 'Action precedes motivation',
      titleFr: 'L’action précède souvent la motivation',
      titleAr: 'الحركة تجيب الرغبة',
      notesEn: 'Starting with a two-minute micro-step breaks mental inertia without guilt.',
      notesFr: 'Commencer par un petit pas de deux minutes brise l’inertie sans culpabilité.',
      notesAr: 'خطوة بسيطة متاع دقيقتين تكسر الجمود من غير أي ضغط أو لوم.',
    ),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _applySuggestion(
    ({String titleEn, String titleFr, String titleAr, String notesEn, String notesFr, String notesAr}) s,
    AppStrings strings,
  ) {
    HapticFeedback.selectionClick();
    setState(() {
      _titleController.text = strings.isArabic ? s.titleAr : (strings.isFrench ? s.titleFr : s.titleEn);
      _notesController.text = strings.isArabic ? s.notesAr : (strings.isFrench ? s.notesFr : s.notesEn);
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();
    if (title.isEmpty) return;

    HapticFeedback.mediumImpact();
    await ref.read(journeyControllerProvider.notifier).addCustomDiscovery(
      title: title,
      notes: notes.isNotEmpty ? notes : title,
      category: _selectedCategory,
    );

    if (mounted) {
      final rootNav = Navigator.of(context, rootNavigator: true);
      final s = ref.read(appStringsProvider);
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootNav.mounted) {
          showMindToast(
            rootNav.context,
            s.isArabic
                ? 'تم حفظ الخلاصة في سجل الاكتشافات'
                : (s.isFrench
                    ? 'Réflexion enregistrée dans vos découvertes personnelles'
                    : 'Reflection saved to your personal discoveries'),
            variant: MindToastVariant.success,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final isAr = strings.isArabic;

    final border = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            isAr
                ? 'تسجيل خلاصة نفسية'
                : (strings.isFrench
                    ? 'ENREGISTRER UNE DÉCOUVERTE'
                    : 'RECORD A DISCOVERY'),
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isAr
              ? 'وثّق ملاحظة أو قناعة جديدة اكتشفتها اليوم، لتكون دليلك ومرجعك في أوقات التشتت.'
              : (strings.isFrench
                  ? 'Notez une idée ou un recadrage apaisant découvert aujourd’hui.'
                  : 'Capture an insight or reframed perspective that felt grounding today.'),
          style: TextStyle(fontSize: 12.5, color: textSecondary, height: 1.4),
        ),
        const SizedBox(height: 16),

        // Category Pills (Options-first)
        Text(
          isAr ? 'تصنيف الملاحظة' : (strings.isFrench ? 'Catégorie' : 'Category'),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _categories.map((c) {
              final isSelected = _selectedCategory == c.key;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: MindPill(
                  label: isAr ? c.ar : (strings.isFrench ? c.fr : c.en),
                  isSelected: isSelected,
                  onTap: () => setState(() => _selectedCategory = c.key),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

        // Options-First Suggestions
        Text(
          isAr
              ? 'أفكار مقترحة بنقرة واحدة'
              : (strings.isFrench
                  ? 'Suggestions en un clic'
                  : 'Quick suggestions'),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _suggestions.map((s) {
            final label =
                isAr ? s.titleAr : (strings.isFrench ? s.titleFr : s.titleEn);
            final selected = _titleController.text == label;
            return MindChip(
              label: label,
              selected: selected,
              onTap: () => _applySuggestion(s, strings),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Title Field
        Text(
          isAr
              ? 'الخلاصة الأساسية'
              : (strings.isFrench ? 'Idée clé' : 'Core takeaway'),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _titleController,
          style: TextStyle(
            fontSize: 13.5,
            color: textPrimary,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: isAr
                ? 'مثال: التوقف ليس كسلاً...'
                : (strings.isFrench
                    ? 'ex. Faire une pause est un choix conscient...'
                    : 'e.g., Pausing is intentional...'),
          ),
        ),
        const SizedBox(height: 14),

        // Detail Notes Field
        Text(
          isAr
              ? 'ملاحظة أو سياق إضافي (اختياري)'
              : (strings.isFrench
                  ? 'Réflexion personnelle (optionnel)'
                  : 'Personal reflection (optional)'),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _notesController,
          minLines: 2,
          maxLines: 4,
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: InputDecoration(
            hintText: isAr
                ? 'كيف غيّرت هذه الفكرة شعورك بالراحة؟'
                : (strings.isFrench
                    ? 'En quoi ce recadrage vous apaise-t-il aujourd’hui ?'
                    : 'How does this shift support your ease today?'),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(tokens.inputRadius),
              borderSide: BorderSide(color: border),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Save Button
        MindButton(
          text: isAr
              ? 'حفظ في الاكتشافات الشخصية'
              : (strings.isFrench
                  ? 'Enregistrer la découverte'
                  : 'Save Personal Discovery'),
          isFullWidth: true,
          onPressed: _save,
        ),
      ],
    );
  }
}

