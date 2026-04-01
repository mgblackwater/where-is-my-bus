import 'package:flutter/material.dart';
import '../models/bus_stop.dart';

class NearbyStopTile extends StatelessWidget {
  final BusStop stop;
  final double? distanceMeters;
  final VoidCallback onTap;

  const NearbyStopTile({
    super.key,
    required this.stop,
    this.distanceMeters,
    required this.onTap,
  });

  String get _distanceText {
    if (distanceMeters == null) return '';
    if (distanceMeters! < 1000) {
      return '${distanceMeters!.round()}m';
    }
    return '${(distanceMeters! / 1000).toStringAsFixed(1)}km';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.orange[100],
          child: Icon(Icons.directions_bus, color: Colors.orange[700]),
        ),
        title: Text(stop.description),
        subtitle: Text(
          '${stop.busStopCode} · ${stop.roadName}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: distanceMeters != null
            ? Text(
                _distanceText,
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              )
            : null,
      ),
    );
  }
}
