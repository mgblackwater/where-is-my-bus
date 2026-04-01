import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/stop_detail_provider.dart';
import '../services/favourites_service.dart';
import '../services/lta_api_service.dart';
import '../widgets/bus_arrival_tile.dart';
import '../widgets/empty_state.dart';
import 'package:intl/intl.dart';

class StopDetailScreen extends StatelessWidget {
  final String busStopCode;
  final String stopDescription;

  const StopDetailScreen({
    super.key,
    required this.busStopCode,
    required this.stopDescription,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => StopDetailProvider(
        api: context.read<LtaApiService>(),
        favouritesService: context.read<FavouritesService>(),
        busStopCode: busStopCode,
        stopDescription: stopDescription,
      )..init(),
      child: _StopDetailBody(
        busStopCode: busStopCode,
        stopDescription: stopDescription,
      ),
    );
  }
}

class _StopDetailBody extends StatelessWidget {
  final String busStopCode;
  final String stopDescription;

  const _StopDetailBody({
    required this.busStopCode,
    required this.stopDescription,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stopDescription, style: const TextStyle(fontSize: 16)),
            Text(
              busStopCode,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        elevation: 0,
      ),
      body: Consumer<StopDetailProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: Column(
              children: [
                if (provider.lastUpdated != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    color: Colors.grey[100],
                    child: Text(
                      'Last updated: ${DateFormat('h:mm a').format(provider.lastUpdated!)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                  ),
                Expanded(
                  child: _buildContent(provider),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent(StopDetailProvider provider) {
    if (provider.isLoading && provider.arrivals.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.arrivals.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              icon: Icons.error_outline,
              message: provider.error!,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: provider.refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (provider.arrivals.isEmpty) {
      return const EmptyState(
        icon: Icons.directions_bus,
        message: 'No bus services at this stop.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: provider.arrivals.length,
      itemBuilder: (context, index) {
        final arrival = provider.arrivals[index];
        return BusArrivalTile(
          arrival: arrival,
          isFavourite: provider.isFavourite(arrival.serviceNo),
          onToggleFavourite: () => provider.toggleFavourite(arrival.serviceNo),
        );
      },
    );
  }
}
