import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/lab_theme.dart';
import '../../app/theme/mind_tokens.dart';

/// Presents a token-styled modal bottom sheet (`surface` fill, `24dp` top
/// radius, hairline top border, `tokens.scrim` backdrop, `36x5` grabber pill).
Future<T?> showMindSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useRootNavigator = true,
  bool showGrabHandle = true,
  bool showCloseButton = false,
  bool scrollable = true,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(18, 10, 18, 28),
  String? title,
  String? subtitle,
  IconData? headerIcon,
  WidgetBuilder? footerBuilder,
  double maxHeightFraction = 0.90,
}) {
  final tokens = context.tokens;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    backgroundColor: Colors.transparent,
    barrierColor: tokens.scrim,
    elevation: 0,
    builder: (sheetContext) {
      return MindSheet(
        showGrabHandle: showGrabHandle,
        showCloseButton: showCloseButton,
        scrollable: scrollable,
        padding: padding,
        title: title,
        subtitle: subtitle,
        headerIcon: headerIcon,
        footer: footerBuilder?.call(sheetContext),
        maxHeightFraction: maxHeightFraction,
        child: builder(sheetContext),
      );
    },
  );
}

/// Modal bottom sheet container driven exclusively by [MindTokens].
class MindSheet extends StatelessWidget {
  const MindSheet({
    super.key,
    required this.child,
    this.showGrabHandle = true,
    this.showCloseButton = false,
    this.scrollable = true,
    this.title,
    this.subtitle,
    this.headerIcon,
    this.footer,
    this.maxHeightFraction = 0.90,
    this.padding = const EdgeInsets.fromLTRB(18, 10, 18, 28),
  });

  final Widget child;
  final bool showGrabHandle;
  final bool showCloseButton;
  final bool scrollable;
  final String? title;
  final String? subtitle;
  final IconData? headerIcon;
  final Widget? footer;
  final double maxHeightFraction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final size = MediaQuery.sizeOf(context);
    final maxHeight = size.height * maxHeightFraction.clamp(0.45, 0.95);
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isWide = size.width >= 840;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    final hasHeader = title != null || subtitle != null || headerIcon != null || showCloseButton;

    final sheet = Container(
      constraints: BoxConstraints(
        maxHeight: maxHeight,
        maxWidth: isWide ? 600 : double.infinity,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.sheetRadius),
        ),
        border: Border(
          top: BorderSide(color: tokens.line, width: MindTokens.hairline),
          left: isWide
              ? BorderSide(color: tokens.line, width: MindTokens.hairline)
              : BorderSide.none,
          right: isWide
              ? BorderSide(color: tokens.line, width: MindTokens.hairline)
              : BorderSide.none,
        ),
      ),
      // Remove bottom keyboard viewInsets inside the sheet container because the
      // outer Padding already lifts the entire sheet above the keyboard.
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showGrabHandle) ...[
                  Center(
                    child: Container(
                      width: 36,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: tokens.lineStrong,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ],
                if (hasHeader) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (headerIcon != null) ...[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: tokens.primarySoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            headerIcon,
                            size: 19,
                            color: tokens.accentInk,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (title != null || subtitle != null)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (title != null)
                                Semantics(
                                  header: true,
                                  child: Text(
                                    title!,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.headlineSmall,
                                  ),
                                ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle!,
                                  style: TextStyle(
                                    fontFamily: isRtl ? 'Noto Sans Arabic' : 'Inter',
                                    fontFamilyFallback: LabTheme.fontFallback,
                                    fontSize: 13.0,
                                    height: 1.4,
                                    color: tokens.ink2,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        const Spacer(),
                      if (showCloseButton)
                        IconButton(
                          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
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
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                Flexible(
                  child: scrollable ? SingleChildScrollView(child: child) : child,
                ),
                if (footer != null) ...[
                  const SizedBox(height: 12),
                  Container(height: MindTokens.hairline, color: tokens.line),
                  const SizedBox(height: 12),
                  footer!,
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: isWide ? Center(heightFactor: 1.0, child: sheet) : sheet,
    );
  }
}
