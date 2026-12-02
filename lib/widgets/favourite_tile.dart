import 'package:flutter/material.dart';
import '../core/arrival_trust.dart';
import '../models/bus_arrival.dart';
import '../models/favourite.dart';
import 'arrival_time_text.dart';
import 'load_indicator.dart';

String groupLabel(FavGroup group) => switch (group) {
  FavGroup.goingOut => 'Going out',
  FavGroup.comingBack => 'Coming back',
};

class FavouriteTile extends StatelessWidget {
  final Favourite favourite;
  final BusArrival? arrival;
  final bool isLoaded;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// In Edit mode: a drag handle shown instead of the times.
  final Widget? dragHandle;

  /// Live, scheduled or stuck for each bus; defaults to what LTA says.
  final ArrivalTrust Function(ArrivalInfo info)? trustOf;

  /// Grey the times out: they are older than 90 s.
  final bool stale;

  const FavouriteTile({
    super.key,
    required this.favourite,
    this.arrival,
    this.isLoaded = false,
    required this.onTap,
    this.onLongPress,
    this.dragHandle,
    this.trustOf,
    this.stale = false,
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
      child: InkWell(
        onTap: dragHandle == null ? onTap : null,
        onLongPress: dragHandle == null ? onLongPress : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Bus number badge
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(10),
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
              const SizedBox(width: 12),
              // Stop name + bus type info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      favourite.displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    if (favourite.displayName != favourite.stopDescription)
                      Text(
                        favourite.stopDescription,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    if (favourite.group != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          groupLabel(favourite.group!),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue[700],
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    if (arrival?.nextBus != null)
                      LoadIndicator(arrival: arrival!.nextBus!),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Arrival times stacked vertically
              if (dragHandle != null)
                dragHandle!
              else if (arrival != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _time(arrival?.nextBus),
                    if (arrival?.nextBus2 != null) ...[
                      const SizedBox(height: 2),
                      _time(arrival?.nextBus2),
                    ],
                    if (arrival?.nextBus3 != null) ...[
                      const SizedBox(height: 2),
                      _time(arrival?.nextBus3),
                    ],
                  ],
                )
              else if (isLoaded)
                Text(
                  'Not operating',
                  style: TextStyle(
                    color: Colors.grey[400],
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                )
              else
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
