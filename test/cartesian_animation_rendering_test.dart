import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/bar/bar_chart.dart';
import 'package:tenun/charts/bar/bar_config.dart';
import 'package:tenun/charts/common/chart_scale.dart';
import 'package:tenun/charts/line/line_chart.dart';
import 'package:tenun/charts/line/line_config.dart';
import 'package:tenun_core/core/chart_animation_system.dart';

void main() {
  testWidgets('Bar painter repaints from animation without widget rebuilds', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: tester,
      duration: const Duration(milliseconds: 300),
    );
    final painter = _CountingBarPainter(
      config: BarChartConfig(series: const []),
      maxY: 100,
      startIndex: 0,
      endIndex: 0,
      progress: 0,
      repaintAnimation: controller,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomPaint(size: const Size(240, 160), painter: painter),
      ),
    );
    final initialPaints = painter.paintCount;

    controller.forward();
    await tester.pump(const Duration(milliseconds: 100));

    expect(painter.paintCount, greaterThan(initialPaints));
    controller.dispose();
  });

  testWidgets('Line painter repaints from animation listenable', (
    tester,
  ) async {
    final controller = AnimationController(
      vsync: tester,
      duration: const Duration(milliseconds: 300),
    );
    final painter = _CountingLinePainter(
      config: LineChartConfig(series: const []),
      yScale: _lineScale(100),
      startIndex: 0,
      endIndex: 0,
      progress: 0,
      repaintAnimation: controller,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomPaint(size: const Size(240, 160), painter: painter),
      ),
    );
    final initialPaints = painter.paintCount;

    controller.forward();
    await tester.pump(const Duration(milliseconds: 100));

    expect(painter.paintCount, greaterThan(initialPaints));
    controller.dispose();
  });

  testWidgets('Bar chart pauses and resumes when TickerMode changes', (
    tester,
  ) async {
    final config = BarChartConfig(series: []);
    Widget buildChart(bool tickerEnabled) => MaterialApp(
      home: TickerMode(
        enabled: tickerEnabled,
        child: SizedBox(
          width: 320,
          height: 240,
          child: BarChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.grow,
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildChart(false));
    final painter = () => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<BarChartPainter>()
        .first;
    final initial = painter().repaintAnimation!.value;
    await tester.pump(const Duration(milliseconds: 250));
    expect(painter().repaintAnimation!.value, initial);

    await tester.pumpWidget(buildChart(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter().repaintAnimation!.value, greaterThan(initial));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Line chart pauses and resumes when TickerMode changes', (
    tester,
  ) async {
    final config = LineChartConfig(series: const []);
    Widget buildChart(bool tickerEnabled) => MaterialApp(
      home: TickerMode(
        enabled: tickerEnabled,
        child: SizedBox(
          width: 320,
          height: 240,
          child: LineChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.draw,
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildChart(false));
    final painter = () => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<LineChartPainter>()
        .first;
    final initial = painter().repaintAnimation!.value;
    await tester.pump(const Duration(milliseconds: 250));
    expect(painter().repaintAnimation!.value, initial);

    await tester.pumpWidget(buildChart(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter().repaintAnimation!.value, greaterThan(initial));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bar chart supports a ticker-free static preset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: BarChartWidget(
            config: BarChartConfig(series: const []),
            animationPreset: ChartAnimationPreset.none,
          ),
        ),
      ),
    );

    expect(find.byType(BarChartWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Line chart supports a ticker-free static preset', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: LineChartWidget(
            config: LineChartConfig(series: const []),
            animationPreset: ChartAnimationPreset.none,
          ),
        ),
      ),
    );

    expect(find.byType(LineChartWidget), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _CountingBarPainter extends BarChartPainter {
  _CountingBarPainter({
    required super.config,
    required super.maxY,
    required super.startIndex,
    required super.endIndex,
    required super.progress,
    required super.repaintAnimation,
  });

  int paintCount = 0;

  @override
  void paint(Canvas canvas, Size size) {
    paintCount++;
    super.paint(canvas, size);
  }
}

class _CountingLinePainter extends LineChartPainter {
  _CountingLinePainter({
    required super.config,
    required super.yScale,
    required super.startIndex,
    required super.endIndex,
    required super.progress,
    required super.repaintAnimation,
  });

  int paintCount = 0;

  @override
  void paint(Canvas canvas, Size size) {
    paintCount++;
    super.paint(canvas, size);
  }
}

ChartScale _lineScale(double max) => ChartScale.fromValues(
  [0, max],
  mode: ChartScaleMode.fixed,
  fixedMin: 0,
  fixedMax: max,
);
