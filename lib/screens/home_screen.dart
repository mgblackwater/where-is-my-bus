import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_clock.dart';
import '../models/bus_stop.dart';
import '../providers/home_provider.dart';
import '../services/bus_stop_cache_service.dart';
import '../services/recent_service.dart';
import '../services/search_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/favourite_tile.dart';
import '../widgets/nearby_stop_tile.dart';
import '../widgets/search_bar_field.dart';
import '../widgets/updated_ago.dart';
import 'search_results.dart';
import 'service_stops_screen.dart';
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

  void _openService(String serviceNo, HomeProvider provider) {
    _searchFocus.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceStopsScreen(
          serviceNo: serviceNo,
          lat: provider.currentLat,
          lng: provider.currentLng,
        ),
      ),
    );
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
        onServiceTap: (no) => _openService(no, provider),
      ),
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
                  ..._recentSlivers(provider),
                  const SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.star,
                      title: 'Favourites',
                      color: Colors.blue,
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
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final fav = provider.favourites[index];
                        final arrival = provider.getArrivalForFavourite(fav);
                        return FavouriteTile(
                          favourite: fav,
                          arrival: arrival,
                          isLoaded: !provider.isLoadingFavourites,
                          onTap: () => _navigateToStopDetail(
                            fav.busStopCode,
                            fav.stopDescription,
                          ),
                        );
                      }, childCount: provider.favourites.length),
                    ),

                  const SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.location_on,
                      title: 'Nearby Stops',
                      color: Colors.orange,
                    ),
                  ),

                  if (provider.locationError != null)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        icon: Icons.location_off,
                        message: provider.locationError!,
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

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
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
        ],
      ),
    );
  }
}
