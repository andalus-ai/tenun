import 'package:flutter/material.dart';

import 'cartesian_tooltip_placement.dart';

/// Positions a measured tooltip in the local coordinate space of its overlay.
///
/// The anchor must be converted from chart-local coordinates by the owning
/// chart widget. The overlay's current constraints are used on every layout,
/// so viewport changes automatically recalculate placement.
class CartesianTooltipOverlay extends StatefulWidget {
  final Offset anchor;
  final Widget child;
  final double margin;
  final double gap;

  const CartesianTooltipOverlay({
    super.key,
    required this.anchor,
    required this.child,
    this.margin = 8,
    this.gap = 8,
  });

  @override
  State<CartesianTooltipOverlay> createState() =>
      _CartesianTooltipOverlayState();
}

class _CartesianTooltipOverlayState extends State<CartesianTooltipOverlay> {
  final GlobalKey _contentKey = GlobalKey();
  Size _measuredSize = Size.zero;
  BoxConstraints? _lastConstraints;
  bool _measurementScheduled = false;

  @override
  void didUpdateWidget(covariant CartesianTooltipOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child != widget.child) {
      _scheduleMeasurement();
    }
  }

  void _scheduleMeasurement() {
    if (_measurementScheduled) return;
    _measurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementScheduled = false;
      if (!mounted) return;
      final renderObject = _contentKey.currentContext?.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      final nextSize = renderObject.size;
      if (nextSize != _measuredSize) {
        setState(() => _measuredSize = nextSize);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Anchor-only updates (for example, pointer movement) must not trigger
        // another post-frame measurement. Re-measure only when the viewport's
        // constraints change or the tooltip child is replaced.
        if (_lastConstraints != constraints) {
          _lastConstraints = constraints;
          _scheduleMeasurement();
        }

        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 0.0;
        final height = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 0.0;
        final viewport = Rect.fromLTWH(0, 0, width, height);
        final maxWidth = (width - widget.margin * 2)
            .clamp(0.0, double.infinity)
            .toDouble();
        final maxHeight = (height - widget.margin * 2)
            .clamp(0.0, double.infinity)
            .toDouble();
        final position = CartesianTooltipPlacement.resolve(
          anchor: widget.anchor,
          viewport: viewport,
          tooltipSize: _measuredSize,
          gap: widget.gap,
          margin: widget.margin,
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: position.dx,
              top: position.dy,
              child: IgnorePointer(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxWidth,
                    maxHeight: maxHeight,
                  ),
                  child: KeyedSubtree(
                    key: _contentKey,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
