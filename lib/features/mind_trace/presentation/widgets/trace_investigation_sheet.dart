import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/safety/crisis_keywords.dart';
import '../../../../core/safety/safety_interceptor.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../../../core/widgets/mind_toast.dart';
import '../../controllers/mind_trace_controller.dart';
import '../../domain/mind_trace_model.dart';
import '../../domain/thought_trace_investigation.dart';

/// Modal bottom sheet allowing users to deconstruct a saved thought trace
/// using Socratic reflective questions. Non-coercive, completely optional.
class TraceInvestigationSheet extends ConsumerStatefulWidget {
  const TraceInvestigationSheet({
    super.key,
    required this.trace,
    this.showHeader = true,
  });

  final MindTraceModel trace;
  final bool showHeader;

  static String _sheetTitle(AppStrings strings) => strings.isArabic
      ? 'استكشاف الفكرة'
      : (strings.isFrench ? 'Exploration de la pensée' : 'Explore this thought');

  static String _sheetSubtitle(AppStrings strings) => strings.isArabic
      ? 'استكشف هذه اللحظة بفضول ولطف. جميع الأسئلة اختيارية.'
      : (strings.isFrench
          ? 'Explorez ce moment avec curiosité. Toutes les questions sont facultatives.'
          : 'Explore this moment with curiosity and compassion. Every question is optional.');

  static Future<void> show(BuildContext context, MindTraceModel trace) {
    final strings = AppStrings.of(context);
    return showMindSheet<void>(
      context: context,
      title: _sheetTitle(strings),
      subtitle: _sheetSubtitle(strings),
      showCloseButton: true,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      builder: (ctx) => TraceInvestigationSheet(
        trace: trace,
        showHeader: false,
      ),
    );
  }

  @override
  ConsumerState<TraceInvestigationSheet> createState() =>
      _TraceInvestigationSheetState();
}

class _TraceInvestigationSheetState
    extends ConsumerState<TraceInvestigationSheet> {
  final Map<String, TextEditingController> _controllers = {};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    for (final q in ThoughtTraceInvestigation.questions) {
      String initialVal = widget.trace.investigationAnswers[q.id] ?? '';
      if (initialVal.isEmpty) {
        if (q.id == 'trigger' && widget.trace.situation != null) {
          initialVal = widget.trace.situation!;
        } else if (q.id == 'response' &&
            widget.trace.behavioralResponse != null) {
          initialVal = widget.trace.behavioralResponse!;
        }
      }
      _controllers[q.id] = TextEditingController(text: initialVal);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    final updatedAnswers = <String, String>{};
    var highestSafety = 0;
    for (final entry in _controllers.entries) {
      final text = entry.value.text.trim();
      if (text.isNotEmpty) {
        final level = CrisisKeywords.evaluateText(text);
        if (level == 2) {
          if (mounted) SafetyInterceptor.showCrisisPauseDialog(context);
          return;
        }
        if (level > highestSafety) highestSafety = level;
        updatedAnswers[entry.key] = text;
      }
    }

    setState(() => _isSaving = true);
    final updatedTrace = widget.trace.copyWith(
      investigationAnswers: updatedAnswers,
      situation: updatedAnswers['trigger'],
      clearSituation: !updatedAnswers.containsKey('trigger'),
      behavioralResponse: updatedAnswers['response'],
      clearBehavioralResponse: !updatedAnswers.containsKey('response'),
      updatedAt: DateTime.now(),
    );

    try {
      await ref
          .read(mindTraceControllerProvider.notifier)
          .updateCheckIn(updatedTrace);
      if (mounted) {
        final strings = ref.read(appStringsProvider);
        final rootNav = Navigator.of(context, rootNavigator: true);
        Navigator.of(context).pop();
        final savedMsg = strings.isArabic
            ? 'تم حفظ التأمل في سجلّك.'
            : (strings.isFrench
                ? 'Réflexion enregistrée dans votre suivi.'
                : 'Thought reflection saved to your record.');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (rootNav.mounted) {
            showMindToast(
              rootNav.context,
              highestSafety == 1 ? '$savedMsg ${strings.needSupportBtn}' : savedMsg,
              variant: highestSafety == 1
                  ? MindToastVariant.warning
                  : MindToastVariant.success,
            );
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    return SizedBox(
      height:
          MediaQuery.sizeOf(context).height * (widget.showHeader ? 0.94 : 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeader) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      TraceInvestigationSheet._sheetTitle(strings),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    TraceInvestigationSheet._sheetSubtitle(strings),
                    style: TextStyle(
                      fontSize: 13.0,
                      color: tokens.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ],
          Divider(color: tokens.line, height: 1),

          // Scrollable inquiry questions
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 20),
              children: [
                // Thought preview anchor card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.surface2,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(
                      color: tokens.ink.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            strings.isArabic
                                ? 'الأثر قيد الفحص'
                                : (strings.isFrench
                                    ? 'Empreinte en cours d’examen'
                                    : 'Thought under reflection'),
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                              color: tokens.ink2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '“${widget.trace.thoughtPreview}”',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontStyle: FontStyle.italic,
                          color: tokens.ink,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Render each of the 6 Socratic questions
                for (var i = 0;
                    i < ThoughtTraceInvestigation.questions.length;
                    i++) ...[
                  _buildQuestionSection(
                    ThoughtTraceInvestigation.questions[i],
                    index: i + 1,
                  ),
                  const SizedBox(height: 18),
                ],
              ],
            ),
          ),

          // Bottom Action
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: MindButton(
              text: strings.isArabic
                  ? 'حفظ التأمل والتفكيك'
                  : (strings.isFrench
                      ? 'Enregistrer la réflexion'
                      : 'Save reflection to trace'),
              isFullWidth: true,
              isLoading: _isSaving,
              onPressed: _isSaving ? null : _handleSave,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionSection(
    ThoughtTraceInvestigationQuestion q, {
    required int index,
  }) {
    final controller = _controllers[q.id];

    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surface2,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.cardTint,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: tokens.ink.withValues(alpha: 0.3)),
                ),
                child: Text(
                  '0$index',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.bold,
                    color: tokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  q.category,
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: tokens.ink2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            q.question,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.ink,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            q.hint,
            style: TextStyle(
              fontSize: 12.0,
              fontStyle: FontStyle.italic,
              color: tokens.ink2.withValues(alpha: 0.85),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            maxLines: 3,
            minLines: 2,
            style: TextStyle(
              fontSize: 13,
              color: tokens.ink,
              height: 1.4,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Record your observation (optional)...',
              hintStyle: TextStyle(
                fontSize: 12,
                color: tokens.ink3,
              ),
              filled: true,
              fillColor: tokens.surface,
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                borderSide: BorderSide(color: tokens.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                borderSide: BorderSide(color: tokens.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                borderSide: BorderSide(color: tokens.ink, width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

