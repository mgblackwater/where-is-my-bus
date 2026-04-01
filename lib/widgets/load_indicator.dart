import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';

class LoadIndicator extends StatelessWidget {
  final ArrivalInfo arrival;

  const LoadIndicator({super.key, required this.arrival});

  @override
  Widget build(BuildContext context) {
    return Text(
      '${arrival.typeShort} · ${arrival.loadDescription}',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
    );
  }
}
