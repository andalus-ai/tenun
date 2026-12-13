import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_tooltip_placement.dart';

void main() {
  const viewport = Rect.fromLTWH(0, 0, 400, 300);
  const tooltip = Size(120, 80);

  group('CartesianTooltipPlacement', () {
    test('places tooltip to the right and below when there is room', () {
      expect(
        CartesianTooltipPlacement.resolve(
          anchor: const Offset(40, 50),
          viewport: viewport,
          tooltipSize: tooltip,
        ),
        const Offset(48, 58),
      );
    });

    test('flips left when the right edge would overflow', () {
      expect(
        CartesianTooltipPlacement.resolve(
          anchor: const Offset(350, 50),
          viewport: viewport,
          tooltipSize: tooltip,
        ),
        const Offset(222, 58),
      );
    });

    test('flips above when the bottom edge would overflow', () {
      expect(
        CartesianTooltipPlacement.resolve(
          anchor: const Offset(40, 270),
          viewport: viewport,
          tooltipSize: tooltip,
        ),
        const Offset(48, 182),
      );
    });

    test('clamps to safe margins when tooltip cannot fit on either side', () {
      expect(
        CartesianTooltipPlacement.resolve(
          anchor: const Offset(390, 290),
          viewport: viewport,
          tooltipSize: const Size(500, 400),
        ),
        const Offset(8, 8),
      );
    });

    test('rejects invalid geometry without propagating non-finite offsets', () {
      final result = CartesianTooltipPlacement.resolve(
        anchor: const Offset(double.nan, 20),
        viewport: viewport,
        tooltipSize: tooltip,
      );
      expect(result.dx.isFinite, isTrue);
      expect(result.dy.isFinite, isTrue);
    });
  });
}
