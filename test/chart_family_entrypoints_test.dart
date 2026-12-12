import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/bar/bar.dart' as bar;
import 'package:tenun/charts/line/line.dart' as line;

void main() {
  test('bar family entrypoint exposes lightweight and configured APIs', () {
    expect(const bar.SimpleBarChart(data: []), isA<bar.SimpleBarChart>());
    expect(bar.BarChartConfig, isNotNull);
    expect(bar.BarChartWidget, isNotNull);
  });

  test('line family entrypoint exposes lightweight and configured APIs', () {
    expect(
      const line.SimpleLineChart(series: []),
      isA<line.SimpleLineChart>(),
    );
    expect(line.LineChartConfig, isNotNull);
    expect(line.LineChartWidget, isNotNull);
  });
}
