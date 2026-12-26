import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_hit_test_index.dart';

void main() {
  group('CartesianHitTestIndex', () {
    test('returns the most recently painted overlapping entry', () {
      final index = CartesianHitTestIndex<String>()
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, 30, 30),
            data: 'back',
          ),
        )
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(10, 10, 30, 30),
            data: 'front',
          ),
        );

      expect(index.firstAt(const Offset(15, 15))?.data, 'front');
      expect(index.firstAt(const Offset(5, 5))?.data, 'back');
      expect(index.firstAt(const Offset(50, 50)), isNull);
    });

    test('higher priority wins over later paint order', () {
      final index = CartesianHitTestIndex<String>()
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, 20, 20),
            data: 'priority',
            priority: 10,
          ),
        )
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, 20, 20),
            data: 'later',
          ),
        );

      expect(index.firstAt(const Offset(10, 10))?.data, 'priority');
    });

    test('returns every overlapping entry in paint order', () {
      final index = CartesianHitTestIndex<int>()
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, 20, 20),
            data: 1,
          ),
        )
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(5, 5, 20, 20),
            data: 2,
          ),
        );

      expect(index.allAt(const Offset(10, 10)).map((entry) => entry.data), [
        1,
        2,
      ]);
    });

    test('rejects invalid bounds and non-finite pointer positions', () {
      final index = CartesianHitTestIndex<String>()
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, double.infinity, 10),
            data: 'invalid',
          ),
        )
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, 10, 10),
            data: 'valid',
          ),
        );

      expect(index.length, 1);
      expect(index.firstAt(const Offset(double.nan, 1)), isNull);
      expect(index.firstAt(const Offset(1, double.infinity)), isNull);
    });

    test('clear removes all entries', () {
      final index = CartesianHitTestIndex<String>()
        ..add(
          const CartesianHitTestEntry(
            bounds: Rect.fromLTWH(0, 0, 10, 10),
            data: 'value',
          ),
        );

      index.clear();

      expect(index.isEmpty, isTrue);
      expect(index.entries, isEmpty);
    });
  });
}
