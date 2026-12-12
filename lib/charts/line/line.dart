/// Public exports for the Apache-tier line chart family.
///
/// Import this library when an application wants only line and trend APIs:
///
/// ```dart
/// import 'package:tenun/charts/line/line.dart';
/// ```
///
/// The configuration-driven chart and lightweight dashboard widgets remain
/// separate public APIs. They share the package's chart contracts, but are
/// not interchangeable renderers.
export 'line_chart.dart';
export 'line_config.dart';
export 'line_series.dart';
export 'simple_line_chart.dart';
export 'simple_sparkline_chart.dart';
export 'simple_step_chart.dart';
