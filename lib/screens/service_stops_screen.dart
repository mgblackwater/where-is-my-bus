import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bus_stop.dart';
import '../services/bus_stop_cache_service.dart';
import '../services/route_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/nearby_stop_tile.dart';
import 'stop_detail_screen.dart';

/// Stops served by one bus service, nearest first when location is known.
/// A stand-in until the route view (F8) replaces it.
class ServiceStopsScreen extends StatelessWidget {
  final String serviceNo;
  final double? lat;
  final double? lng;

  const ServiceStopsScreen({
    super.key,
    required this.serviceNo,
    this.lat,
    this.lng,
  });

  @override
  Widget build(BuildContext context) {
    final routes = context.read<RouteRepository>();
    final cache = context.read<BusStopCacheService>();

    final seen = <String>{};
    final stops = <BusStop>[];
    for (final d in routes.directions(serviceNo)) {
      for (final r in routes.route(serviceNo, d)) {
        if (!seen.add(r.busStopCode)) continue;
        final stop = cache.getStop(r.busStopCode);
        if (stop != null) stops.add(stop);
      }
    }
    final here = lat != null && lng != null;
    if (here) {
      stops.sort(
        (a, b) => cache
            .distanceTo(lat!, lng!, a)
            .compareTo(cache.distanceTo(lat!, lng!, b)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Bus $serviceNo'), elevation: 0),
      body: stops.isEmpty
          ? const EmptyState(
              icon: Icons.hourglass_empty,
              message:
                  'Stops for this bus are still loading.\nTry again in a moment.',
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: stops.length,
              itemBuilder: (context, index) {
                final stop = stops[index];
                return NearbyStopTile(
                  stop: stop,
                  distanceMeters: here
                      ? cache.distanceTo(lat!, lng!, stop)
                      : null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StopDetailScreen(
                        busStopCode: stop.busStopCode,
                        stopDescription: stop.description,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
