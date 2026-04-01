import 'package:flutter/material.dart';
import '../models/bus_arrival.dart';
import '../models/favourite.dart';
import 'arrival_time_text.dart';

class FavouriteTile extends StatelessWidget {
  final Favourite favourite;
  final BusArrival? arrival;
  final VoidCallback onTap;

  const FavouriteTile({
    super.key,
    required this.favourite,
    this.arrival,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            favourite.serviceNo,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        title: Text(favourite.stopDescription),
        subtitle: arrival?.nextBus != null
            ? Text(
                '${arrival!.nextBus!.typeShort} · ${arrival!.nextBus!.loadDescription}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              )
            : null,
        trailing: arrival != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ArrivalTimeText(arrival: arrival?.nextBus),
                  if (arrival?.nextBus2 != null) ...[
                    Text(', ', style: TextStyle(color: Colors.grey[400])),
                    ArrivalTimeText(arrival: arrival?.nextBus2),
                  ],
                  if (arrival?.nextBus3 != null) ...[
                    Text(', ', style: TextStyle(color: Colors.grey[400])),
                    ArrivalTimeText(arrival: arrival?.nextBus3),
                  ],
                ],
              )
            : const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
      ),
    );
  }
}
