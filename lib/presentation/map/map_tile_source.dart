import 'package:flutter_map/flutter_map.dart';

/// Where the map's background comes from.
///
/// The address, credit and app identifier belong together: another tile service
/// has its own terms, so none of them can be changed alone.
class MapTileSource {
  const MapTileSource({
    required this.urlTemplate,
    required this.credit,
    required this.userAgentPackageName,
    this.createTileProvider = NetworkTileProvider.new,
  });

  /// Address of a tile, with `{z}`, `{x}` and `{y}` for its position.
  final String urlTemplate;

  /// Shown on the map, as tile services require.
  final String credit;

  /// Tells the tile service which app sends the requests.
  final String userAgentPackageName;

  /// A function, because each map closes its provider when it is removed.
  /// Replaced in tests, which must not request real tiles.
  final TileProvider Function() createTileProvider;
}
