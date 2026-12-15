import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:tenun/tenun.dart';

void main() {
  runApp(const TenunProfileBenchmarkApp());
}

class TenunProfileBenchmarkApp extends StatelessWidget {
  const TenunProfileBenchmarkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tenun Profile Benchmark',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const BenchmarkPage(),
    );
  }
}

enum _ChartKind { bar, line, area }

class BenchmarkPage extends StatefulWidget {
  const BenchmarkPage({super.key});

  @override
  State<BenchmarkPage> createState() => _BenchmarkPageState();
}

class _BenchmarkPageState extends State<BenchmarkPage> {
  static const _pointCounts = [1000, 10000, 50000];

  _ChartKind _kind = _ChartKind.line;
  int _pointCount = 10000;
  bool _animated = false;
  int _sample = 0;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_recordFrameTimings);
    debugPrint(
      'TENUN_BENCHMARK_META ${jsonEncode({
        'flutter': 'record with flutter --version',
        'mode': 'profile',
        'device': 'record device model and OS',
        'refreshRateHz': 'record device display refresh rate',
        'viewport': 'record logical width x height and devicePixelRatio',
      })}',
    );
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_recordFrameTimings);
    super.dispose();
  }

  void _recordFrameTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      debugPrint(
        'TENUN_FRAME_TIMING ${jsonEncode({
          'buildMicros': timing.buildDuration.inMicroseconds,
          'rasterMicros': timing.rasterDuration.inMicroseconds,
          'totalMicros': timing.totalSpan.inMicroseconds,
          'vsyncOverheadMicros': timing.vsyncOverhead.inMicroseconds,
        })}',
      );
    }
  }

  ChartAnimationPreset get _preset {
    if (!_animated) return ChartAnimationPreset.none;
    return switch (_kind) {
      _ChartKind.bar => ChartAnimationPreset.grow,
      _ => ChartAnimationPreset.draw,
    };
  }

  Widget _buildChart() {
    final values = List<double>.generate(
      _pointCount,
      (index) => 10 + ((index * 37) % 900) / 10,
      growable: false,
    );
    final series = [
      Series.fromJson({'name': 'Benchmark', 'data': values}),
    ];

    return switch (_kind) {
      _ChartKind.bar => BarChartWidget(
        config: BarChartConfig(series: series),
        animationPreset: _preset,
      ),
      _ChartKind.line => LineChartWidget(
        config: LineChartConfig(series: series, showDots: false),
        animationPreset: _preset,
      ),
      _ChartKind.area => AreaChartWidget(
        config: AreaChartConfig(series: series, showDots: false),
        animationPreset: _preset,
      ),
    };
  }

  void _restartSample() {
    setState(() => _sample++);
    debugPrint(
      'TENUN_SAMPLE_START ${jsonEncode({
        'chart': _kind.name,
        'points': _pointCount,
        'mode': _animated ? 'animated' : 'static',
        'sample': _sample,
      })}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tenun profile benchmark')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<_ChartKind>(
                    value: _kind,
                    items: _ChartKind.values
                        .map(
                          (kind) => DropdownMenuItem(
                            value: kind,
                            child: Text(kind.name.toUpperCase()),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _kind = value);
                    },
                  ),
                  DropdownButton<int>(
                    value: _pointCount,
                    items: _pointCounts
                        .map(
                          (count) => DropdownMenuItem(
                            value: count,
                            child: Text('${count ~/ 1000}k points'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _pointCount = value);
                    },
                  ),
                  FilterChip(
                    label: const Text('Animated (opt-in)'),
                    selected: _animated,
                    onSelected: (value) => setState(() => _animated = value),
                  ),
                  FilledButton(
                    onPressed: _restartSample,
                    child: const Text('Restart sample'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '${_kind.name.toUpperCase()} • $_pointCount points • '
                '${_animated ? 'ANIMATED' : 'STATIC'} • sample $_sample',
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: RepaintBoundary(
                  key: ValueKey(_sample),
                  child: _buildChart(),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Frame timing records are emitted to the debug console. '
                'Run in profile mode on a physical device.',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
