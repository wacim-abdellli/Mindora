import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/widgets/mind_button.dart';
import '../../../core/widgets/mind_sheet.dart';
import '../../../core/widgets/mind_spinner.dart';
import '../../../core/widgets/mind_toast.dart';
import '../../case_file/data/clinical_export_log_service.dart';
import '../../case_file/domain/clinical_export_record.dart';

/// Bottom sheet displaying the visible audit history of patient-initiated exports.
///
/// Section 12 Principle 5: "Visible history of what was shared, with whom, and when."
class ClinicalSharingHistorySheet extends ConsumerStatefulWidget {
  const ClinicalSharingHistorySheet({super.key, this.showHeader = true});

  final bool showHeader;

  static Future<void> show(BuildContext context) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: strings.clinicalSharingHistoryTitle,
      subtitle: strings.clinicalSharingHistoryDesc,
      headerIcon: CupertinoIcons.doc_text,
      showCloseButton: true,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      builder: (ctx) => const ClinicalSharingHistorySheet(showHeader: false),
    );
  }

  @override
  ConsumerState<ClinicalSharingHistorySheet> createState() => _ClinicalSharingHistorySheetState();
}

class _ClinicalSharingHistorySheetState extends ConsumerState<ClinicalSharingHistorySheet> {
  List<ClinicalExportRecord> _records = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final list = await ref.read(clinicalExportLogServiceProvider).getRecords();
    if (mounted) {
      setState(() {
        _records = list;
        _isLoading = false;
      });
    }
  }

  Future<void> _clearHistory() async {
    HapticFeedback.mediumImpact();
    await ref.read(clinicalExportLogServiceProvider).clearHistory();
    await _loadHistory();
    if (mounted) {
      final strings = ref.read(appStringsProvider);
      showMindToast(context, strings.sharingHistoryCleared);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    final surface = tokens.surface;
    final border = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            MediaQuery.sizeOf(context).height *
            (widget.showHeader ? 0.85 : 0.68),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHeader) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(CupertinoIcons.doc_text, size: 18, color: textPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.clinicalSharingHistoryTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.clinicalSharingHistoryDesc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: strings.closeBtn,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(CupertinoIcons.xmark, size: 18, color: textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
          Divider(
            height: MindTokens.hairline,
            thickness: MindTokens.hairline,
            color: border,
          ),

          // Body
          Expanded(
            child: _isLoading
                ? const Center(child: MindSpinner(radius: 12))
                : _records.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                CupertinoIcons.shield,
                                size: 32,
                                color: textSecondary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                strings.noSharingHistoryYet,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        itemCount: _records.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) {
                          final r = _records[i];
                          final d = r.exportedAt;
                          final dateFormatted =
                              '${strings.formatHumanDate(d)} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(tokens.cardRadius),
                              border: Border.all(color: border, width: 1),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      dateFormatted,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'Inter',
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.surface2,
                                        borderRadius: BorderRadius.circular(
                                          tokens.chipRadius,
                                        ),
                                      ),
                                      child: Text(
                                        strings.sessionsCountLabel(
                                          r.sessionNumbers.length,
                                        ),
                                        style: TextStyle(
                                          fontSize: 12.0,
                                          fontWeight: FontWeight.w700,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  r.sessionNumbers.join(', '),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: textSecondary,
                                  ),
                                ),
                                if (r.recipientOrNote.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(
                                        CupertinoIcons.person,
                                        size: 14,
                                        color: textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          r.recipientOrNote,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontStyle: FontStyle.italic,
                                            color: textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
          ),

          // Clear history button
          if (_records.isNotEmpty) ...[
            const SizedBox(height: 8),
            MindButton(
              text: strings.clearSharingHistoryBtn,
              variant: MindButtonVariant.danger,
              isFullWidth: true,
              onPressed: _clearHistory,
            ),
          ],
        ],
      ),
    );
  }
}

