import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_tooltip_card.dart';
import 'package:tenun_core/core/tooltip.dart';

void main() {
  testWidgets('shared tooltip renders title and series values', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CartesianTooltipCard(
            config: ChartTooltip(
              backgroundColor: '#202020',
              textColor: '#ffffff',
              fontSize: 14,
            ),
            title: 'January',
            items: const [
              CartesianTooltipItem(
                name: 'Revenue',
                value: '125.50',
                color: Colors.blue,
              ),
              CartesianTooltipItem(
                name: 'Expenses',
                value: '80.25',
                color: Colors.red,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('January'), findsOneWidget);
    expect(find.text('Revenue: 125.50'), findsOneWidget);
    expect(find.text('Expenses: 80.25'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
