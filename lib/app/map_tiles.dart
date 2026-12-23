import '../presentation/map/map_tile_source.dart';

/// OpenStreetMap's public tiles, which need no API key. They are not meant for
/// heavy use, so a production app would configure another service here.
const openStreetMapTiles = MapTileSource(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  credit: '© OpenStreetMap contributors',
  // OpenStreetMap requires apps to identify themselves.
  userAgentPackageName: 'com.example.trip_planner_flutter_challenge',
);
