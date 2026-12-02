import 'package:flutter/material.dart';
import '../models/bus_stop.dart';
import '../services/search_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/nearby_stop_tile.dart';

/// Search results as a sliver: stops (with distance when known) and services.
class SearchResultsSliver extends StatelessWidget {
  final String query;
  final List<SearchResult> results;
  final ValueChanged<BusStop> onStopTap;
  final ValueChanged<String> onServiceTap;

  const SearchResultsSliver({
    super.key,
    required this.query,
    required this.results,
    required this.onStopTap,
    required this.onServiceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.search_off,
          message: 'No stops or buses match "${query.trim()}".',
        ),
      );
    }
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final r = results[index];
        if (r.kind == SearchKind.stop) {
          return NearbyStopTile(
            stop: r.stop!,
            distanceMeters: r.distanceM,
            onTap: () => onStopTap(r.stop!),
          );
        }
        return ServiceResultTile(
          serviceNo: r.serviceNo!,
          onTap: () => onServiceTap(r.serviceNo!),
        );
      }, childCount: results.length),
    );
  }
}

class ServiceResultTile extends StatelessWidget {
  final String serviceNo;
  final VoidCallback onTap;

  const ServiceResultTile({
    super.key,
    required this.serviceNo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.blue[100],
          child: Icon(Icons.route, color: Colors.blue[700]),
        ),
        title: Text('Bus $serviceNo'),
        subtitle: Text(
          'Route, first and last bus',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
