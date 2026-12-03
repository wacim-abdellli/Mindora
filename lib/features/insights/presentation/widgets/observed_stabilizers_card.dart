import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_card.dart';
import '../../domain/recovery_ledger_model.dart';

/// Flattened, hairline-divided Recovery Ledger card shared by Patterns (Patient)
/// and Clinician Dossier (Doctor) views.
class ObservedStabilizersCard extends StatefulWidget {
  const ObservedStabilizersCard({
    super.key,
    required this.ledger,
    required this.strings,
  });

  final RecoveryLedger ledger;
  final AppStrings strings;

  @override
  State<ObservedStabilizersCard> createState() =>
      _ObservedStabilizersCardState();
}

class _ObservedStabilizersCardState extends State<ObservedStabilizersCard> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = widget.strings;
    final allItems = widget.ledger.stabilizers.take(5).toList(growable: false);
    if (allItems.isEmpty) return const SizedBox.shrink();
    final items = _showAll ? allItems : allItems.take(3).toList(growable: false);

    return MindCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(CupertinoIcons.sparkles, size: 17, color: tokens.ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    strings.observedStabilizersTitle,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: MindTokens.hairline,
            thickness: MindTokens.hairline,
            color: tokens.line,
          ),
          for (var i = 0; i < items.length; i++) ...[
            Builder(
              builder: (_) {
                final item = items[i];
                final detailParts = <String>[
                  '${item.totalOccurrences}x',
                  if (item.avgSameDayShift != null &&
                      item.avgSameDayShift! < 0)
                    strings.sameDayShiftStat(item.avgSameDayShift!)
                  else if (item.avgCoOccurringIntensity != null)
                    strings.stabilizerAvgMoodStat(
                      item.avgCoOccurringIntensity!,
                    ),
                ];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(item.icon, size: 16, color: tokens.ink),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.localizedLabel(strings),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              detailParts.join(' · '),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: tokens.ink2,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (i < items.length - 1)
              Divider(
                height: MindTokens.hairline,
                thickness: MindTokens.hairline,
                indent: 42,
                color: tokens.line,
              ),
          ],
          if (allItems.length > 3) ...[
            Divider(
              height: MindTokens.hairline,
              thickness: MindTokens.hairline,
              color: tokens.line,
            ),
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: tokens.ink,
              ),
              child: Text(
                _showAll
                    ? strings.showLessLabel
                    : strings.showAllCountLabel(allItems.length),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
