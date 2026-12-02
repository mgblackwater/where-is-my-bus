import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/arrival_trust.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/widgets/arrival_time_text.dart';

ArrivalInfo _info(Duration inTime, {String feature = ''}) => ArrivalInfo(
  estimatedArrival: DateTime.now().add(inTime),
  load: 'SEA',
  feature: feature,
  type: 'SD',
  monitored: true,
  lat: 1.3,
  lng: 103.8,
);

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets(
    'scheduled time shows "sched" and has semantics label containing "scheduled"',
    (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        ArrivalTimeText(
          arrival: _info(const Duration(minutes: 7, seconds: 30)),
          trust: ArrivalTrust.scheduled,
        ),
      );

      expect(find.textContaining('sched'), findsOneWidget);
      expect(find.byIcon(Icons.schedule), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('scheduled')), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets('live time has no "sched"', (tester) async {
    await _pump(
      tester,
      ArrivalTimeText(arrival: _info(const Duration(minutes: 7, seconds: 30))),
    );
    expect(find.text('7 min'), findsOneWidget);
    expect(find.textContaining('sched'), findsNothing);
  });

  testWidgets('stuck first bus shows "Arr?"', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      ArrivalTimeText(
        arrival: _info(const Duration(seconds: 20)),
        trust: ArrivalTrust.stuck,
      ),
    );
    expect(find.text('Arr?'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('may be delayed')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('wheelchair icon shown for WAB', (tester) async {
    await _pump(
      tester,
      ArrivalTimeText(
        arrival: _info(const Duration(minutes: 3, seconds: 30), feature: 'WAB'),
      ),
    );
    expect(find.byIcon(Icons.accessible), findsOneWidget);

    await _pump(
      tester,
      ArrivalTimeText(arrival: _info(const Duration(minutes: 3, seconds: 30))),
    );
    expect(find.byIcon(Icons.accessible), findsNothing);
  });

  testWidgets('stale time is greyed', (tester) async {
    await _pump(
      tester,
      ArrivalTimeText(
        arrival: _info(const Duration(minutes: 3, seconds: 30)),
        stale: true,
      ),
    );
    final text = tester.widget<Text>(find.text('3 min'));
    expect(text.style!.color, Colors.grey);
  });
}
