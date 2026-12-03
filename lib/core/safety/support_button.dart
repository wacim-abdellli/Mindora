import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/localization/app_strings.dart';
import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_tokens.dart';
import '../widgets/mind_button.dart';
import '../widgets/mind_pressable.dart';
import '../widgets/mind_sheet.dart';
import '../widgets/mind_toast.dart';
import 'safety_model.dart';

/// Persistent, high-contrast one-tap safety shield reachable from every tab.
class SupportButton extends ConsumerWidget {
  const SupportButton({super.key, this.compact = false});

  final bool compact;

  void _openSupportSheet(BuildContext context) {
    SupportModalSheet.show(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    return Tooltip(
      message: strings.needSupportBtn,
      excludeFromSemantics: true,
      child: MindPressable(
        onPressed: () => _openSupportSheet(context),
        semanticLabel: strings.needSupportBtn,
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: tokens.safetySoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: tokens.safety.withValues(alpha: 0.38),
                  width: 1.2,
                ),
              ),
              child: Icon(
                CupertinoIcons.shield,
                size: 20,
                color: tokens.safety,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm, non-intrusive footer link opening [SupportModalSheet] without
/// crowding top navigation bars or stealing visual breathing room.
class EmergencyHelpLink extends ConsumerWidget {
  const EmergencyHelpLink({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final tokens = context.tokens;

    if (compact) {
      return MindPressable(
        key: const ValueKey<String>('emergency-help-link'),
        onPressed: () => SupportModalSheet.show(context),
        semanticLabel: strings.supportCrisisRowTitle,
        excludeChildSemantics: true,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  CupertinoIcons.shield_lefthalf_fill,
                  size: 16,
                  color: tokens.safety,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    strings.crisisHelplinesShortLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LabTheme.textStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      isArabic: strings.isArabic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return MindPressable(
      key: const ValueKey<String>('emergency-help-link'),
      onPressed: () => SupportModalSheet.show(context),
      semanticLabel: strings.supportCrisisRowTitle,
      excludeChildSemantics: true,
      borderRadius: BorderRadius.circular(tokens.chipRadius),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.surface2,
          borderRadius: BorderRadius.circular(tokens.chipRadius),
          border: Border.all(color: tokens.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              CupertinoIcons.heart_circle,
              size: 18,
              color: tokens.safety,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                strings.supportCrisisRowTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LabTheme.textStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal bottom sheet presenting Tunisian crisis & supportive resources
/// (`80 10 50 50`, `190`, `198`) with >= 48dp 1-tap call buttons.
class SupportModalSheet extends ConsumerWidget {
  const SupportModalSheet({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.lightImpact();
    return showMindSheet<void>(
      context: context,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      builder: (_) => const SupportModalSheet(),
    );
  }

  Future<void> _makeCall(
    BuildContext context,
    AppStrings strings,
    String phone,
  ) async {
    HapticFeedback.mediumImpact();
    final uri = Uri.parse('tel:$phone');
    var launched = false;
    try {
      if (await canLaunchUrl(uri)) {
        launched = await launchUrl(uri);
      }
    } catch (_) {
      launched = false;
    }
    if (!launched) {
      await Clipboard.setData(ClipboardData(text: _formatPhone(phone)));
      if (context.mounted) {
        showMindToast(context, strings.dialerCopiedToast(_formatPhone(phone)));
      }
    }
  }

  Future<void> _openWeb(
    BuildContext context,
    AppStrings strings,
    String url,
  ) async {
    final uri = Uri.parse(url);
    var launched = false;
    try {
      if (await canLaunchUrl(uri)) {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      launched = false;
    }
    if (!launched) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        showMindToast(context, strings.linkCopiedToast(url));
      }
    }
  }

  String _formatPhone(String raw) {
    if (raw == '80105050') return '80 10 50 50';
    return raw;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final resources = CrisisResource.tunisianResources;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tokens.safetySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(
                CupertinoIcons.shield,
                color: tokens.safety,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.supportModalTitle,
                      style: LabTheme.textStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: tokens.ink,
                        isArabic: isRtl,
                      ),
                    ),
                    Text(
                      strings.supportModalSub,
                      style: LabTheme.textStyle(
                        fontSize: 13.0,
                        color: tokens.ink2,
                        isArabic: isRtl,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: tokens.surface2,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  CupertinoIcons.xmark,
                  size: 16,
                  color: tokens.ink2,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          strings.supportModalBody,
          style: LabTheme.textStyle(
            fontSize: 14.5,
            color: tokens.ink2,
            height: 1.5,
            isArabic: isRtl,
          ),
        ),
        const SizedBox(height: 16),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: resources.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (ctx, index) {
              final res = resources[index];
              final hasPhone = res.phone.isNotEmpty;

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surface2,
                  borderRadius: BorderRadius.circular(tokens.tileRadius),
                  border: Border.all(
                    color: tokens.line,
                    width: MindTokens.hairline,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            res.localizedName(strings),
                            style: LabTheme.textStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: tokens.ink,
                              isArabic: isRtl,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            res.localizedDescription(strings),
                            style: LabTheme.textStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              color: tokens.ink2,
                              isArabic: isRtl,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (hasPhone)
                      MindButton(
                        text: _formatPhone(res.phone),
                        leadingIcon: CupertinoIcons.phone,
                        variant: MindButtonVariant.danger,
                        size: MindButtonSize.md,
                        onPressed: () =>
                            _makeCall(context, strings, res.phone),
                      )
                    else if (res.website != null)
                      MindButton(
                        text: strings.infoBadge,
                        variant: MindButtonVariant.secondary,
                        size: MindButtonSize.md,
                        onPressed: () =>
                            _openWeb(context, strings, res.website!),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
