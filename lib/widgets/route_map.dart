import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../models/bus_arrival.dart';
import '../models/bus_stop.dart';
import '../services/tile_config.dart';

/// One direction of a route: stops joined by a line in travel order, plus
/// live buses (scheduled ones have no real position, so they are left out),
/// each labelled with minutes to your stop.
class RouteMap extends StatelessWidget {
  final List<BusStop> stops;
  final List<ArrivalInfo> buses;
  final String? highlightCode;
  final ValueChanged<BusStop>? onStopTap;

  const RouteMap({
    super.key,
    required this.stops,
    this.buses = const [],
    this.highlightCode,
    this.onStopTap,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = context.read<TileConfig>();
    final scheme = Theme.of(context).colorScheme;
    final points = [for (final s in stops) LatLng(s.latitude, s.longitude)];
    final live = buses.where((b) => b.isLive).toList();

    return Column(
      children: [
        Expanded(
          child: FlutterMap(
            options: MapOptions(
              initialCameraFit: points.length > 1
                  ? CameraFit.coordinates(
                      coordinates: points,
                      padding: const EdgeInsets.all(32),
                    )
                  : null,
              initialCenter: points.isNotEmpty
                  ? points.first
                  : const LatLng(1.3521, 103.8198),
              initialZoom: 14,
              minZoom: TileConfig.minZoom,
              maxZoom: TileConfig.maxZoom,
            ),
            children: [
              tiles.layer(),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: points,
                    strokeWidth: 4,
                    color: scheme.primary.withValues(alpha: 0.7),
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  for (final s in stops)
                    Marker(
                      point: LatLng(s.latitude, s.longitude),
                      width: 24,
                      height: 24,
                      child: Semantics(
                        label: 'Stop ${s.description}',
                        button: onStopTap != null,
                        child: GestureDetector(
                          key: ValueKey('stop-${s.busStopCode}'),
                          onTap: onStopTap == null ? null : () => onStopTap!(s),
                          child: Center(
                            child: Container(
                              width: s.busStopCode == highlightCode ? 18 : 11,
                              height: s.busStopCode == highlightCode ? 18 : 11,
                              decoration: BoxDecoration(
                                color: s.busStopCode == highlightCode
                                    ? scheme.primary
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: scheme.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  for (final (i, b) in live.indexed)
                    Marker(
                      point: LatLng(b.lat!, b.lng!),
                      width: 100,
                      height: 34,
                      child: Semantics(
                        label: 'Live bus, ${b.displayText}',
                        child: Container(
                          key: ValueKey('bus-$i'),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: Colors.green[700],
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.directions_bus,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  b.displayText,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              tiles.attributionOverlay(context),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Text(
            'Line joins stops; not the exact road.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
