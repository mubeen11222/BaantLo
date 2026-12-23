import 'package:flutter/material.dart';

/// Shared responsive breakpoints and max-width wrappers for BaantLo.
///
/// - Mobile (`< 640`): existing mobile layout, untouched.
/// - Tablet (`640 – 1023`): intermediate layout with wider spacing & 3-col grid.
/// - Desktop (`>= 1024`): full-width marketplace website with top navbar.
class ResponsiveBreakpoints {
  ResponsiveBreakpoints._();

  static const double tablet = 640;
  static const double desktop = 1024;
  static const double wideDesktop = 1400;

  static const double maxPageWidth = 1280;
  static const double maxFormWidth = 720;
  static const double maxAuthWidth = 440;
  static const double maxChatWidth = 960;
  static const double maxProfileWidth = 1040;

  static bool isMobile(double width) => width < tablet;
  static bool isTablet(double width) => width >= tablet && width < desktop;
  static bool isDesktop(double width) => width >= desktop;

  static bool isMobileContext(BuildContext context) =>
      isMobile(MediaQuery.sizeOf(context).width);

  static bool isDesktopContext(BuildContext context) =>
      isDesktop(MediaQuery.sizeOf(context).width);

  static int gridColumns(double width) {
    if (width >= wideDesktop) return 5;
    if (width >= desktop) return 4;
    if (width >= tablet) return 3;
    return 2;
  }
}

/// Centers [child] within [maxWidth] on tablet/desktop while leaving mobile
/// completely unconstrained.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveBreakpoints.maxPageWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    return Align(
      alignment: Alignment.topCenter,
      child: content,
    );
  }
}
