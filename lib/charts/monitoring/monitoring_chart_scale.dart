/// Unit-aware numeric scaling for monitoring chart axes and values.
class MonitoringChartScale {
  final double multiplier;
  final String? displayUnit;

  const MonitoringChartScale({
    required this.multiplier,
    required this.displayUnit,
  });

  factory MonitoringChartScale.resolve({
    required String? unit,
    required Iterable<double> values,
  }) {
    final finite = values.where((value) => value.isFinite).toList();
    final maxAbs = finite.isEmpty
        ? 0.0
        : finite.map((value) => value.abs()).reduce(
            (a, b) => a > b ? a : b,
          );
    final normalized = unit?.trim().toLowerCase();

    if ((normalized == 's' ||
            normalized == 'sec' ||
            normalized == 'second' ||
            normalized == 'seconds') &&
        maxAbs < 1000000) {
      return const MonitoringChartScale(
        multiplier: 1000,
        displayUnit: 'ms',
      );
    }

    if ((unit == '%' ||
            normalized == 'percent' ||
            normalized == 'percentage') &&
        finite.isNotEmpty &&
        finite.every((value) => value >= 0 && value <= 1)) {
      return const MonitoringChartScale(
        multiplier: 100,
        displayUnit: '%',
      );
    }

    if (maxAbs >= 1000000000) {
      return MonitoringChartScale(
        multiplier: 1 / 1000000000,
        displayUnit: _prefixedUnit(unit, 'B'),
      );
    }
    if (maxAbs >= 1000000) {
      return MonitoringChartScale(
        multiplier: 1 / 1000000,
        displayUnit: _prefixedUnit(unit, 'M'),
      );
    }
    if (maxAbs >= 1000) {
      return MonitoringChartScale(
        multiplier: 1 / 1000,
        displayUnit: _prefixedUnit(unit, 'k'),
      );
    }

    return MonitoringChartScale(multiplier: 1, displayUnit: unit);
  }

  static String? _prefixedUnit(String? unit, String prefix) {
    final value = unit?.trim();
    if (value == null || value.isEmpty) return prefix;
    return '$prefix $value';
  }

  double scale(double value) => value * multiplier;

  ({double min, double max}) range(Iterable<double> values) {
    final finite = values.where((value) => value.isFinite).toList();
    if (finite.isEmpty) return (min: 0, max: 1);

    var minValue = finite.reduce((a, b) => a < b ? a : b);
    var maxValue = finite.reduce((a, b) => a > b ? a : b);

    if (minValue == maxValue) {
      final padding = minValue == 0 ? 1.0 : minValue.abs() * 0.1;
      minValue -= padding;
      maxValue += padding;
    } else {
      final padding = (maxValue - minValue) * 0.1;
      minValue -= padding;
      maxValue += padding;
    }

    return (min: scale(minValue), max: scale(maxValue));
  }
}
