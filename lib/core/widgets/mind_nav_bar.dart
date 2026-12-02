import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_tokens.dart';

/// Frosted iOS-style top navigation bar with a `0.5dp` bottom hairline divider
/// and RTL-aware back chevron (`>= 48x48dp` target).
class MindNavBar extends StatelessWidget implements PreferredSizeWidget {
  const MindNavBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.actions,
    this.centerTitle = true,
    this.showBottomBorder = true,
    this.backTooltip,
    this.onBack,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final List<Widget>? actions;
  final bool centerTitle;
  final bool showBottomBorder;
  final String? backTooltip;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(56.0);

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final canPop = Navigator.of(context).canPop();
    final effectiveLeading = leading ??
        (automaticallyImplyLeading && canPop
            ? IconButton(
                tooltip:
                    backTooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  CupertinoIcons.back,
                  size: 22,
                  color: tokens.ink,
                ),
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              )
            : null);

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.navGlass,
            border: showBottomBorder
                ? Border(
                    bottom: BorderSide(
                      color: tokens.line,
                      width: MindTokens.hairline,
                    ),
                  )
                : null,
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56.0,
            centerTitle: centerTitle,
            automaticallyImplyLeading: false,
            leading: effectiveLeading,
            title: titleWidget ??
                (title != null
                    ? Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LabTheme.textStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.25,
                          color: tokens.ink,
                          isArabic: Directionality.of(context) == TextDirection.rtl,
                        ),
                      )
                    : null),
            actions: actions,
          ),
        ),
      ),
    );
  }
}

/// Top-level Apple HIG Large Title screen header with clean breathing room,
/// optional subtitle or status row, and trailing action area.
class MindLargeTitleHeader extends StatelessWidget {
  const MindLargeTitleHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.statusRow,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: 14),
  });

  final String title;
  final String? subtitle;
  final Widget? statusRow;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(16.0);
          final stackTrailing =
              trailing != null &&
              (constraints.maxWidth < 330 || textScale > 19.0);
          final titleWidget = Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LabTheme.textStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                height: 1.14,
                letterSpacing: -0.65,
                color: tokens.ink,
                isArabic: isRtl,
              ),
            ),
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (statusRow != null) ...[
                statusRow!,
                const SizedBox(height: 6),
              ],
              if (stackTrailing) ...[
                titleWidget,
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: trailing!,
                ),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: titleWidget),
                    if (trailing != null) ...[
                      const SizedBox(width: 12),
                      Flexible(flex: 0, child: trailing!),
                    ],
                  ],
                ),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: LabTheme.textStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w400,
                    height: 1.4,
                    color: tokens.ink2,
                    isArabic: isRtl,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
