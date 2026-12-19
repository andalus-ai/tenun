import '../line/chart_scale.dart';

/// Monitoring-specific adapter over Tenun's shared numeric axis scale.
///
/// This keeps monitoring charts and ordinary Line/Area charts consistent:
/// they use the same unit conversion, padded domain, and tick calculation.
class MonitoringChartScale {
  final ChartScale axis;

  const MonitoringChartScale._(this.axis);

  String? get displayUnit => axis.unit;

  factory MonitoringChartScale.resolve({
    required String? unit,
    required Iterable<double> values,
  }) {
    final normalized = unit?.trim().toLowerCase();
    final canonicalUnit = switch (normalized) {
      'sec' || 'second' || 'seconds' => 's',
      _ => unit,
    };
    final finiteValues = values
        .where((value) => value.isFinite)
        .toList(growable: false);
    final isFractionalPercent =
        (normalized == '%' ||
            normalized == 'percent' ||
            normalized == 'percentage') &&
        finiteValues.isNotEmpty &&
        finiteValues.every((value) => value >= 0 && value <= 1);

    return MonitoringChartScale._(
      ChartScale.fromValues(
        finiteValues,
        unit: canonicalUnit,
        percent: isFractionalPercent,
        mode: ChartScaleMode.auto,
      ),
    );
  }

  double scale(double value) => axis.scaleValue(value);

  ({double min, double max}) range(Iterable<double> values) =>
      (min: axis.min, max: axis.max);
}
