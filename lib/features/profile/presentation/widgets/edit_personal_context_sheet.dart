import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/lab_theme.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../controllers/profile_controller.dart';
import '../../domain/psychological_profile_model.dart';

class EditPersonalContextSheet extends ConsumerStatefulWidget {
  const EditPersonalContextSheet({
    super.key,
    required this.profile,
    this.showHeader = true,
  });

  final PsychologicalProfileModel profile;
  final bool showHeader;

  static String _title(AppStrings strings) => strings.isArabic
      ? 'ما الذي ترغب أن يدركه Mindora عنك؟'
      : (strings.isFrench
            ? 'Que souhaitez-vous que Mindora comprenne de vous ?'
            : 'What would you like Mindora to understand about you?');

  static String _subtitle(AppStrings strings) => strings.isArabic
      ? 'يمكنك مشاركة أي شيء يجعل تجربتك أكثر عمقاً وأماناً: تاريخك الشخصي، ما يمر بك، ما يساعدك، أو أي سياق تراه مهماً.'
      : (strings.isFrench
            ? 'Partagez tout ce qui donne du sens à votre suivi : votre parcours, vos défis actuels, ce qui vous aide ou ce qui compte pour vous.'
            : 'You can share anything that might help make your experience more meaningful. Your personal history, current challenges, what helps you, or anything you feel is important.');

  static Future<void> show(
    BuildContext context,
    PsychologicalProfileModel profile,
  ) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: _title(strings),
      subtitle: _subtitle(strings),
      showCloseButton: true,
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      builder: (_) =>
          EditPersonalContextSheet(profile: profile, showHeader: false),
    );
  }

  @override
  ConsumerState<EditPersonalContextSheet> createState() =>
      _EditPersonalContextSheetState();
}

class _EditPersonalContextSheetState
    extends ConsumerState<EditPersonalContextSheet> {
  late TextEditingController _contextController;

  @override
  void initState() {
    super.initState();
    _contextController = TextEditingController(
      text: widget.profile.personalContext.isNotEmpty
          ? widget.profile.personalContext
          : widget.profile.notesForAiCompanion,
    );
  }

  @override
  void dispose() {
    _contextController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    await ref
        .read(profileControllerProvider.notifier)
        .updatePersonalContext(_contextController.text.trim());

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

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHeader) ...[
            Text(
              EditPersonalContextSheet._title(strings),
              style: LabTheme.textStyle(
                fontSize: 16,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              EditPersonalContextSheet._subtitle(strings),
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: textSecondary,
              ),
            ),
            const SizedBox(height: 18),
          ],

          TextField(
            controller: _contextController,
            maxLines: 8,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: textPrimary,
            ),
            decoration: InputDecoration(
              hintText: strings.isArabic
                  ? 'اكتب براحتك وسرية تامة... هذه المساحة آمنة وخاصة بجهازك.'
                  : (strings.isFrench
                        ? 'Écrivez librement sans pression... cet espace reste privé et uniquement sur votre appareil.'
                        : 'Share freely and without pressure... this space is private and stored only on your device.'),
              hintStyle: TextStyle(
                fontSize: 12,
                color: textSecondary.withValues(alpha: 0.6),
              ),
              filled: true,
              fillColor: context.tokens.surface2,
              contentPadding: const EdgeInsets.all(14),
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

          const SizedBox(height: 24),

          MindButton(
            text: strings.isArabic
                ? 'حفظ السياق الشخصي'
                : (strings.isFrench
                      ? 'Enregistrer le contexte'
                      : 'Save personal context'),
            isFullWidth: true,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
