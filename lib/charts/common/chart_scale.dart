import 'dart:math' as math;

import 'package:tenun_core/core/chart_numeric_scale.dart';

/// Controls how a numeric Y axis chooses its visible domain.
enum ChartScaleMode {
  /// Fit the visible data with a small margin. Does not force zero.
  auto,

  /// Include zero in the domain. Useful for counts and magnitude comparisons.
  zeroBased,

  /// Respect explicit minimum and maximum values.
  fixed,
}

/// A presentation transform for a numeric chart axis.
///
/// Raw data is never mutated. Use [scaleValue] only for coordinate mapping
/// and [formatTick] only for labels; tooltips and callbacks should retain raw
/// values. Unit conversion is deliberately conservative: seconds are changed
/// to milliseconds only when the axis label explicitly says "s" and the
/// values are small. Fractions become percentages only with percent mode.
class ChartScale {
  final ChartNumericScale numericScale;
  final double factor;
  final double offset;
  final String? unit;
  final int tickCount;

  const ChartScale._({
    required this.numericScale,
    required this.factor,
    required this.offset,
    required this.unit,
    required this.tickCount,
  });

  factory ChartScale.fromValues(
    Iterable<num> values, {
    String? unit,
    ChartScaleMode mode = ChartScaleMode.auto,
    double? fixedMin,
    double? fixedMax,
    int tickCount = 5,
    bool percent = false,
  }) {
    final finite = values
        .map((v) => v.toDouble())
        .where((v) => v.isFinite)
        .toList();
    final safeCount = tickCount.clamp(2, 10).toInt();
    if (finite.isEmpty) {
      return ChartScale._(
        numericScale: ChartNumericScale.resolve(
          dataMin: 0,
          dataMax: 1,
          min: 0,
          max: 1,
          tickCount: safeCount,
        ),
        factor: 1,
        offset: 0,
        unit: unit,
        tickCount: safeCount,
      );
    }

    final rawMin = finite.reduce(math.min);
    final rawMax = finite.reduce(math.max);
    var factor = 1.0;
    var displayUnit = unit;
    final magnitude = math.max(rawMin.abs(), rawMax.abs());

    if (percent) {
      factor = 100;
      displayUnit = '%';
    } else if (unit?.trim().toLowerCase() == 's' &&
        magnitude > 0 &&
        magnitude < 1) {
      factor = 1000;
      displayUnit = 'ms';
    } else if (magnitude >= 1e9) {
      factor = 1e-9;
      displayUnit = _appendUnit(unit, 'B');
    } else if (magnitude >= 1e6) {
      factor = 1e-6;
      displayUnit = _appendUnit(unit, 'M');
    } else if (magnitude >= 1e3) {
      factor = 1e-3;
      displayUnit = _appendUnit(unit, 'k');
    }

    final scaledMin = rawMin * factor;
    final scaledMax = rawMax * factor;
    var lo = fixedMin == null
        ? scaledMin
        : (percent ? fixedMin : fixedMin * factor);
    var hi = fixedMax == null
        ? scaledMax
        : (percent ? fixedMax : fixedMax * factor);

    if (mode == ChartScaleMode.zeroBased) {
      lo = math.min(0, lo);
      hi = math.max(0, hi);
    } else if (mode == ChartScaleMode.auto) {
      final span = hi - lo;
      if (span.abs() < 1e-12) {
        final padding = math.max(1, hi.abs() * 0.05);
        lo -= padding;
        hi += padding;
      } else {
        final padding = span.abs() * 0.08;
        lo -= padding;
        hi += padding;
      }
    }

    if (fixedMin != null && mode == ChartScaleMode.fixed) {
      lo = percent ? fixedMin : fixedMin * factor;
    }
    if (fixedMax != null && mode == ChartScaleMode.fixed) {
      hi = percent ? fixedMax : fixedMax * factor;
    }
    if (!lo.isFinite || !hi.isFinite || hi <= lo) {
      final center = lo.isFinite ? lo : 0.0;
      lo = center - 1;
      hi = center + 1;
    }

    final numericScale = ChartNumericScale.resolve(
      dataMin: lo,
      dataMax: hi,
      min: lo,
      max: hi,
      tickCount: safeCount,
    );

    return ChartScale._(
      numericScale: numericScale,
      factor: factor,
      offset: 0,
      unit: displayUnit,
      tickCount: safeCount,
    );
  }

  double get min => numericScale.min;
  double get max => numericScale.max;
  double scaleValue(num raw) => raw.toDouble() * factor + offset;
  double get step => numericScale.interval;
  List<double> get ticks => numericScale.ticks;

  String formatTick(double value) {
    if (!value.isFinite) return '';
    final decimals = step >= 1
        ? 0
        : step >= 0.1
        ? 1
        : step >= 0.01
        ? 2
        : 3;
    final fixed = value.toStringAsFixed(decimals);
    return fixed
        .replaceFirst(RegExp(r'\.0+$'), '')
        .replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1');
  }

  static String? _appendUnit(String? unit, String suffix) =>
      unit == null || unit.isEmpty ? suffix : '$unit·$suffix';
}
