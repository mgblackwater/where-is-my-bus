import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';

class ArrivalTimeText extends StatelessWidget {
  final ArrivalInfo? arrival;

  const ArrivalTimeText({super.key, required this.arrival});

  @override
  Widget build(BuildContext context) {
    if (arrival == null) {
      return const Text('-', style: TextStyle(color: Colors.grey));
    }

    final mins = arrival!.minutesAway;
    final color = mins <= 0
        ? Colors.green
        : mins <= 5
            ? Colors.green
            : mins <= 10
                ? Colors.orange
                : Colors.black87;

    return Text(
      arrival!.displayText,
      style: TextStyle(
        color: color,
        fontWeight: mins <= 5 ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}
