import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/localization/app_strings.dart';
import '../../../app/localization/locale_controller.dart';
import '../../../app/theme/lab_theme.dart';
import '../../../app/theme/mind_tokens.dart';
import '../../../core/safety/support_button.dart';
import '../../../core/widgets/mind_inset_group.dart';
import '../../../core/widgets/mind_nav_bar.dart';
import '../../../core/widgets/mind_pressable.dart';
import '../../../core/widgets/mind_sheet.dart';
import '../../../core/widgets/mind_spinner.dart';
import '../../../core/widgets/mind_toast.dart';
import '../../journal/presentation/widgets/journal_memory_sheet.dart';
import '../../profile/controllers/profile_controller.dart';
import '../controllers/investigation_providers.dart';
import '../domain/case_model.dart';
import '../domain/statement.dart';
import 'ai_companion_hub_view.dart';
import 'widgets/custom_ai_instructions_sheet.dart';
import 'widgets/live_dialogue_view.dart';

/// Calm single-bar `Talk` sanctuary:
/// - Minimalist 56dp AppBar (`Talk` + quiet status dot, `[History]`, `[+]`, `[...]`, `[Help]`)
/// - Zero manual mode-picker clutter: AI adapts tone & quick options dynamically
class FlashCaseScreen extends ConsumerStatefulWidget {
  const FlashCaseScreen({super.key, this.initialHubView = false});

  final bool initialHubView;

  @override
  ConsumerState<FlashCaseScreen> createState() => _FlashCaseScreenState();
}

class _FlashCaseScreenState extends ConsumerState<FlashCaseScreen> {
  late bool _showHubView;
  bool _isSynthesizing = false;

  @override
  void initState() {
    super.initState();
    _showHubView = widget.initialHubView;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureActiveCase();
    });
  }

  Future<void> _ensureActiveCase() async {
    final active = await ref
        .read(activeCaseControllerProvider.notifier)
        .ensureHydrated();
    if (active == null || active.isCompleted) {
      if (mounted) {
        await ref
            .read(activeCaseControllerProvider.notifier)
            .startNewCase('');
      }
    }
  }

  Future<void> _saveSummaryNote(BuildContext context, AppStrings strings) async {
    final currentCase = ref.read(activeCaseControllerProvider).value;
    if (currentCase == null ||
        !currentCase.statements.any((s) => s.speaker == StatementSpeaker.user) ||
        _isSynthesizing) {
      return;
    }

    setState(() => _isSynthesizing = true);
    HapticFeedback.mediumImpact();

    try {
      final service = ref.read(investigatorServiceProvider);
      final locale = ref.read(localeControllerProvider);
      final profile = ref.read(profileControllerProvider).value;

      final summary = await service.summarizeFindings(
        currentCase: currentCase,
        languageCode: locale.languageCode,
        profile: profile,
      );

      final notifier = ref.read(activeCaseControllerProvider.notifier);
      // Strict provenance: store AI summary ONLY in findingsSummary; never
      // overwrite CaseModel.userConclusion ("Patient's own words").
      await notifier.saveFindings(summary);

      if (!context.mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        unawaited(router.push('/case/${currentCase.id}'));
      } else {
        showMindToast(
          context,
          strings.caseSynthesizedSuccess,
          variant: MindToastVariant.success,
        );
      }
    } catch (_) {
      // Keep calm without disruptive error banners
    } finally {
      if (mounted) {
        setState(() => _isSynthesizing = false);
      }
    }
  }

  Future<void> _openMoreSheet(BuildContext context, AppStrings strings) async {
    final activeCase = ref.read(activeCaseControllerProvider).value;
    final hasUserMessages = activeCase != null &&
        activeCase.statements.any((s) => s.speaker == StatementSpeaker.user);
    final isPrivate = activeCase?.isPrivate ?? false;

    await showMindSheet<void>(
      context: context,
      showCloseButton: true,
      title: strings.navTalk,
      builder: (ctx) {
        Widget row({
          required IconData icon,
          required String title,
          String? subtitle,
          required VoidCallback onTap,
        }) {
          return MindListRow(
            icon: icon,
            title: title,
            subtitle: subtitle,
            onTap: () {
              Navigator.of(ctx).pop();
              onTap();
            },
          );
        }

        return MindInsetGroup(
          children: [
            row(
              icon: CupertinoIcons.slider_horizontal_3,
              title: strings.listeningPrefsLabel,
              onTap: () => CustomAiInstructionsSheet.show(context),
            ),
            if (activeCase != null)
              row(
                icon: isPrivate
                    ? CupertinoIcons.lock_fill
                    : CupertinoIcons.lock_open,
                title: strings.talkPrivateToggleTitle,
                subtitle: isPrivate ? strings.privacyPrivateSessionTag : null,
                onTap: () async {
                  await ref
                      .read(activeCaseControllerProvider.notifier)
                      .toggleCasePrivacy(activeCase.id);
                  if (!context.mounted) return;
                  final nowPrivate =
                      ref.read(activeCaseControllerProvider).value?.isPrivate ??
                      !isPrivate;
                  if (nowPrivate) {
                    showMindToast(context, strings.talkPrivateEnabledNotice);
                  }
                },
              ),
            if (hasUserMessages)
              row(
                icon: CupertinoIcons.doc_checkmark,
                title: strings.saveTakeawayReportBtn,
                onTap: () => _saveSummaryNote(context, strings),
              ),
            row(
              icon: CupertinoIcons.bookmark,
              title: strings.memoryVaultTitle,
              onTap: () => JournalMemorySheet.show(context),
            ),
            row(
              icon: CupertinoIcons.shield_lefthalf_fill,
              title: strings.supportCrisisRowTitle,
              onTap: () => SupportModalSheet.show(context),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final caseAsync = ref.watch(activeCaseControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;
    final caseModel = caseAsync.value;
    final isPrivate = caseModel?.isPrivate ?? false;

    ref.listen<AsyncValue<CaseModel?>>(activeCaseControllerProvider, (
      prev,
      next,
    ) {
      if (prev?.value != null &&
          next.value != null &&
          prev!.value!.id != next.value!.id) {
        if (_showHubView) {
          setState(() => _showHubView = false);
        }
      }
    });
    ref.listen<int>(companionHubSignalProvider, (prev, next) {
      if (prev != next && !_showHubView && mounted) {
        setState(() => _showHubView = true);
      }
    });

    final screenWidth = MediaQuery.sizeOf(context).width;
    final scaledBody = MediaQuery.textScalerOf(context).scale(14);
    final compactHeader = screenWidth < 360 || scaledBody > 18;

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: MindNavBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        leading: _showHubView
            ? IconButton(
                icon: Icon(CupertinoIcons.back, size: 22, color: tokens.ink),
                tooltip: strings.backBtn,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => setState(() => _showHubView = false),
              )
            : null,
        titleWidget: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                strings.navTalk,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LabTheme.textStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                  letterSpacing: -0.3,
                  color: tokens.ink,
                ),
              ),
            ),
            if (!_showHubView && caseModel != null) ...[
              const SizedBox(width: 8),
              MindPressable(
                key: const ValueKey('talk-header-privacy-pill'),
                semanticLabel: strings.talkPrivateToggleTitle,
                selected: isPrivate,
                borderRadius: BorderRadius.circular(12),
                onPressed: () async {
                  HapticFeedback.selectionClick();
                  await ref
                      .read(activeCaseControllerProvider.notifier)
                      .toggleCasePrivacy(caseModel.id);
                  if (!context.mounted) return;
                  final nowPrivate =
                      ref.read(activeCaseControllerProvider).value?.isPrivate ??
                      !isPrivate;
                  if (nowPrivate) {
                    showMindToast(context, strings.talkPrivateEnabledNotice);
                  }
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compactHeader ? 7 : 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isPrivate ? tokens.cardTint : tokens.surface2,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isPrivate ? tokens.ink : tokens.line,
                          width: isPrivate ? 1.0 : MindTokens.hairline,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPrivate
                                ? CupertinoIcons.lock
                                : CupertinoIcons.lock_open,
                            key: isPrivate
                                ? const ValueKey('talk-private-lock-badge')
                                : null,
                            size: 13,
                            color: isPrivate ? tokens.ink : tokens.ink2,
                          ),
                          if (!compactHeader) ...[
                            const SizedBox(width: 4),
                            Text(
                              isPrivate
                                  ? strings.talkPrivateShortPill
                                  : strings.talkSharedShortPill,
                              style: LabTheme.textStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w700,
                                color: isPrivate ? tokens.ink : tokens.ink2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (!_showHubView)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 2),
              child: MindPressable(
                key: const ValueKey('talk-history-btn'),
                semanticLabel: strings.talkHistoryTooltip,
                borderRadius: BorderRadius.circular(tokens.chipRadius),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _showHubView = true);
                },
                child: Tooltip(
                  message: strings.talkHistoryTooltip,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Center(
                      widthFactor: 1.0,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (screenWidth >= 355 && scaledBody <= 18)
                              ? 10
                              : 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: tokens.line,
                            width: MindTokens.hairline,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.clock,
                              size: 16,
                              color: tokens.ink,
                            ),
                            if (screenWidth >= 355 && scaledBody <= 18) ...[
                              const SizedBox(width: 5),
                              Text(
                                strings.talkHistoryShortBtn,
                                style: LabTheme.textStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.ink,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (!_showHubView)
            IconButton(
              key: const ValueKey('talk-new-chat-btn'),
              icon: Icon(CupertinoIcons.plus, size: 22, color: tokens.ink),
              tooltip: strings.newConversationBtn,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () async {
                HapticFeedback.lightImpact();
                final active = ref.read(activeCaseControllerProvider).value;
                final hasUserMessages = active != null &&
                    active.statements
                        .any((s) => s.speaker == StatementSpeaker.user);
                if (active != null && !active.isCompleted && !hasUserMessages) {
                  if (mounted) {
                    showMindToast(context, strings.alreadyFreshChatNotice);
                  }
                  return;
                }
                await ref
                    .read(activeCaseControllerProvider.notifier)
                    .startNewCase('');
              },
            ),
          IconButton(
            key: const ValueKey('talk-more-btn'),
            icon: Icon(CupertinoIcons.ellipsis, size: 22, color: tokens.ink),
            tooltip: strings.listeningPrefsLabel,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _openMoreSheet(context, strings),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: _showHubView
                ? AiCompanionHubView(
                    onSessionSelected: () {
                      if (mounted && _showHubView) {
                        setState(() => _showHubView = false);
                      }
                    },
                  )
                : (caseModel != null
                      ? LiveDialogueView(caseModel: caseModel)
                      : Center(
                          child: MindSpinner(
                            radius: 12,
                            color: tokens.primary,
                          ),
                        )),
          ),
        ),
      ),
    );
  }
}

void unawaited(Future<void>? future) {}
