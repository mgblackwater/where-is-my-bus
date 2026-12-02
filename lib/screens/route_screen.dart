import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_clock.dart';
import '../core/last_bus.dart';
import '../core/platform_features.dart';
import '../models/bus_arrival.dart';
import '../models/bus_route_stop.dart';
import '../models/bus_stop.dart';
import '../services/bus_stop_cache_service.dart';
import '../services/alight_alert_service.dart';
import '../services/lta_api_service.dart';
import '../services/route_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/route_map.dart';
import 'stop_detail_screen.dart';

/// One bus service: both directions, every stop in order, and first and
/// last bus at each stop (spec F8).
class RouteScreen extends StatefulWidget {
  final String serviceNo;

  /// The stop you came from: its direction opens first and it is marked.
  final String? fromStopCode;

  const RouteScreen({super.key, required this.serviceNo, this.fromStopCode});

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  bool _showMap = false;
  Timer? _busTimer;

  /// Buses on their way to your stop, refreshed every 30 s on the map.
  List<ArrivalInfo> _buses = const [];

  String get serviceNo => widget.serviceNo;
  String? get fromStopCode => widget.fromStopCode;

  @override
  void dispose() {
    _busTimer?.cancel();
    super.dispose();
  }

  void _toggleMap() {
    setState(() => _showMap = !_showMap);
    _busTimer?.cancel();
    _busTimer = null;
    if (_showMap && fromStopCode != null) {
      _fetchBuses();
      _busTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _fetchBuses(),
      );
    }
  }

  Future<void> _fetchBuses() async {
    final stop = fromStopCode;
    if (stop == null) return;
    try {
      final arrivals = await context.read<LtaApiService>().fetchBusArrivals(
        stop,
        serviceNo: serviceNo,
      );
      final mine = arrivals.where((a) => a.serviceNo == serviceNo);
      if (!mounted) return;
      setState(() {
        _buses = [
          for (final a in mine)
            for (final b in [a.nextBus, a.nextBus2, a.nextBus3])
              if (b != null) b,
        ];
      });
    } catch (_) {
      // Keep the last positions; the list view still works.
    }
  }

  /// "Get-off alert here": started from this visible screen (spec F10).
  Future<void> _startAlight(BusRouteStop r, String stopName) async {
    final alight = alightOf(context);
    if (alight == null) return;
    final ok = await alight.start(
      serviceNo: serviceNo,
      direction: r.direction,
      destinationCode: r.busStopCode,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? "Get-off alert on. We'll warn you before $stopName. "
                    'Stop it any time from Home.'
              : alight.lastError ?? "Couldn't start the get-off alert.",
        ),
      ),
    );
  }

  void _openStop(BusStop stop) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => StopDetailScreen(
        busStopCode: stop.busStopCode,
        stopDescription: stop.description,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final routes = context.read<RouteRepository>();
    final cache = context.read<BusStopCacheService>();
    final directions = routes.directions(serviceNo);
    final today = sgTime(context.read<AppClock>().now());

    if (directions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Bus $serviceNo')),
        body: const EmptyState(
          icon: Icons.hourglass_empty,
          message:
              'Stops for this bus are still loading.\nTry again in a moment.',
        ),
      );
    }

    var initial = 0;
    if (fromStopCode != null) {
      final i = directions.indexWhere(
        (d) => routes
            .route(serviceNo, d)
            .any((r) => r.busStopCode == fromStopCode),
      );
      if (i >= 0) initial = i;
    }

    String stopName(String code) => cache.getStop(code)?.description ?? code;

    String destinationOf(int d) {
      final svc = routes.service(serviceNo, d);
      final stops = routes.route(serviceNo, d);
      final code = svc?.destinationCode ?? stops.last.busStopCode;
      return 'To ${stopName(code)}';
    }

    final svc =
        routes.service(serviceNo, directions[initial]) ??
        routes.service(serviceNo, directions.first);
    final operator =
        svc?.operator ??
        routes.route(serviceNo, directions.first).first.operator;
    final details = [
      if (operator.isNotEmpty) operator,
      if (svc != null && svc.category.isNotEmpty) _titleCase(svc.category),
    ].join(' · ');

    return DefaultTabController(
      length: directions.length,
      initialIndex: initial,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bus $serviceNo'),
              if (details.isNotEmpty)
                Text(details, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          actions: [
            if (PlatformFeatures.current.map)
              IconButton(
                tooltip: _showMap ? 'List' : 'Map',
                icon: Icon(_showMap ? Icons.list : Icons.map_outlined),
                onPressed: _toggleMap,
              ),
          ],
          bottom: TabBar(
            isScrollable: directions.length > 1,
            tabAlignment: directions.length > 1 ? TabAlignment.start : null,
            tabs: [for (final d in directions) Tab(text: destinationOf(d))],
          ),
        ),
        body: TabBarView(
          children: [
            for (final d in directions)
              if (_showMap)
                RouteMap(
                  stops: [
                    for (final r in routes.route(serviceNo, d))
                      ?cache.getStop(r.busStopCode),
                  ],
                  buses: d == directions[initial] ? _buses : const [],
                  highlightCode: fromStopCode,
                  onStopTap: _openStop,
                )
              else
                _StopList(
                  stops: routes.route(serviceNo, d),
                  stopName: stopName,
                  fromStopCode: fromStopCode,
                  sgNow: today,
                  onAlight: alightOf(context) == null
                      ? null
                      : (r) => _startAlight(r, stopName(r.busStopCode)),
                ),
          ],
        ),
      ),
    );
  }

  static String _titleCase(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();
}

class _StopList extends StatelessWidget {
  final List<BusRouteStop> stops;
  final String Function(String code) stopName;
  final String? fromStopCode;
  final DateTime sgNow;
  final void Function(BusRouteStop r)? onAlight;

  const _StopList({
    required this.stops,
    required this.stopName,
    required this.fromStopCode,
    required this.sgNow,
    this.onAlight,
  });

  @override
  Widget build(BuildContext context) {
    final today = dayTypeOf(sgNow);
    final scheme = Theme.of(context).colorScheme;
    final alight = PlatformFeatures.current.alightAlert && onAlight != null;

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: stops.length,
      itemBuilder: (context, index) {
        final r = stops[index];
        final mine = r.busStopCode == fromStopCode;
        final (first, last) = timesFor(r, today);
        final name = stopName(r.busStopCode);

        void openStop() => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StopDetailScreen(
              busStopCode: r.busStopCode,
              stopDescription: name,
            ),
          ),
        );

        return Container(
          color: mine ? scheme.primaryContainer : null,
          child: ExpansionTile(
            key: PageStorageKey('${r.direction}-${r.stopSequence}'),
            leading: CircleAvatar(
              radius: 14,
              backgroundColor: mine
                  ? scheme.primary
                  : scheme.surfaceContainerHighest,
              child: Text(
                '${r.stopSequence}',
                style: TextStyle(
                  fontSize: 12,
                  color: mine ? scheme.onPrimary : scheme.onSurface,
                ),
              ),
            ),
            title: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(name),
                if (mine)
                  Text(
                    'Your stop',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.primary,
                    ),
                  ),
              ],
            ),
            subtitle: Text(
              first.trim() == '-' && last.trim() == '-'
                  ? '${r.busStopCode} · No service today'
                  : '${r.busStopCode} · First ${formatHhmm(first)} · '
                        'Last ${formatHhmm(last)}',
            ),
            trailing: PopupMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_horiz),
              onSelected: (v) {
                if (v == 'open') openStop();
                if (v == 'alight') onAlight?.call(r);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'open', child: Text('Open stop')),
                if (alight)
                  const PopupMenuItem(
                    value: 'alight',
                    child: Text('Get-off alert here'),
                  ),
              ],
            ),
            childrenPadding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (day, label) in const [
                (DayType.weekday, 'Weekdays'),
                (DayType.saturday, 'Saturday'),
                (DayType.sunday, 'Sunday & public holidays'),
              ])
                _DayRow(label: label, times: timesFor(r, day)),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: openStop,
                  child: const Text('Open stop'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DayRow extends StatelessWidget {
  final String label;
  final (String, String) times;

  const _DayRow({required this.label, required this.times});

  @override
  Widget build(BuildContext context) {
    final (first, last) = times;
    final none = first.trim() == '-' && last.trim() == '-';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Wrap(
        spacing: 12,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          if (none)
            const Text('No service')
          else
            Text('${formatHhmm(first)} – ${formatHhmm(last)}'),
        ],
      ),
    );
  }
}
