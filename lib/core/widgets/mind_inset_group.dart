import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_tokens.dart';
import 'mind_pressable.dart';

/// Clean iOS grouped section title positioned above a [MindInsetGroup].
class MindSectionHeader extends StatelessWidget {
  const MindSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 8),
  });

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: LabTheme.textStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: tokens.ink2,
                isArabic: isRtl,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Apple HIG Inset Grouped container (`cardRadius`, `0.5dp` border, automatic
/// inset hairline separators between children).
class MindInsetGroup extends StatelessWidget {
  const MindInsetGroup({
    super.key,
    required this.children,
    this.dividerIndent = 56.0,
    this.backgroundColor,
    this.borderColor,
    this.radius,
  });

  final List<Widget> children;
  final double dividerIndent;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final resolvedRadius = radius ?? tokens.cardRadius;
    final borderWidth = MindTokens.hairline;

    final visibleChildren = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      visibleChildren.add(children[i]);
      if (i < children.length - 1) {
        visibleChildren.add(
          Padding(
            padding: EdgeInsetsDirectional.only(start: dividerIndent),
            child: Divider(
              height: borderWidth,
              thickness: borderWidth,
              color: tokens.line,
            ),
          ),
        );
      }
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(resolvedRadius),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor ?? tokens.surface,
          borderRadius: BorderRadius.circular(resolvedRadius),
          border: Border.all(
            color: borderColor ?? tokens.line,
            width: borderWidth,
          ),
          boxShadow: tokens.shadows,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: visibleChildren,
        ),
      ),
    );
  }
}

/// Standard native iOS list row (`>= 54dp` min-height, optional leading icon
/// badge, title, optional subtitle, trailing text/widget, and RTL chevron).
class MindListRow extends StatelessWidget {
  const MindListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.iconBackgroundColor,
    this.trailingText,
    this.trailing,
    this.showChevron = true,
    this.destructive = false,
    this.onTap,
    this.semanticLabel,
    this.padding = const EdgeInsetsDirectional.fromSTEB(16, 12, 14, 12),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackgroundColor;
  final String? trailingText;
  final Widget? trailing;
  final bool showChevron;
  final bool destructive;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final titleColor = destructive ? tokens.safety : tokens.ink;
    final resolvedIconColor =
        iconColor ?? (destructive ? tokens.safety : tokens.ink);
    final resolvedIconBg =
        iconBackgroundColor ??
        (destructive ? tokens.safetySoft : tokens.surface2);

    final rowContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: resolvedIconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: resolvedIconColor),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: LabTheme.textStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: titleColor,
                      isArabic: isRtl,
                    ),
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: LabTheme.textStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w400,
                        height: 1.38,
                        color: tokens.ink2,
                        isArabic: isRtl,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null && trailingText!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  trailingText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: LabTheme.textStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: tokens.ink2,
                    isArabic: isRtl,
                  ),
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ] else if (onTap != null && showChevron) ...[
              const SizedBox(width: 6),
              Icon(
                CupertinoIcons.forward,
                size: 16,
                color: tokens.ink3,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return rowContent;
    final resolvedLabel = semanticLabel ??
        (trailing == null
            ? [
                title,
                ?subtitle,
                ?trailingText,
              ].join(', ')
            : null);
    return MindPressable(
      onPressed: onTap,
      semanticLabel: resolvedLabel,
      excludeChildSemantics: resolvedLabel != null && trailing == null,
      child: rowContent,
    );
  }
}
