// Apache/free-tier registration bundle facade.
//
// Pro chart registrations are owned by `package:tenun_pro`. This file keeps
// the historical `allChartsBundle` and common registration names available for
// basic/core consumers, but maps them only to the Apache core chart family.

import 'package:tenun_core/core/chart_registry.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/registry/registry_tools_core.dart';
import 'bundle_cartesian.dart';
import 'bundle_core.dart' as core;
import 'bundle_pie.dart';

/// Basic/core bar chart registration.
final barRegistration = core.coreBarRegistration;

/// Basic/core line chart registration.
final lineRegistration = core.coreLineRegistration;

/// Basic/core area chart registration.
final areaRegistration = core.coreAreaRegistration;

/// Basic/core pie chart registration.
final pieRegistration = core.corePieRegistration;

/// Basic/core donut chart registration.
final donutRegistration = core.coreDonutRegistration;

/// Basic/core scatter chart registration.
final scatterRegistration = core.coreScatterRegistration;

/// All chart registrations available from the Apache/free-tier package.
final allChartsBundle = RegistrationBundle(
  name: 'all_core',
  description: 'All Apache/free-tier chart types',
  registrations: core.coreChartsBundle.registrations,
);

/// Shape-based bundles for chart data shapes implemented by this package.
///
/// Shapes that have no Apache/core registrations are intentionally omitted;
/// commercial chart families are registered by `tenun_pro` and must not
/// appear as empty bundles in the core package.
Map<ChartSeriesDataShape, RegistrationBundle> buildShapeBundles() {
  RegistrationBundle make(
    ChartSeriesDataShape shape,
    String name,
    String description,
    Set<ChartType> allowed,
  ) {
    final registrations = allChartsBundle.registrations
        .where((registration) => allowed.contains(registration.type))
        .toList(growable: false);

    return RegistrationBundle(
      name: name,
      description: '$description (${shape.name})',
      registrations: registrations,
    );
  }

  return {
    ChartSeriesDataShape.cartesian: make(
      ChartSeriesDataShape.cartesian,
      'shape_cartesian',
      'Core charts for category/time/value series',
      cartesianTypes,
    ),
    ChartSeriesDataShape.pieLike: make(
      ChartSeriesDataShape.pieLike,
      'shape_pie',
      'Core charts for label/value slices',
      pieLikeTypes,
    ),
  };
}
