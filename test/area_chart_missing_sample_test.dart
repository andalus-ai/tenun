import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tenun/charts/area/area_chart.dart';
import 'package:tenun/charts/area/area_chart_config.dart';
import 'package:tenun_core/core/chart_type.dart';
import 'package:tenun_core/core/series.dart';

void main() {
  testWidgets('area chart accepts gaps without coercing them to zero', (
    tester,
  ) async {
    final config = AreaChartConfig(
      series: [
        Series(
          type: ChartType.area,
          name: 'Latency',
          data: [0, null, 'invalid', double.nan, 0.18],
        ),
      ],
      showDots: true,
      gradientArea: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 280,
            child: AreaChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsOneWidget);
  });

  testWidgets('area chart handles an entirely missing series', (tester) async {
    final config = AreaChartConfig(
      series: [
        Series(type: ChartType.area, data: [null, 'bad', double.infinity]),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 280,
            child: AreaChartWidget(config: config),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
