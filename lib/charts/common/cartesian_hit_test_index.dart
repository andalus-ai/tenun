import 'package:material_ui/material_ui.dart';

/// A typed hit-test region produced by a chart renderer.
///
/// [bounds] are expressed in the chart painter's local coordinate space.
/// The payload remains chart-family-owned so this primitive does not couple
/// the shared interaction layer to Bar, Line, or any particular data model.
@immutable
class CartesianHitTestEntry<T> {
  final Rect bounds;
  final T data;
  final int priority;

  const CartesianHitTestEntry({
    required this.bounds,
    required this.data,
    this.priority = 0,
  });

  bool contains(Offset position) =>
      bounds.isFinite &&
      bounds.width >= 0 &&
      bounds.height >= 0 &&
      bounds.contains(position);
}

/// Ordered hit-test storage shared by Cartesian chart families.
///
/// Higher-priority entries win. Entries with equal priority preserve reverse
/// insertion order, allowing later-painted shapes to receive pointer input.
class CartesianHitTestIndex<T> {
  final List<CartesianHitTestEntry<T>> _entries = [];

  List<CartesianHitTestEntry<T>> get entries =>
      List<CartesianHitTestEntry<T>>.unmodifiable(_entries);

  bool get isEmpty => _entries.isEmpty;

  int get length => _entries.length;

  void add(CartesianHitTestEntry<T> entry) {
    if (!entry.bounds.isFinite ||
        entry.bounds.width < 0 ||
        entry.bounds.height < 0) {
      return;
    }
    _entries.add(entry);
  }

  void addAll(Iterable<CartesianHitTestEntry<T>> entries) {
    for (final entry in entries) {
      add(entry);
    }
  }

  CartesianHitTestEntry<T>? firstAt(Offset position) {
    if (!position.dx.isFinite || !position.dy.isFinite) return null;
    CartesianHitTestEntry<T>? best;
    for (final entry in _entries) {
      if (!entry.contains(position)) continue;
      if (best == null || entry.priority >= best.priority) {
        best = entry;
      }
    }
    return best;
  }

  List<CartesianHitTestEntry<T>> allAt(Offset position) {
    if (!position.dx.isFinite || !position.dy.isFinite) {
      return const [];
    }
    return List<CartesianHitTestEntry<T>>.unmodifiable(
      _entries.where((entry) => entry.contains(position)),
    );
  }

  void clear() => _entries.clear();
}
