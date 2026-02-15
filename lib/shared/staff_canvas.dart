import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:math' as math;
import 'layout_metrics.dart';

class StaffPainter extends CustomPainter {
  final double top;
  final double spacing;

  StaffPainter({required this.top, required this.spacing});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 5; i++) {
      final double y = top + i * spacing;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Simplified StaffCanvas: external API limited to isTreble, noteOffsetSteps and noteOpacity.
class StaffCanvas extends StatelessWidget {
  final bool isTreble;
  final LayoutMetrics metrics;
  // Integer steps: positive = below center, negative = above.
  final int noteOffsetSteps;
  final double noteOpacity;

  const StaffCanvas({
    super.key,
    this.isTreble = true,
    this.metrics = const LayoutMetrics(),
    this.noteOffsetSteps = 0,
    this.noteOpacity = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final double width = constraints.maxWidth;
      final double height = constraints.maxHeight;

      // Use centralized metrics
      final double spacing = metrics.spacing;
      final double stepPixels = metrics.stepPixels;
      final double noteSize = metrics.noteSize;
      final double noteLeftOffset = metrics.noteLeftOffset;
      final double markerWidth = metrics.markerWidth;
      final Size clefSize = isTreble ? metrics.clefTrebleSize : metrics.clefBassSize;
      final Offset clefOffset = isTreble ? metrics.clefTrebleOffset : metrics.clefBassOffset;

      final double centerYLocal = height / 2;
      final double topLocal = centerYLocal - 2 * spacing;

      // Clef sizing heuristics (internal)
      final double clefTop = centerYLocal - clefOffset.dy;
      final double clefLeft = metrics.clefBaseLeft - clefOffset.dx;

      // Note position (convert steps -> pixels)
      final double noteTop = centerYLocal + noteOffsetSteps * stepPixels + spacing * (noteOffsetSteps > 0 ? -1.45 : 1.45) - (noteSize / 2);
      final double noteLeft = (width / 2) + noteLeftOffset + spacing * (noteOffsetSteps > 0 ? 0.6 : 0.7);

      // Rotation: above center -> rotate 180deg
      final double computedNoteAngle = (noteOffsetSteps > 0) ? 0.0 : math.pi;
      final double computedNoteOpacity = noteOpacity.clamp(0.0, 1.0);

      // Marker generation based on deltaPixels
      final List<Widget> markerWidgets = [];
      if (noteOffsetSteps <= -6) {
        final int maxUpIndex = ((-noteOffsetSteps - 6) / 2).floor();
        // markerWidth is the full width; left is center minus half width
        final double mLeft = (width / 2) - (markerWidth / 2);
        final double mWidth = markerWidth;
        for (int m = 0; m <= maxUpIndex; m++) {
          markerWidgets.add(Positioned(
            left: mLeft,
            top: centerYLocal - spacing * (m + 3),
            child: IgnorePointer(child: Container(width: mWidth, height: 2.0, color: Colors.black)),
          ));
        }
      } else if (noteOffsetSteps >= 6) {
        final int maxDownIndex = ((noteOffsetSteps - 6) / 2).floor();
        final double mLeft = (width / 2) - (markerWidth / 2);
        final double mWidth = markerWidth;
        for (int m = 0; m <= maxDownIndex; m++) {
          markerWidgets.add(Positioned(
            left: mLeft,
            top: centerYLocal + spacing * (m + 3),
            child: IgnorePointer(child: Container(width: mWidth, height: 2.0, color: Colors.black)),
          ));
        }
      }

      return Stack(children: [
        CustomPaint(size: Size(width, height), painter: StaffPainter(top: topLocal, spacing: spacing)),

        // Clef
        Positioned(
          left: clefLeft,
          top: clefTop,
          child: SizedBox(
            height: clefSize.height,
            width: clefSize.width,
            child: SvgPicture.asset(isTreble ? 'assets/images/clef_treble.svg' : 'assets/images/clef_bass.svg', color: Colors.black, fit: BoxFit.contain),
          ),
        ),

        // Markers
        ...markerWidgets,

        // Note
        // always render a note (noteOffsetSteps is non-nullable)
        Positioned(
          left: noteLeft,
          top: noteTop,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: computedNoteAngle,
              child: Opacity(
                opacity: computedNoteOpacity,
                child: SvgPicture.asset('assets/images/quarter_note.svg', height: noteSize, width: noteSize, color: Colors.black, fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ]);
    });
  }
}
