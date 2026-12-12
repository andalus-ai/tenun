/// Public exports for the Apache-tier bar chart family.
///
/// Import this library when an application wants only bar chart APIs:
///
/// ```dart
/// import 'package:tenun/charts/bar/bar.dart';
/// ```
///
/// The configuration-driven chart and lightweight dashboard widgets remain
/// separate public APIs. They share the package's chart contracts, but are
/// not interchangeable renderers.
export 'bar_chart.dart';
export 'bar_config.dart';
export 'bar_series.dart';
export 'multi_bar.dart';
export 'simple_bar_chart.dart';
export 'simple_stacked_bar_chart.dart';
export 'stacked_bar_chart.dart';
