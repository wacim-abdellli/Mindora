import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_sheet.dart';
import '../../../core/widgets/mind_toast.dart';
import '../../insights/data/pattern_awareness_service.dart';
import '../../insights/domain/personal_baseline_model.dart';
import '../../investigation/domain/case_model.dart';
import '../../mind_trace/domain/mind_trace_model.dart';
import '../data/clinical_export_log_service.dart';
import '../data/clinical_export_service.dart';

/// Plain-language clinical session brief preview sheet before anything leaves the app.
///
/// Section 12 Principle 6: "A plain-language preview before anything leaves the app."
/// Strictly follows Vercel Luxury Dark aesthetics, 0 emojis, and CBT clinical bounds.
class ClinicalExportPreviewSheet extends ConsumerStatefulWidget {
  const ClinicalExportPreviewSheet({
    super.key,
    required this.cases,
    this.baseline,
    this.weeklySummary,
    this.traces,
  });

  final List<CaseModel> cases;
  final PersonalBaseline? baseline;
  final WeeklySummaryReport? weeklySummary;
  final List<MindTraceModel>? traces;

  /// Shows the preview modal sheet.
  static Future<void> show(
    BuildContext context,
    List<CaseModel> cases, {
    PersonalBaseline? baseline,
    WeeklySummaryReport? weeklySummary,
    List<MindTraceModel>? traces,
  }) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: strings.exportSessionBriefTitle,
      subtitle: strings.sessionBriefSubtitle,
      headerIcon: CupertinoIcons.shield,
      showCloseButton: true,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      builder: (ctx) => ClinicalExportPreviewSheet(
        cases: cases,
        baseline: baseline,
        weeklySummary: weeklySummary,
        traces: traces,
      ),
    );
  }

  @override
  ConsumerState<ClinicalExportPreviewSheet> createState() => _ClinicalExportPreviewSheetState();
}

class _ClinicalExportPreviewSheetState extends ConsumerState<ClinicalExportPreviewSheet> {
  final TextEditingController _noteController = TextEditingController();
  late String _generatedBrief;
  late int _excludedPrivateCount;

  @override
  void initState() {
    super.initState();
    final privateCases = widget.cases.where((c) => c.isPrivate).toList();
    _excludedPrivateCount = privateCases.length;
    _refreshBrief();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _refreshBrief() {
    final strings = ref.read(appStringsProvider);
    _generatedBrief = ClinicalExportService.generateSessionBrief(
      cases: widget.cases,
      strings: strings,
      recipientOrNote: _noteController.text,
      baseline: widget.baseline,
      weeklySummary: widget.weeklySummary,
      traces: widget.traces,
    );
  }

  void _handleCopy() async {
    HapticFeedback.mediumImpact();
    Clipboard.setData(ClipboardData(text: _generatedBrief));

    final shareableSessions = widget.cases.where((c) => !c.isPrivate).map((c) => c.caseNumber).toList();
    if (shareableSessions.isNotEmpty) {
      await ref.read(clinicalExportLogServiceProvider).logExport(
            sessionNumbers: shareableSessions,
            recipientOrNote: _noteController.text.trim(),
          );
    }

    if (mounted) {
      final strings = ref.read(appStringsProvider);
      final rootNav = Navigator.of(context, rootNavigator: true);
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootNav.mounted) {
          showMindToast(
            rootNav.context,
            strings.sessionBriefCopiedSuccess,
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

    final border = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    final shareableCases = widget.cases.where((c) => !c.isPrivate).toList();
    final hasTrackingData =
        (widget.baseline != null && widget.baseline!.totalRecordedDays > 0) ||
            (widget.weeklySummary != null &&
                widget.weeklySummary!.totalEntriesThisWeek > 0) ||
            (widget.traces?.isNotEmpty ?? false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(height: 1, color: border),

        // Content
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(2, 14, 2, 14),
            children: [
              // Clinical Disclaimer Banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.tokens.surface2,
                  borderRadius: BorderRadius.circular(
                    context.tokens.buttonRadius,
                  ),
                  border: Border.all(
                    color: border,
                    width: MindTokens.hairline,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      CupertinoIcons.info,
                      size: 16,
                      color: context.tokens.safety,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        strings.clinicalDisclaimerNotice,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Private Exclusion Alert if applicable
              if (_excludedPrivateCount > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.safetySoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: tokens.safety.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.lock_fill,
                        size: 14,
                        color: tokens.safety,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          strings.privateCasesExcludedNote(
                            _excludedPrivateCount,
                          ),
                          style: TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w700,
                            color: tokens.safety,
                          ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // Optional Recipient / Note field
                  TextField(
                    controller: _noteController,
                    onChanged: (_) {
                      setState(() {
                        _refreshBrief();
                      });
                    },
                    style: TextStyle(fontSize: 13.5, color: textPrimary),
                    decoration: InputDecoration(
                      labelText: strings.recipientOrNoteLabel,
                      labelStyle: TextStyle(fontSize: 12.5, color: textSecondary),
                      hintText: strings.recipientOrNoteHint,
                      hintStyle: TextStyle(
                        fontSize: 12.5,
                        color: context.tokens.ink3,
                      ),
                      filled: true,
                      fillColor: context.tokens.surface2,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(context.tokens.buttonRadius),
                        borderSide: BorderSide(color: border, width: 1),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(context.tokens.buttonRadius),
                        borderSide: BorderSide(color: border, width: 1),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(context.tokens.buttonRadius),
                        borderSide: BorderSide(color: context.tokens.ink, width: 1.2),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Live Preview Box
                  Text(
                    strings.isArabic ? 'معاينة المستند الصادر:' : (strings.isFrench ? 'Aperçu du document exporté :' : 'Export Document Preview:'),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: context.tokens.surface2,
                      borderRadius: BorderRadius.circular(context.tokens.cardRadius),
                      border: Border.all(color: border, width: 1),
                    ),
                    child: SelectableText(
                      _generatedBrief,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontSize: 12.0,
                        height: 1.45,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

        // Action Footer
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: MindButton(
            text: strings.copySessionBriefBtn,
            leadingIcon: CupertinoIcons.doc_on_clipboard,
            isFullWidth: true,
            onPressed: (shareableCases.isEmpty && !hasTrackingData)
                ? null
                : _handleCopy,
          ),
        ),
      ],
    );
  }
}

