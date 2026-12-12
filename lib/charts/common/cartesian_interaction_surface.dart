import 'package:flutter/material.dart';

/// Shared pointer and keyboard interaction surface for Cartesian charts.
///
/// Pointer coordinates are forwarded unchanged in the chart's local space.
/// Keyboard navigation selects renderer-owned hit regions in their paint order.
class CartesianInteractionSurface extends StatefulWidget {
  final Widget child;
  final ValueChanged<Offset>? onHover;
  final ValueChanged<Offset>? onTap;
  final VoidCallback? onExit;
  final VoidCallback? onDismiss;
  final int Function()? keyboardItemCount;
  final ValueChanged<int>? onKeyboardSelect;
  final String semanticsLabel;

  const CartesianInteractionSurface({
    super.key,
    required this.child,
    required this.semanticsLabel,
    this.onHover,
    this.onTap,
    this.onExit,
    this.onDismiss,
    this.keyboardItemCount,
    this.onKeyboardSelect,
  });

  @override
  State<CartesianInteractionSurface> createState() =>
      _CartesianInteractionSurfaceState();
}

class _CartesianInteractionSurfaceState
    extends State<CartesianInteractionSurface> {
  late final FocusNode _focusNode;
  int _selectedIndex = -1;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(debugLabel: '${widget.semanticsLabel} interaction');
  }

  @override
  void didUpdateWidget(covariant CartesianInteractionSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.semanticsLabel != widget.semanticsLabel) {
      _focusNode.debugLabel = '${widget.semanticsLabel} interaction';
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _selectedIndex = -1;
      widget.onDismiss?.call();
      return KeyEventResult.handled;
    }

    final count = widget.keyboardItemCount?.call() ?? 0;
    if (count <= 0 || widget.onKeyboardSelect == null) {
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space) {
      final index = _selectedIndex < 0 ? 0 : _selectedIndex;
      _select(index);
      return KeyEventResult.handled;
    }

    final delta = key == LogicalKeyboardKey.arrowRight ||
            key == LogicalKeyboardKey.arrowDown
        ? 1
        : key == LogicalKeyboardKey.arrowLeft ||
                key == LogicalKeyboardKey.arrowUp
            ? -1
            : 0;
    if (delta == 0) return KeyEventResult.ignored;

    final next = _selectedIndex < 0
        ? (delta > 0 ? 0 : count - 1)
        : (_selectedIndex + delta + count) % count;
    _select(next);
    return KeyEventResult.handled;
  }

  void _select(int index) {
    _selectedIndex = index;
    widget.onKeyboardSelect?.call(index);
  }

  void _handleTapDown(TapDownDetails details) {
    _focusNode.requestFocus();
    _selectedIndex = -1;
    widget.onTap?.call(details.localPosition);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: widget.semanticsLabel,
      hint: 'Tap a data point or use the arrow keys to explore values. '
          'Press Enter or Space to select, and Escape to dismiss.',
      focusable: true,
      child: Focus(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyEvent,
        child: TapRegion(
          onTapOutside: (_) => widget.onDismiss?.call(),
          child: MouseRegion(
            onHover: widget.onHover == null
                ? null
                : (event) => widget.onHover!(event.localPosition),
            onExit: widget.onExit == null ? null : (_) => widget.onExit!(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: widget.onTap == null ? null : _handleTapDown,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
