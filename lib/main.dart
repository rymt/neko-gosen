import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'dart:math' as math;

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const Scaffold(
        body: SafeArea(
          child: Center(
            child: StaffView(),
          ),
        ),
      ),
    );
  }
}

class StaffView extends StatefulWidget {
  const StaffView({super.key});

  @override
  State<StaffView> createState() => _StaffViewState();
}

class _StaffViewState extends State<StaffView> {
  bool isTreble = true;
  final GlobalKey _clefKey = GlobalKey();

  // Drag handle state
  double _handleOffset = 0.0; // persisted offset from initial center
  double? _draggedTop; // temporary during drag
  double _dragStartTop = 0.0;
  double _dragAccum = 0.0;

  void toggleClef() {
    setState(() {
      isTreble = !isTreble;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Use fixed spacing of 40px and place 3rd line at vertical center
    const double spacingGlobal = 40.0; // spacing between lines in px

    return LayoutBuilder(builder: (context, constraints) {
      final double containerWidth = constraints.maxWidth;
      final double containerHeight = constraints.maxHeight;

      // recompute based on actual container
      const double spacing = spacingGlobal;
      final double centerYLocal = containerHeight / 2;
      final double topLocal = centerYLocal - 2 * spacing;
      final List<double> lines = List.generate(5, (i) => topLocal + i * spacing);

      // Painter uses same top/spacing
      return Container(
        width: containerWidth,
        height: containerHeight,
        color: Colors.grey.shade200,
        child: Stack(
          children: [
            CustomPaint(
              size: Size(containerWidth, containerHeight),
              painter: StaffPainter(top: topLocal, spacing: spacing),
            ),

            // Clef computed once here
            Builder(builder: (ctx) {
              // staffHeight covers the visual range used by each clef
              final double staffHeight = isTreble ? (lines[4] - lines[0]) : (lines[3] - lines[0]);

              // compute SVG size and top position using consolidated constants
              final double svgHeight = staffHeight * (isTreble ? 1.8 : 1.25);
              final double widgetTop = centerYLocal - svgHeight / 2 + (isTreble ? 8.0 : -20.0);
              final double svgWidth = svgHeight * (isTreble ? 0.5 : 1.0);
              final double widgetLeft = isTreble ? 48.0 : 42.0;

              final String asset = isTreble ? 'assets/images/clef_treble.svg' : 'assets/images/clef_bass.svg';

              return Positioned(
                left: widgetLeft,
                top: widgetTop,
                child: GestureDetector(
                  onTap: toggleClef,
                  child: SizedBox(
                    key: _clefKey,
                    height: svgHeight,
                    width: svgWidth,
                    child: SvgPicture.asset(asset, color: Colors.black, fit: BoxFit.contain),
                  ),
                ),
              );
            }),

            // draggable handle centered initially on screen
            Builder(builder: (_) {
              // Grouped constants to avoid scattered magic numbers and to clarify intent.
              const double handleWidth = 60.0;
              const double handleHeight = 40.0;
              const double snapGrid = 20.0;

              // Note sizing and offsets
              const double noteSize = 156.0;
              const double noteLeftOffset = -105.0; // horizontal offset from the handle area to note
              // Offsets applied to the note's top depending on whether the handle is below or above initial
              const double noteTopOffsetHandleBelow = -58.0; // when handle is lower than initial (moved down)
              const double noteTopOffsetHandleAbove = 58.0;  // when handle is higher than initial (moved up)

              // Marker configuration
              const double markerThreshold = 120.0; // start showing markers after this delta
              const double markerStep = 40.0; // vertical spacing between markers
              const double markerLeftOffset = 16.0; // left shift from handle for marker placement
              const double markerExtraWidth = 32.0; // extra width beyond handle width
              const double markerUpBase = 100.0; // base offset for the first upward marker
              const double markerDownBase = 140.0; // base offset for the first downward marker

              // initial / dynamic positions
              final double initialTop = (constraints.maxHeight / 2) - (handleHeight / 2);
              final double currentTop = (_draggedTop != null) ? _draggedTop! : (initialTop + _handleOffset);
              final double handleLeft = (constraints.maxWidth / 2) - (handleWidth / 2);

              // compute note position using consolidated offsets
              final double noteLeft = (constraints.maxWidth / 2) + (handleWidth / 2) + noteLeftOffset + ((currentTop > initialTop) ? -5 : 0);
              final double noteTop = currentTop + (handleHeight / 2) - (noteSize / 2) + ((currentTop > initialTop) ? noteTopOffsetHandleBelow : noteTopOffsetHandleAbove);

              // marker calculations
              final double deltaUp = (initialTop - currentTop);
              final int maxUpIndex = (deltaUp >= markerThreshold) ? ((deltaUp - markerThreshold) / markerStep).floor() : -1;
              final double deltaDown = (currentTop - initialTop);
              final int maxDownIndex = (deltaDown >= markerThreshold) ? ((deltaDown - markerThreshold) / markerStep).floor() : -1;
              final double markerLeft = handleLeft - markerLeftOffset;
              final double markerWidth = handleWidth + markerExtraWidth;

              return Stack(
                children: [
                  // upward markers (above initialTop)
                  if (maxUpIndex >= 0) ...[
                    for (int m = 0; m <= maxUpIndex; m++)
                      Positioned(
                        left: markerLeft,
                        top: initialTop - (markerUpBase + markerStep * m),
                        child: IgnorePointer(
                          child: Container(
                            width: markerWidth,
                            height: 2.0,
                            color: Colors.black,
                          ),
                        ),
                      ),
                  ],

                  // downward markers (below initialTop)
                  if (maxDownIndex >= 0) ...[
                    for (int m = 0; m <= maxDownIndex; m++)
                      Positioned(
                        left: markerLeft,
                        top: initialTop + (markerDownBase + markerStep * m),
                        child: IgnorePointer(
                          child: Container(
                            width: markerWidth,
                            height: 2.0,
                            color: Colors.black,
                          ),
                        ),
                      ),
                  ],

                  // quarter note that follows the handle, behind the handle (doesn't block gestures)
                  Positioned(
                    left: noteLeft,
                    top: noteTop,
                    child: IgnorePointer(
                      child: Transform.rotate(
                        angle: (currentTop > initialTop) ? 0.0 : math.pi,
                        child: Opacity(
                          opacity: (_draggedTop != null) ? 0.5 : 1.0,
                          child: SvgPicture.asset(
                            'assets/images/quarter_note.svg',
                            height: noteSize,
                            width: noteSize,
                            color: Colors.black,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // draggable handle should be on top so it always receives pointer events
                  Positioned(
                    key: const ValueKey('drag_handle'),
                    left: handleLeft,
                    top: currentTop,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: (details) {
                        setState(() {
                          _dragAccum = 0.0;
                          _dragStartTop = currentTop;
                          _draggedTop = currentTop;
                        });
                      },
                      onPanUpdate: (details) {
                        setState(() {
                          _dragAccum += details.delta.dy;
                          double newTop = _dragStartTop + _dragAccum;
                          // snap to grid while dragging
                          newTop = (newTop / snapGrid).round() * snapGrid;
                          newTop = newTop.clamp(0.0, constraints.maxHeight - handleHeight);
                          _draggedTop = newTop;
                        });
                      },
                      onPanEnd: (details) {
                        setState(() {
                          if (_draggedTop != null) {
                            // persist offset relative to initialTop
                            final double newOffset = (_draggedTop! - initialTop).clamp(-initialTop, constraints.maxHeight - handleHeight - initialTop);
                            _handleOffset = newOffset;
                          }
                          _draggedTop = null;
                          _dragAccum = 0.0;
                        });
                      },
                      child: Container(
                        width: handleWidth,
                        height: handleHeight,
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(6.0),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      );
    });
  }
}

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
