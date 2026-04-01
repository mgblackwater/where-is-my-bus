import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';
import 'arrival_time_text.dart';
import 'load_indicator.dart';

class BusArrivalTile extends StatelessWidget {
  final BusArrival arrival;
  final bool isFavourite;
  final VoidCallback onToggleFavourite;

  const BusArrivalTile({
    super.key,
    required this.arrival,
    required this.isFavourite,
    required this.onToggleFavourite,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                arrival.serviceNo,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ArrivalTimeText(arrival: arrival.nextBus),
                      if (arrival.nextBus2 != null) ...[
                        Text(' · ', style: TextStyle(color: Colors.grey[400])),
                        ArrivalTimeText(arrival: arrival.nextBus2),
                      ],
                      if (arrival.nextBus3 != null) ...[
                        Text(' · ', style: TextStyle(color: Colors.grey[400])),
                        ArrivalTimeText(arrival: arrival.nextBus3),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (arrival.nextBus != null)
                    LoadIndicator(arrival: arrival.nextBus!),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                isFavourite ? Icons.favorite : Icons.favorite_border,
                color: isFavourite ? Colors.red : Colors.grey,
              ),
              onPressed: onToggleFavourite,
            ),
          ],
        ),
      ),
    );
  }
}
