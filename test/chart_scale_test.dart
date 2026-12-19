import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/line/chart_scale.dart';

void main() {
  group('ChartScale', () {
    test('fits small non-zero latency values without forcing zero', () {
      final scale = ChartScale.fromValues(
        [0.18, 0.19, 0.21],
        unit: 's',
      );

      expect(scale.scaleValue(0.18), 180);
      expect(scale.scaleValue(0.21), 210);
      expect(scale.unit, 'ms');
      expect(scale.min, greaterThan(0));
      expect(scale.max, lessThan(300));
      expect(scale.ticks, isNotEmpty);
      expect(scale.ticks.every((tick) => tick.isFinite), isTrue);
    });

    test('formats fractional values with useful decimal precision', () {
      final scale = ChartScale.fromValues([0.18, 0.19, 0.21], unit: 's');
      expect(scale.formatTick(180), isNot('0'));
    });

    test('converts explicit percent axes while preserving display bounds', () {
      final scale = ChartScale.fromValues(
        [0.25, 0.5, 0.75],
        percent: true,
        fixedMin: 0,
        fixedMax: 100,
        mode: ChartScaleMode.fixed,
      );

      expect(scale.scaleValue(0.75), 75);
      expect(scale.min, 0);
      expect(scale.max, 100);
      expect(scale.unit, '%');
    });

    test('supports negative values and non-zero auto domains', () {
      final scale = ChartScale.fromValues([-12.5, -10.0, -8.5]);
      expect(scale.min, lessThan(-12.5));
      expect(scale.max, greaterThan(-8.5));
      expect(scale.ticks.every((tick) => tick.isFinite), isTrue);
    });

    test('zero-based mode includes zero for count metrics', () {
      final scale = ChartScale.fromValues(
        [12, 20, 30],
        mode: ChartScaleMode.zeroBased,
      );
      expect(scale.min, 0);
      expect(scale.max, 30);
    });

    test('uses compact suffixes for large values', () {
      final scale = ChartScale.fromValues([120000, 150000]);
      expect(scale.scaleValue(150000), 150);
      expect(scale.unit, 'k');
    });

    test('ignores non-finite samples without materializing a filtered list', () {
      final scale = ChartScale.fromValues([
        double.nan,
        0.18,
        double.infinity,
        0.21,
      ], unit: 's');

      expect(scale.scaleValue(0.18), 180);
      expect(scale.scaleValue(0.21), 210);
      expect(scale.min, lessThan(180));
      expect(scale.max, greaterThan(210));
    });

    test('handles empty and constant series safely', () {
      final empty = ChartScale.fromValues([]);
      final constant = ChartScale.fromValues([0.18, 0.18], unit: 's');
      expect(empty.max, greaterThan(empty.min));
      expect(constant.max, greaterThan(constant.min));
      expect(constant.ticks, isNotEmpty);
    });

    test('fixed domain honors configured minimum and maximum', () {
      final scale = ChartScale.fromValues(
        [15, 25, 35],
        mode: ChartScaleMode.fixed,
        fixedMin: 0,
        fixedMax: 50,
      );
      expect(scale.min, 0);
      expect(scale.max, 50);
    });
  });
}
