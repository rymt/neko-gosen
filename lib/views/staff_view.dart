import 'package:flutter/material.dart';

import '../shared/staff_canvas.dart';
import '../shared/layout_metrics.dart';

class StaffView extends StatefulWidget {
  const StaffView({super.key});

  @override
  State<StaffView> createState() => _StaffViewState();
}

class _StaffViewState extends State<StaffView> {
  bool isTreble = true;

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
    // const double spacingGlobal = 40.0; // spacing between lines in px

    return LayoutBuilder(builder: (context, constraints) {
      final double containerWidth = constraints.maxWidth;
      final double containerHeight = constraints.maxHeight;

      // recompute based on actual container
      final double centerYLocal = containerHeight / 2;

      // Shared constants (moved up so StaffCanvas can use them)
      final LayoutMetrics metrics = const LayoutMetrics();
      final double handleWidth = metrics.handleWidth;
      final double handleHeight = metrics.spacing; // follow metrics spacing
      final double snapGrid = metrics.stepPixels;

      // (noteTop offsets removed) handleHeight is used to compute handle midpoint

      // initial / dynamic positions
      final double initialTop = (constraints.maxHeight / 2) - (handleHeight / 2);
      final double currentTop = (_draggedTop != null) ? _draggedTop! : (initialTop + _handleOffset);
      final double handleLeft = (constraints.maxWidth / 2) - (handleWidth / 2);

      // compute noteOffsetSteps from the handle midpoint: use metrics.stepPixels
      final double handleMidY = currentTop + (handleHeight / 2);
      final double relativeFromCenter = handleMidY - centerYLocal; // positive = below center
      int noteOffsetSteps = (relativeFromCenter / metrics.stepPixels).round();

      // preserve initial note at -120px (6 steps up) when no persisted offset and not dragging
      if (_handleOffset == 0.0 && _draggedTop == null) {
        // use 0 as the initial step per user request
        noteOffsetSteps = 0;
      }

      final double noteOpacity = (_draggedTop != null) ? 0.5 : 1.0;

      // Log computed values to the console for debugging
      debugPrint('StaffView: handleMid=${handleMidY.toStringAsFixed(1)}, steps=$noteOffsetSteps, opacity=${noteOpacity.toStringAsFixed(2)}, isTreble=$isTreble');

      // Derive clef geometry from centralized metrics so tap area matches StaffCanvas
      final Size clefSize = isTreble ? metrics.clefTrebleSize : metrics.clefBassSize;
      final Offset clefOffset = isTreble ? metrics.clefTrebleOffset : metrics.clefBassOffset;
      final double clefTop = centerYLocal - clefOffset.dy;
      final double clefLeft = metrics.clefBaseLeft - clefOffset.dx;

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) {
          // Toggle clef when tapping inside the clef's drawn rectangle
          final Offset p = details.localPosition;
          if (p.dx >= clefLeft && p.dx <= (clefLeft + clefSize.width) && p.dy >= clefTop && p.dy <= (clefTop + clefSize.height)) {
            toggleClef();
          }
        },
        child: Container(
          width: containerWidth,
          height: containerHeight,
          color: Colors.grey.shade200,
          child: Stack(
            children: [
              // Shared canvas draws staff, clef and optional note based on passed params
              Positioned.fill(
                child: StaffCanvas(
                  isTreble: isTreble,
                  metrics: metrics,
                  noteOffsetSteps: noteOffsetSteps,
                  noteOpacity: noteOpacity,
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
                      debugPrint('StaffView: pan start currentTop=$currentTop');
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
                        debugPrint('StaffView: drag end persisted offset=$_handleOffset');
                      }
                      _draggedTop = null;
                      _dragAccum = 0.0;
                    });
                  },
                  child: Container(
                    width: handleWidth,
                    height: handleHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6.0),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
