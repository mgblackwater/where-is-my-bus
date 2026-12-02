import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../models/bus_stop.dart';
import '../services/tile_config.dart';

/// Nearby stops on a map, with your location dot (spec F9). Your location
/// is only used to centre the map; it is never sent anywhere.
class MapTab extends StatelessWidget {
  final List<BusStop> stops;
  final double lat;
  final double lng;
  final ValueChanged<BusStop> onStopTap;

  const MapTab({
    super.key,
    required this.stops,
    required this.lat,
    required this.lng,
    required this.onStopTap,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = context.read<TileConfig>();
    final scheme = Theme.of(context).colorScheme;
    return FlutterMap(
      options: MapOptions(
        initialCenter: LatLng(lat, lng),
        initialZoom: 16.5,
        minZoom: TileConfig.minZoom,
        maxZoom: TileConfig.maxZoom,
      ),
      children: [
        tiles.layer(),
        MarkerLayer(
          markers: [
            for (final s in stops)
              Marker(
                point: LatLng(s.latitude, s.longitude),
                width: 44,
                height: 44,
                child: Semantics(
                  label: 'Bus stop ${s.description}, ${s.busStopCode}',
                  button: true,
                  child: GestureDetector(
                    key: ValueKey('stop-${s.busStopCode}'),
                    onTap: () => onStopTap(s),
                    child: Icon(
                      Icons.location_on,
                      size: 40,
                      color: Colors.orange[800],
                    ),
                  ),
                ),
              ),
            Marker(
              point: LatLng(lat, lng),
              width: 20,
              height: 20,
              child: Semantics(
                label: 'You are here',
                child: Container(
                  key: const ValueKey('you-are-here'),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
              ),
            ),
          ],
        ),
        tiles.attributionOverlay(context),
      ],
    );
  }
}
