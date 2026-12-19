import 'dart:math' as math;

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
  final double min;
  final double max;
  final double factor;
  final double offset;
  final String? unit;
  final int tickCount;

  const ChartScale._({
    required this.min,
    required this.max,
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
    final safeCount = tickCount.clamp(2, 10).toInt();
    var rawMin = double.infinity;
    var rawMax = double.negativeInfinity;

    // Aggregate in one pass instead of materializing a second list of every
    // visible point. This keeps axis calculation allocation-light for large
    // monitoring series while retaining support for lazy iterables.
    for (final value in values) {
      final candidate = value.toDouble();
      if (!candidate.isFinite) continue;
      if (candidate < rawMin) rawMin = candidate;
      if (candidate > rawMax) rawMax = candidate;
    }

    if (!rawMin.isFinite || !rawMax.isFinite) {
      return ChartScale._(
        min: 0,
        max: 1,
        factor: 1,
        offset: 0,
        unit: unit,
        tickCount: safeCount,
      );
    }
    var factor = 1.0;
    var displayUnit = unit;
    final magnitude = math.max(rawMin.abs(), rawMax.abs());

    if (percent) {
      factor = 100;
      displayUnit = '%';
    } else if (unit?.trim().toLowerCase() == 's' &&
        magnitude > 0 && magnitude < 1) {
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

    return ChartScale._(
      min: lo,
      max: hi,
      factor: factor,
      offset: 0,
      unit: displayUnit,
      tickCount: safeCount,
    );
  }

  double scaleValue(num raw) => raw.toDouble() * factor + offset;
  double get step => _niceStep((max - min) / (tickCount - 1));

  List<double> get ticks {
    final interval = step;
    if (!interval.isFinite || interval <= 0) return [min, max];
    final first = (min / interval).ceil() * interval;
    final result = <double>[];
    for (
      var value = first;
      value <= max + interval * 1e-9 && result.length < 20;
      value += interval
    ) {
      result.add(value.abs() < interval * 1e-10 ? 0 : value);
    }
    if (result.isEmpty) return [min, max];
    return result;
  }

  String formatTick(double value) {
    if (!value.isFinite) return '';
    final decimals = step >= 1 ? 0 : step >= 0.1 ? 1 : step >= 0.01 ? 2 : 3;
    final fixed = value.toStringAsFixed(decimals);
    return fixed
        .replaceFirst(RegExp(r'\.0+
  }

  static double _niceStep(double rough) {
    if (!rough.isFinite || rough <= 0) return 1;
    final exponent = (math.log(rough) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    final normalized = rough / magnitude;
    final nice = normalized <= 1
        ? 1
        : normalized <= 2
        ? 2
        : normalized <= 5
        ? 5
        : 10;
    return nice * magnitude;
  }

  static String? _appendUnit(String? unit, String suffix) =>
      unit == null || unit.isEmpty ? suffix : '$unit·$suffix';
}
), '')
        .replaceFirst(RegExp(r'(\.\d*?)0+
  }

  static double _niceStep(double rough) {
    if (!rough.isFinite || rough <= 0) return 1;
    final exponent = (math.log(rough) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    final normalized = rough / magnitude;
    final nice = normalized <= 1 ? 1 : normalized <= 2 ? 2 : normalized <= 5 ? 5 : 10;
    return nice * magnitude;
  }

  static String? _appendUnit(String? unit, String suffix) =>
      unit == null || unit.isEmpty ? suffix : '$unit·$suffix';
}
), r'$1');
  }

  static double _niceStep(double rough) {
    if (!rough.isFinite || rough <= 0) return 1;
    final exponent = (math.log(rough) / math.ln10).floor();
    final magnitude = math.pow(10, exponent).toDouble();
    final normalized = rough / magnitude;
    final nice = normalized <= 1 ? 1 : normalized <= 2 ? 2 : normalized <= 5 ? 5 : 10;
    return nice * magnitude;
  }

  static String? _appendUnit(String? unit, String suffix) =>
      unit == null || unit.isEmpty ? suffix : '$unit·$suffix';
}
