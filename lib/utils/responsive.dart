import 'package:flutter/widgets.dart';

/// Breakpoint helpers for responsive layout.
///
/// Prefer using [LayoutBuilder] constraints where possible so that
/// the widget reacts to its own available width rather than the
/// screen width. Use [MediaQuery] variants when the widget occupies
/// the full screen.
class Responsive {
  Responsive._();

  /// Width at which we consider the device a tablet.
  static const double tabletBreakpoint = 600.0;

  /// Width at which we consider the device a desktop.
  static const double desktopBreakpoint = 1200.0;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= tabletBreakpoint;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= desktopBreakpoint;

  /// Maximum content width – prevents cards / forms from
  /// stretching across very wide screens.
  static double contentMaxWidth(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    if (w >= desktopBreakpoint) return 900.0;
    if (w >= tabletBreakpoint) return 720.0;
    return w;
  }

  /// Returns the appropriate grid column count for a photo grid.
  static int photoGridColumns(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    if (w >= desktopBreakpoint) return isLandscape ? 8 : 6;
    if (w >= tabletBreakpoint) return isLandscape ? 6 : 4;
    if (isLandscape) return 5;
    return w < 360 ? 2 : 3;
  }
}
