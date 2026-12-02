import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';

class LoadIndicator extends StatelessWidget {
  final ArrivalInfo arrival;

  const LoadIndicator({super.key, required this.arrival});

  IconData get _busTypeIcon {
    switch (arrival.type) {
      case 'DD':
        return Icons.directions_bus;
      case 'BD':
        return Icons.airport_shuttle;
      default:
        return Icons.directions_bus_filled;
    }
  }

  String get _busTypeLabel {
    switch (arrival.type) {
      case 'SD':
        return 'Single deck';
      case 'DD':
        return 'Double deck';
      case 'BD':
        return 'Bendy';
      default:
        return arrival.type;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_busTypeIcon, size: 14, color: Colors.grey[500]),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '$_busTypeLabel · ${arrival.loadDescription}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
          ),
        ),
      ],
    );
  }
}
