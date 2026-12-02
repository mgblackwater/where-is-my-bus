import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_clock.dart';
import '../providers/stop_detail_provider.dart';
import '../services/favourites_service.dart';
import '../services/hint_service.dart';
import '../services/lta_api_service.dart';
import '../widgets/bus_arrival_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/updated_ago.dart';
import '../widgets/why_wrong_sheet.dart';
import '../core/platform_features.dart';
import '../widgets/alert_sheet.dart';
import 'route_screen.dart';

class StopDetailScreen extends StatelessWidget {
  final String busStopCode;
  final String stopDescription;

  /// Opens the reminder sheet for this bus once its times load
  /// ("Start a bus alert" from Siri or Shortcuts).
  final String? openAlertFor;

  const StopDetailScreen({
    super.key,
    required this.busStopCode,
    required this.stopDescription,
    this.openAlertFor,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => StopDetailProvider(
        api: context.read<LtaApiService>(),
        favouritesService: context.read<FavouritesService>(),
        busStopCode: busStopCode,
        stopDescription: stopDescription,
        clock: context.read<AppClock>(),
      )..init(),
      child: _StopDetailBody(
        busStopCode: busStopCode,
        stopDescription: stopDescription,
        openAlertFor: openAlertFor,
      ),
    );
  }
}

class _StopDetailBody extends StatefulWidget {
  final String busStopCode;
  final String stopDescription;
  final String? openAlertFor;

  const _StopDetailBody({
    required this.busStopCode,
    required this.stopDescription,
    this.openAlertFor,
  });

  @override
  State<_StopDetailBody> createState() => _StopDetailBodyState();
}

class _StopDetailBodyState extends State<_StopDetailBody> {
  late final StopDetailProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<StopDetailProvider>();
    _provider.addListener(_maybeShowSchedHint);
    if (widget.openAlertFor != null) _provider.addListener(_maybeOpenAlert);
  }

  @override
  void dispose() {
    _provider.removeListener(_maybeShowSchedHint);
    _provider.removeListener(_maybeOpenAlert);
    super.dispose();
  }

  /// The first time a scheduled time appears, explain it once.
  bool _alertOpened = false;

  /// Once the first times arrive, open the reminder sheet for the bus.
  void _maybeOpenAlert() {
    final service = widget.openAlertFor;
    if (_alertOpened || service == null || !mounted) return;
    if (_provider.fetchedAt == null) return;
    _alertOpened = true;
    _provider.removeListener(_maybeOpenAlert);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      startArrivalAlert(
        context,
        busStopCode: widget.busStopCode,
        serviceNo: service,
        title: widget.stopDescription,
        current: _provider.arrivals,
      );
    });
  }

  void _maybeShowSchedHint() {
    if (!mounted || !_provider.hasScheduled) return;
    final hints = context.read<HintService>();
    if (!hints.shouldShow(HintService.schedHint)) return;
    hints.markShown(HintService.schedHint);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          '"sched" means LTA has no live position for that bus, so the time '
          'comes from the timetable.',
        ),
        action: SnackBarAction(
          label: 'More',
          onPressed: () => WhyWrongSheet.show(context),
        ),
      ),
    );
  }

  String get busStopCode => widget.busStopCode;
  String get stopDescription => widget.stopDescription;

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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 16,
                  ),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Column(
                    children: [
                      UpdatedAgo(
                        fetchedAt: provider.fetchedAt,
                        clock: context.read<AppClock>(),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          textStyle: Theme.of(context).textTheme.labelSmall,
                        ),
                        onPressed: () => WhyWrongSheet.show(context),
                        child: const Text('Why might this be wrong?'),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _buildContent(provider)),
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
            EmptyState(icon: Icons.error_outline, message: provider.error!),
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
          trustOf: (info) => provider.trustOf(arrival, info),
          stale: provider.isStale,
          onAlert: PlatformFeatures.current.alerts && alertsOf(context) != null
              ? () => startArrivalAlert(
                  context,
                  busStopCode: busStopCode,
                  serviceNo: arrival.serviceNo,
                  title: stopDescription,
                  current: provider.arrivals,
                )
              : null,
          onOpenRoute: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RouteScreen(
                serviceNo: arrival.serviceNo,
                fromStopCode: busStopCode,
              ),
            ),
          ),
        );
      },
    );
  }
}
