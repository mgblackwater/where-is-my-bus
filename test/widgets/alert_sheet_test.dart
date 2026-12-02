import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/widgets/alert_sheet.dart';

void main() {
  testWidgets('chips 1/2/3/5/8 with 3 chosen; Start returns the choice', (
    tester,
  ) async {
    int? result = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await AlertSheet.show(
              context,
              serviceNo: '961',
              stopName: 'Bt Batok Int',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    for (final n in [1, 2, 3, 5, 8]) {
      expect(find.widgetWithText(ChoiceChip, '$n min'), findsOneWidget);
    }
    final three = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '3 min'),
    );
    expect(three.selected, isTrue);
    expect(find.textContaining('961'), findsWidgets);

    await tester.tap(find.widgetWithText(ChoiceChip, '5 min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(result, 5);
  });

  testWidgets('dismissing returns null', (tester) async {
    int? result = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await AlertSheet.show(
              context,
              serviceNo: '961',
              stopName: 'Bt Batok Int',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(result, isNull);
  });
}
