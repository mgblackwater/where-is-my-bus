import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/home_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/favourite_tile.dart';
import '../widgets/nearby_stop_tile.dart';
import 'stop_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeProvider>().init();
    });
  }

  Future<void> _navigateToStopDetail(String busStopCode, String description) async {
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
      ),
      body: Consumer<HomeProvider>(
        builder: (context, provider, _) {
          return RefreshIndicator(
            onRefresh: provider.refresh,
            child: CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: Icons.star,
                    title: 'Favourites',
                    color: Colors.blue,
                  ),
                ),

                if (provider.favourites.isEmpty)
                  const SliverToBoxAdapter(
                    child: EmptyState(
                      icon: Icons.star_border,
                      message: 'No favourites yet.\nTap a bus at any stop to add it.',
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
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
                      },
                      childCount: provider.favourites.length,
                    ),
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
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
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
                      },
                      childCount: provider.nearbyStops.length,
                    ),
                  ),

                const SliverToBoxAdapter(
                  child: SizedBox(height: 32),
                ),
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
