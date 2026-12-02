import 'package:flutter/material.dart';
import '../core/arrival_trust.dart';
import '../models/bus_arrival.dart';
import 'arrival_time_text.dart';
import 'load_indicator.dart';

class BusArrivalTile extends StatelessWidget {
  final BusArrival arrival;
  final bool isFavourite;
  final VoidCallback onToggleFavourite;

  /// Live, scheduled or stuck for each bus; defaults to what LTA says.
  final ArrivalTrust Function(ArrivalInfo info)? trustOf;

  /// Grey the times out: they are older than 90 s.
  final bool stale;

  /// Opens this bus's route (the ⋯ menu). Hidden when null.
  final VoidCallback? onOpenRoute;

  /// 🔔 "Remind me". Hidden when null.
  final VoidCallback? onAlert;

  const BusArrivalTile({
    super.key,
    required this.arrival,
    required this.isFavourite,
    required this.onToggleFavourite,
    this.trustOf,
    this.stale = false,
    this.onOpenRoute,
    this.onAlert,
  });

  Widget _time(ArrivalInfo? info) => ArrivalTimeText(
    arrival: info,
    trust: info == null ? null : trustOf?.call(info),
    stale: stale,
  );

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
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  arrival.serviceNo,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _time(arrival.nextBus),
                      if (arrival.nextBus2 != null) ...[
                        Text(' · ', style: TextStyle(color: Colors.grey[400])),
                        _time(arrival.nextBus2),
                      ],
                      if (arrival.nextBus3 != null) ...[
                        Text(' · ', style: TextStyle(color: Colors.grey[400])),
                        _time(arrival.nextBus3),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (arrival.nextBus != null)
                    LoadIndicator(arrival: arrival.nextBus!),
                ],
              ),
            ),
            if (onAlert != null)
              IconButton(
                tooltip: 'Remind me',
                icon: const Icon(Icons.notifications_none),
                onPressed: onAlert,
              ),
            IconButton(
              icon: Icon(
                isFavourite ? Icons.favorite : Icons.favorite_border,
                color: isFavourite ? Colors.red : Colors.grey,
              ),
              onPressed: onToggleFavourite,
            ),
            if (onOpenRoute != null)
              PopupMenuButton<String>(
                tooltip: 'More',
                icon: const Icon(Icons.more_horiz),
                onSelected: (_) => onOpenRoute!(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'route', child: Text('Route')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
