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
              final double staffHeight = isTreble ? (lines[4] - lines[0]) : (lines[3] - lines[0]);
              double svgHeight;
              double widgetTop;
              if (isTreble) {
                // use original size (1.0x) and keep the 80px upward shift
                svgHeight = staffHeight * 1.8 * 0.9;
                // shift down 40px from previous position
                widgetTop = centerYLocal - svgHeight / 2 - 10.0;
              } else {
                // apply 0.9 scaling to bass clef
                svgHeight = staffHeight * 1.4 * 0.85;
                widgetTop = centerYLocal - svgHeight / 2 - 15.0;
              }
               final String asset = isTreble ? 'assets/images/clef_treble.svg' : 'assets/images/clef_bass.svg';

               // compute width from SVG aspect ratio so the requested height scales properly
               final double assetAspect = isTreble ? (256.0 / 512.0) : (256.0 / 256.0); // treble svg 256x512, bass 256x256
               final double svgWidth = svgHeight * assetAspect;

               return Positioned(
                 left: 58,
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
              const double handleWidth = 60.0;
              const double handleHeight = 40.0;
              const double snapGrid = 20.0;

              // initial top for centered handle
              final double initialTop = (containerHeight / 2) - (handleHeight / 2);

              // compute the current displayed top: during drag use _draggedTop, otherwise persisted offset
              final double currentTop = (_draggedTop != null) ? _draggedTop! : (initialTop + _handleOffset);

              // left coordinate to center the handle horizontally
              final double handleLeft = (containerWidth / 2) - (handleWidth / 2);

              // determine handle color: turn light orange when moved >=240px above initialTop
              final bool movedUp240 = (initialTop - currentTop) >= 120.0;
              final Color handleColor = movedUp240 ? Colors.orange.withOpacity(0.45) : Colors.lightGreen.withOpacity(0.45);

              // note sizing and position (will follow the handle)
              final double noteSize = 156.0;
              final double noteLeft = (containerWidth / 2) + (handleWidth / 2) - 105.0 + ((currentTop > initialTop) ? -5 : 0); // gap to the right of handle
              final double noteTop = currentTop + (handleHeight / 2) - (noteSize / 2) + ((currentTop > initialTop) ? -55.0 : 59.0);

              // short horizontal marker line 40px above the staff when moved up >=120px
              final bool showMarkerLine = movedUp240;
              final double markerY = topLocal - 40.0;
              final double markerLeft = noteLeft - 20.0;
              final double markerWidth = noteSize + 40.0;

              return Stack(
                children: [
                  if (showMarkerLine)
                    Positioned(
                      left: markerLeft,
                      top: markerY,
                      child: IgnorePointer(
                        child: Container(
                          width: markerWidth,
                          height: 2.0,
                          color: Colors.black,
                        ),
                      ),
                    ),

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
                          newTop = newTop.clamp(0.0, containerHeight - handleHeight);
                          _draggedTop = newTop;
                        });
                      },
                      onPanEnd: (details) {
                        setState(() {
                          if (_draggedTop != null) {
                            // persist offset relative to initialTop
                            final double newOffset = (_draggedTop! - initialTop).clamp(-initialTop, containerHeight - handleHeight - initialTop);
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
                          color: handleColor,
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
