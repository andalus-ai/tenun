// Opt-in diagnostic benchmark for chart widget construction and frame pumping.
//
// Run with:
// flutter test test/chart_rendering_benchmark_test.dart --dart-define=TENUN_RUN_RENDER_BENCHMARKS=true
//
// These timings are comparative diagnostics from the Flutter test environment.
// Use a profile-mode device run for frame-budget, raster, and allocation claims.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/tenun.dart';

const _runBenchmarks = bool.fromEnvironment('TENUN_RUN_RENDER_BENCHMARKS');

void main() {
  testWidgets(
    'reports static and animated Bar, Line, and Area rendering timings',
    (tester) async {
      final reports = <_RenderBenchmarkReport>[];

      for (final pointCount in const [1000, 10000, 50000]) {
        for (final kind in _ChartKind.values) {
          for (final animated in [false, true]) {
            final config = _buildConfig(kind, pointCount);
            final preset = _animationPreset(kind, animated);
            final chart = _buildChart(kind, config, preset);

            final buildWatch = Stopwatch()..start();
            await tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: SizedBox(
                    width: 900,
                    height: 480,
                    child: chart,
                  ),
                ),
              ),
            );
            buildWatch.stop();

            final frameWatch = Stopwatch()..start();
            for (var frame = 0; frame < 6; frame++) {
              await tester.pump(const Duration(milliseconds: 16));
            }
            frameWatch.stop();

            reports.add(
              _RenderBenchmarkReport(
                chart: kind.name,
                points: pointCount,
                mode: animated ? 'animated' : 'static',
                initialBuild: buildWatch.elapsed,
                sixFramePump: frameWatch.elapsed,
              ),
            );
            expect(find.byType(CustomPaint), findsWidgets);
          }
        }
      }

      for (final report in reports) {
        debugPrint(report.toLogLine());
      }
    },
    skip: !_runBenchmarks,
  );
}

enum _ChartKind { bar, line, area }

ChartAnimationPreset _animationPreset(_ChartKind kind, bool animated) {
  if (!animated) return ChartAnimationPreset.none;
  return switch (kind) {
    _ChartKind.bar => ChartAnimationPreset.grow,
    _ => ChartAnimationPreset.draw,
  };
}

dynamic _buildConfig(_ChartKind kind, int pointCount) {
  final values = List<double>.generate(
    pointCount,
    (index) => 10 + ((index * 37) % 900) / 10,
    growable: false,
  );
  final series = [
    Series.fromJson({
      'name': 'Benchmark',
      'data': values,
    }),
  ];

  return switch (kind) {
    _ChartKind.bar => BarChartConfig(series: series),
    _ChartKind.line => LineChartConfig(series: series, showDots: false),
    _ChartKind.area => AreaChartConfig(series: series, showDots: false),
  };
}

Widget _buildChart(
  _ChartKind kind,
  dynamic config,
  ChartAnimationPreset preset,
) {
  return switch (kind) {
    _ChartKind.bar => BarChartWidget(
      config: config as BarChartConfig,
      animationPreset: preset,
    ),
    _ChartKind.line => LineChartWidget(
      config: config as LineChartConfig,
      animationPreset: preset,
    ),
    _ChartKind.area => AreaChartWidget(
      config: config as AreaChartConfig,
      animationPreset: preset,
    ),
  };
}

class _RenderBenchmarkReport {
  final String chart;
  final int points;
  final String mode;
  final Duration initialBuild;
  final Duration sixFramePump;

  const _RenderBenchmarkReport({
    required this.chart,
    required this.points,
    required this.mode,
    required this.initialBuild,
    required this.sixFramePump,
  });

  String toLogLine() =>
      'Tenun render benchmark: chart=$chart points=$points mode=$mode '
      'initialBuildMs=${initialBuild.inMicroseconds / 1000} '
      'sixFramePumpMs=${sixFramePump.inMicroseconds / 1000}';
}
