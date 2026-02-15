import 'dart:ui';

/// Centralized layout metrics used by StaffView and StaffCanvas.
/// Immutable value object so parent and child can share the same metrics.
class LayoutMetrics {
  // Only configurable parameter: scale multiplier applied to the fixed base (40px)
  final double scale;

  const LayoutMetrics({this.scale = 0.5});

  // Effective spacing used by canvas and views
  double get spacing => 40.0 * scale;
  double get noteSize => 156.0 * scale;
  double get noteLeftOffset => -105.0 * scale;
  double get handleWidth => 60.0 * scale;
  double get markerWidth => 80.0 * scale;
  Size get clefTrebleSize => Size(144.0 * scale, 288.0 * scale);
  Size get clefBassSize => Size(150.0 * scale, 150.0 * scale);
  Offset get clefTrebleOffset => Offset(0.0, 136.0 * scale);
  Offset get clefBassOffset => Offset(0.0, 94.0 * scale);

  // Step size (pixels) for one note-step; keep as spacing / 2 for consistency
  double get stepPixels => spacing / 2;

  // Base left position used when placing the clef graphic (was previously hard-coded as 58)
  double get clefBaseLeft => 58.0;
}
