import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import '../core/constants.dart';

/// OneMap basemap tiles (Singapore Land Authority). Checked 2026-12-02:
/// no token is needed for tiles; the OneMap logo and attribution must show
/// on the map. See dev/progress.md for the terms notes.
class TileConfig {
  static const String urlTemplate =
      'https://www.onemap.gov.sg/maps/tiles/Default/{z}/{x}/{y}.png';
  static const String logoUrl =
      'https://www.onemap.gov.sg/web-assets/images/logo/om_logo.png';
  static const String attribution =
      'OneMap © contributors | Singapore Land Authority';
  static const String userAgentPackageName = 'com.whereismybus.whereIsMyBus';
  static const double minZoom = 11;
  static const double maxZoom = 19;

  final TileProvider Function() _provider;

  /// Whether to load the OneMap logo over the network (off in tests).
  final bool showLogo;

  TileConfig._(this._provider, {required this.showLogo});

  /// Real tiles, cached on the phone for [kMapTileCacheAge].
  factory TileConfig.oneMap() => TileConfig._(
    () => NetworkTileProvider(
      cachingProvider: BuiltInMapCachingProvider.getOrCreateInstance(
        overrideFreshAge: kMapTileCacheAge,
        maxCacheSize: 200 * 1024 * 1024,
      ),
    ),
    showLogo: true,
  );

  /// Blank tiles and no network, for tests.
  factory TileConfig.offline() =>
      TileConfig._(_BlankTileProvider.new, showLogo: false);

  TileLayer layer() => TileLayer(
    urlTemplate: urlTemplate,
    userAgentPackageName: userAgentPackageName,
    minZoom: minZoom,
    maxZoom: maxZoom,
    tileProvider: _provider(),
  );

  /// The logo and attribution OneMap requires, bottom-left on the map.
  Widget attributionOverlay(BuildContext context) => Align(
    alignment: Alignment.bottomLeft,
    child: Container(
      margin: const EdgeInsets.all(6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showLogo) ...[
            Image.network(
              logoUrl,
              width: 16,
              height: 16,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            const SizedBox(width: 4),
          ],
          const Flexible(
            child: Text(
              attribution,
              style: TextStyle(fontSize: 10, color: Colors.black87),
            ),
          ),
        ],
      ),
    ),
  );
}

class _BlankTileProvider extends TileProvider {
  // A 1×1 transparent PNG.
  static final Uint8List _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGBgAAAABQABpfZFQAAAAABJRU5ErkJggg==',
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_png);
}
