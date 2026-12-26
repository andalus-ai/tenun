import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/bar/bar_chart.dart';
import 'package:tenun/charts/bar/bar_config.dart';
import 'package:tenun/charts/area/area_chart.dart';
import 'package:tenun/charts/area/area_chart_config.dart';
import 'package:tenun/charts/line/line_chart.dart';
import 'package:tenun/charts/line/line_config.dart';
import 'package:tenun_core/core/chart_animation_system.dart';

void main() {
  testWidgets('bar chart defaults to the static path', (tester) async {
    final config = BarChartConfig(series: []);
    final chart = BarChartWidget(config: config);

    expect(chart.animationPreset.type, ChartAnimationType.none);

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: BarChartWidget(config: config),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
  });

  testWidgets('bar chart respects platform reduced motion', (tester) async {
    final config = BarChartConfig(series: []);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SizedBox(
            width: 320,
            height: 240,
            child: BarChartWidget(
              config: config,
              animationPreset: ChartAnimationPreset.grow,
            ),
          ),
        ),
      ),
    );
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<BarChartPainter>()
        .first;
    expect(painter.repaintAnimation, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('line chart respects platform reduced motion', (tester) async {
    final config = LineChartConfig(series: []);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SizedBox(
            width: 320,
            height: 240,
            child: LineChartWidget(
              config: config,
              animationPreset: ChartAnimationPreset.draw,
            ),
          ),
        ),
      ),
    );
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<LineChartPainter>()
        .first;
    expect(painter.repaintAnimation, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('bar chart pauses and resumes when TickerMode changes', (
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

  testWidgets('bar chart animation is opt-in and painter driven', (
    tester,
  ) async {
    final config = BarChartConfig(series: []);
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: BarChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.grow,
          ),
        ),
      ),
    );

    final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
    final painter = paints
        .map((paint) => paint.painter)
        .whereType<BarChartPainter>()
        .first;
    expect(painter.repaintAnimation, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('line chart defaults to static and supports opt-in repaint', (
    tester,
  ) async {
    final config = LineChartConfig(series: []);
    final chart = LineChartWidget(config: config);
    expect(chart.animationPreset.type, ChartAnimationType.none);

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: LineChartWidget(
            config: config,
            animationPreset: ChartAnimationPreset.draw,
          ),
        ),
      ),
    );

    final paints = tester.widgetList<CustomPaint>(find.byType(CustomPaint));
    final painter = paints
        .map((paint) => paint.painter)
        .whereType<LineChartPainter>()
        .first;
    expect(painter.repaintAnimation, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bar and line animations pause while host visibility is false', (
    tester,
  ) async {
    final visibility = ValueNotifier<bool>(false);
    final barConfig = BarChartConfig(series: []);
    final lineConfig = LineChartConfig(series: []);

    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            SizedBox(
              width: 320,
              height: 180,
              child: BarChartWidget(
                config: barConfig,
                animationPreset: ChartAnimationPreset.grow,
                visibilityListenable: visibility,
              ),
            ),
            SizedBox(
              width: 320,
              height: 180,
              child: LineChartWidget(
                config: lineConfig,
                animationPreset: ChartAnimationPreset.draw,
                visibilityListenable: visibility,
              ),
            ),
          ],
        ),
      ),
    );

    BarChartPainter barPainter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<BarChartPainter>()
        .first;
    LineChartPainter linePainter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<LineChartPainter>()
        .first;

    final barProgress = barPainter().repaintAnimation!.value;
    final lineProgress = linePainter().repaintAnimation!.value;
    await tester.pump(const Duration(milliseconds: 250));
    expect(barPainter().repaintAnimation!.value, barProgress);
    expect(linePainter().repaintAnimation!.value, lineProgress);

    visibility.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(barPainter().repaintAnimation!.value, greaterThan(barProgress));
    expect(linePainter().repaintAnimation!.value, greaterThan(lineProgress));

    visibility.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('visibility cannot resume while TickerMode remains disabled', (
    tester,
  ) async {
    final visibility = ValueNotifier<bool>(false);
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
            visibilityListenable: visibility,
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildChart(false));
    BarChartPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<BarChartPainter>()
        .first;

    final initial = painter().repaintAnimation!.value;
    visibility.value = true;
    await tester.pump(const Duration(milliseconds: 250));
    expect(painter().repaintAnimation!.value, initial);

    await tester.pumpWidget(buildChart(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter().repaintAnimation!.value, greaterThan(initial));

    visibility.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('area chart accepts an optional visibility signal', (
    tester,
  ) async {
    final visibility = ValueNotifier<bool>(false);
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 320,
          height: 240,
          child: AreaChartWidget(
            config: AreaChartConfig(series: []),
            animationPreset: ChartAnimationPreset.grow,
            visibilityListenable: visibility,
          ),
        ),
      ),
    );
    visibility.value = true;
    // The first frame establishes the resumed ticker's start timestamp.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    visibility.dispose();
  });
}
