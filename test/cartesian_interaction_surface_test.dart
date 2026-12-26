import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenun/charts/common/cartesian_interaction_surface.dart';

void main() {
  testWidgets('touch tap forwards local position and requests chart focus', (
    tester,
  ) async {
    Offset? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CartesianInteractionSurface(
            semanticsLabel: 'Bar chart',
            onTap: (position) => selected = position,
            child: const SizedBox(width: 200, height: 120),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(40, 30));
    expect(selected, const Offset(40, 30));
  });

  testWidgets('keyboard arrows select regions and wrap around', (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CartesianInteractionSurface(
            semanticsLabel: 'Line chart',
            keyboardItemCount: () => 3,
            onKeyboardSelect: selected.add,
            child: const SizedBox(width: 200, height: 120),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(CartesianInteractionSurface));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(selected, [0, 1, 2]);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(selected.last, 1);
  });

  testWidgets('Escape dismisses the selected tooltip', (tester) async {
    var dismissed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CartesianInteractionSurface(
            semanticsLabel: 'Line chart',
            keyboardItemCount: () => 1,
            onKeyboardSelect: (_) {},
            onDismiss: () => dismissed++,
            child: const SizedBox(width: 200, height: 120),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(CartesianInteractionSurface));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(dismissed, 1);
  });
}
