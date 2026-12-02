import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_clock.dart';
import '../models/bus_stop.dart';
import '../models/favourite.dart';
import '../providers/home_provider.dart';
import '../services/bus_stop_cache_service.dart';
import '../services/recent_service.dart';
import '../services/search_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/favourite_tile.dart';
import '../widgets/nearby_stop_tile.dart';
import '../widgets/rename_dialog.dart';
import '../widgets/search_bar_field.dart';
import '../widgets/updated_ago.dart';
import '../core/alert_rules.dart';
import '../core/alight_tracker.dart';
import '../services/alight_alert_service.dart';
import '../services/android_shortcuts.dart';
import '../core/platform_features.dart';
import '../widgets/alert_sheet.dart';
import 'settings_screen.dart';
import 'map_tab.dart';
import 'search_results.dart';
import 'route_screen.dart';
import 'stop_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  bool _editing = false;
  bool _nearbyMap = false;

  bool _canShowNearbyMap(HomeProvider provider) =>
      PlatformFeatures.current.map &&
      provider.locationError == null &&
      provider.currentLat != null &&
      provider.currentLng != null &&
      provider.nearbyStops.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeProvider>().init();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openStopFromSearch(BusStop stop) {
    context.read<RecentService>().add(stop.busStopCode);
    _searchFocus.unfocus();
    _navigateToStopDetail(stop.busStopCode, stop.description);
  }

  void _openRoute(String serviceNo, {String? fromStopCode}) {
    _searchFocus.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RouteScreen(serviceNo: serviceNo, fromStopCode: fromStopCode),
      ),
    );
  }

  Widget _reorderableFavourites(HomeProvider provider) {
    final favs = provider.manualFavourites;
    return SliverReorderableList(
      itemCount: favs.length,
      onReorder: provider.reorderFavourites,
      itemBuilder: (context, index) {
        final fav = favs[index];
        return FavouriteTile(
          key: ValueKey(fav.key),
          favourite: fav,
          onTap: () {},
          dragHandle: ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.drag_handle, semanticLabel: 'Drag to reorder'),
            ),
          ),
        );
      },
    );
  }

  Future<void> _favouriteActions(HomeProvider provider, Favourite fav) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(
                '${fav.serviceNo} · ${fav.displayName}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (PlatformFeatures.current.alerts && alertsOf(context) != null)
              ListTile(
                leading: const Icon(Icons.notifications_none),
                title: const Text('Remind me'),
                onTap: () => Navigator.pop(context, 'alert'),
              ),
            if (shortcutsOf(context)?.available ?? false)
              ListTile(
                leading: const Icon(Icons.add_to_home_screen),
                title: const Text('Add to home screen'),
                onTap: () => Navigator.pop(context, 'pin'),
              ),
            ListTile(
              leading: const Icon(Icons.route),
              title: const Text('Route'),
              onTap: () => Navigator.pop(context, 'route'),
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Rename'),
              onTap: () => Navigator.pop(context, 'rename'),
            ),
            for (final g in [FavGroup.goingOut, FavGroup.comingBack, null])
              ListTile(
                leading: Icon(
                  fav.group == g
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(g == null ? 'No group' : groupLabel(g)),
                onTap: () => Navigator.pop(context, 'group:${g?.name ?? ''}'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove'),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'pin') {
      final result = await shortcutsOf(context)?.pin(fav);
      if (!mounted) return;
      if (result == PinResult.unsupported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AndroidShortcuts.unsupportedMessage)),
        );
      }
    } else if (action == 'alert') {
      await startArrivalAlert(
        context,
        busStopCode: fav.busStopCode,
        serviceNo: fav.serviceNo,
        title: fav.displayName,
        current: provider.favouriteArrivals[fav.busStopCode] ?? const [],
      );
    } else if (action == 'route') {
      _openRoute(fav.serviceNo, fromStopCode: fav.busStopCode);
    } else if (action == 'rename') {
      final name = await showRenameDialog(
        context,
        current: fav.customName ?? '',
        stopName: fav.stopDescription,
      );
      if (name != null) await provider.renameFavourite(fav, name);
    } else if (action.startsWith('group:')) {
      final name = action.substring('group:'.length);
      final group = FavGroup.values.where((g) => g.name == name).firstOrNull;
      await provider.setFavouriteGroup(fav, group);
    } else if (action == 'remove') {
      await provider.removeFavourite(fav);
    }
  }

  List<Widget> _searchSlivers(HomeProvider provider) {
    final results = context.read<SearchService>().search(
      _query,
      lat: provider.currentLat,
      lng: provider.currentLng,
    );
    return [
      SearchResultsSliver(
        query: _query,
        results: results,
        onStopTap: _openStopFromSearch,
        onServiceTap: _openRoute,
      ),
    ];
  }

  /// Running alerts as chips; tapping one stops it.
  List<Widget> _activeAlertSlivers() {
    final alerts = alertsOf(context);
    final alight = alightOf(context);
    return [
      if (alight != null)
        SliverToBoxAdapter(
          child: StreamBuilder<AlightState?>(
            stream: alight.state,
            initialData: alight.current,
            builder: (context, snap) {
              final s = snap.data;
              if (s == null || !alight.running) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: InputChip(
                  avatar: const Icon(Icons.directions_walk, size: 18),
                  label: Text(s.summary),
                  tooltip: 'Stop the get-off alert',
                  onDeleted: alight.stop,
                  onPressed: alight.stop,
                ),
              );
            },
          ),
        ),
      if (alerts != null) ...[
        SliverToBoxAdapter(
          child: StreamBuilder<List<AlertRequest>>(
            stream: alerts.active,
            initialData: alerts.current,
            builder: (context, snap) {
              final list = snap.data ?? const [];
              if (list.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in list)
                      InputChip(
                        avatar: const Icon(
                          Icons.notifications_active,
                          size: 18,
                        ),
                        label: Text('${a.serviceNo} · ${a.title}'),
                        tooltip: 'Stop this reminder',
                        onDeleted: () => alerts.stop(a.id),
                        onPressed: () => alerts.stop(a.id),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ];
  }

  List<Widget> _recentSlivers(HomeProvider provider) {
    if (!_searchFocus.hasFocus) return const [];
    final cache = context.read<BusStopCacheService>();
    final stops = context
        .read<RecentService>()
        .codes
        .map(cache.getStop)
        .whereType<BusStop>()
        .toList();
    if (stops.isEmpty) return const [];
    return [
      const SliverToBoxAdapter(
        child: _SectionHeader(
          icon: Icons.history,
          title: 'Recent',
          color: Colors.blueGrey,
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final stop = stops[index];
          return NearbyStopTile(
            stop: stop,
            distanceMeters: provider.distanceToStop(stop),
            onTap: () => _openStopFromSearch(stop),
          );
        }, childCount: stops.length),
      ),
    ];
  }

  Future<void> _navigateToStopDetail(
    String busStopCode,
    String description,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StopDetailScreen(
          busStopCode: busStopCode,
          stopDescription: description,
        ),
      ),
    );
    if (!mounted) return;
    context.read<HomeProvider>().refreshFavouriteArrivals();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Where Is My Bus'),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: SearchBarField(
            controller: _searchController,
            focusNode: _searchFocus,
            onChanged: (q) => setState(() => _query = q),
          ),
        ),
      ),
      body: Consumer<HomeProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                if (_query.trim().isNotEmpty)
                  ..._searchSlivers(provider)
                else ...[
                  ..._activeAlertSlivers(),
                  ..._recentSlivers(provider),
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.star,
                      title: 'Favourites',
                      color: Colors.blue,
                      trailing: [
                        if (provider.favourites.isNotEmpty && !_editing)
                          IconButton(
                            tooltip: provider.grouping
                                ? 'Time-of-day order is on'
                                : 'Time-of-day order is off',
                            isSelected: provider.grouping,
                            icon: const Icon(Icons.schedule_outlined),
                            selectedIcon: const Icon(Icons.schedule),
                            onPressed: () =>
                                provider.setGrouping(!provider.grouping),
                          ),
                        if (provider.favourites.length > 1 || _editing)
                          TextButton(
                            onPressed: () =>
                                setState(() => _editing = !_editing),
                            child: Text(_editing ? 'Done' : 'Edit'),
                          ),
                      ],
                    ),
                  ),

                  if (provider.favourites.isNotEmpty &&
                      provider.favouritesFetchedAt != null)
                    SliverToBoxAdapter(
                      child: UpdatedAgo(
                        fetchedAt: provider.favouritesFetchedAt,
                        clock: context.read<AppClock>(),
                      ),
                    ),

                  if (provider.favourites.isEmpty)
                    const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.star_border,
                        message:
                            'No favourites yet.\nTap a bus at any stop to add it.',
                      ),
                    )
                  else if (_editing)
                    _reorderableFavourites(provider)
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final fav = provider.favourites[index];
                        final arrival = provider.getArrivalForFavourite(fav);
                        return FavouriteTile(
                          key: ValueKey(fav.key),
                          favourite: fav,
                          arrival: arrival,
                          isLoaded: !provider.isLoadingFavourites,
                          stale: provider.favouritesStale,
                          trustOf: arrival == null
                              ? null
                              : (info) => provider.trustOf(fav, arrival, info),
                          onTap: () => _navigateToStopDetail(
                            fav.busStopCode,
                            fav.stopDescription,
                          ),
                          onLongPress: () => _favouriteActions(provider, fav),
                          lastBusSoon: provider.lastBusSoon(fav),
                        );
                      }, childCount: provider.favourites.length),
                    ),

                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.location_on,
                      title: 'Nearby Stops',
                      color: Colors.orange,
                      trailing: [
                        if (_canShowNearbyMap(provider))
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => _nearbyMap = !_nearbyMap),
                            icon: Icon(
                              _nearbyMap ? Icons.list : Icons.map_outlined,
                            ),
                            label: Text(_nearbyMap ? 'List' : 'Map'),
                          ),
                      ],
                    ),
                  ),

                  if (provider.locationError != null)
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          EmptyState(
                            icon: Icons.location_off,
                            message: provider.locationError!,
                          ),
                          OutlinedButton.icon(
                            onPressed: provider.useLocation,
                            icon: const Icon(Icons.my_location),
                            label: const Text('Use my location'),
                          ),
                        ],
                      ),
                    )
                  else if (provider.isLoadingNearby)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    )
                  else if (provider.nearbyStops.isEmpty)
                    const SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.location_searching,
                        message: 'No bus stops within 500m.',
                      ),
                    )
                  else if (_nearbyMap && _canShowNearbyMap(provider))
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            height: 360,
                            child: MapTab(
                              stops: provider.nearbyStops,
                              lat: provider.currentLat!,
                              lng: provider.currentLng!,
                              onStopTap: (s) => _navigateToStopDetail(
                                s.busStopCode,
                                s.description,
                              ),
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final stop = provider.nearbyStops[index];
                        final distance = provider.distanceToStop(stop);
                        return NearbyStopTile(
                          stop: stop,
                          distanceMeters: distance,
                          onTap: () => _navigateToStopDetail(
                            stop.busStopCode,
                            stop.description,
                          ),
                        );
                      }, childCount: provider.nearbyStops.length),
                    ),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final List<Widget> trailing;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
    this.trailing = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, trailing.isEmpty ? 16 : 4, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey[600],
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          ...trailing,
        ],
      ),
    );
  }
}
