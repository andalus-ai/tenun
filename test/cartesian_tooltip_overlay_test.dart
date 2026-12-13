import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_tooltip_overlay.dart';

void main() {
  testWidgets('positions measured tooltip inside viewport edges', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: Overlay(
              initialEntries: [OverlayEntry(builder: _buildTooltip)],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final positioned = tester
        .widgetList<Positioned>(find.byType(Positioned))
        .last;
    expect(positioned.left, 192);
    expect(positioned.top, 132);
  });

  testWidgets('limits tooltip width to a narrow overlay viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            height: 100,
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (context) => Positioned.fill(
                    child: CartesianTooltipOverlay(
                      anchor: const Offset(95, 95),
                      child: const SizedBox(
                        key: ValueKey('tooltip-content'),
                        width: 180,
                        height: 40,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.getSize(find.byKey(const ValueKey('tooltip-content'))).width,
      lessThanOrEqualTo(84),
    );
  });

  testWidgets('repositions on anchor updates without replacing tooltip', (
    tester,
  ) async {
    final anchor = ValueNotifier<Offset>(const Offset(10, 10));
    final entry = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: ValueListenableBuilder<Offset>(
          valueListenable: anchor,
          child: const SizedBox(width: 40, height: 20),
          builder: (context, value, child) => CartesianTooltipOverlay(
            anchor: value,
            child: child!,
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            height: 200,
            child: Overlay(initialEntries: [entry]),
          ),
        ),
      ),
    );
    await tester.pump();

    var positioned = tester
        .widgetList<Positioned>(find.byType(Positioned))
        .last;
    expect(positioned.left, 18);
    expect(positioned.top, 18);

    anchor.value = const Offset(280, 180);
    await tester.pump();

    positioned = tester
        .widgetList<Positioned>(find.byType(Positioned))
        .last;
    expect(positioned.left, 252);
    expect(positioned.top, 152);

    anchor.dispose();
  });
}

Widget _buildTooltip(BuildContext context) {
  return Positioned.fill(
    child: CartesianTooltipOverlay(
      anchor: const Offset(280, 180),
      child: const SizedBox(width: 80, height: 40),
    ),
  );
}
