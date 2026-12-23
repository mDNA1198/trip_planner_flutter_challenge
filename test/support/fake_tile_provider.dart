import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';

/// Supplies blank map tiles, so tests never contact a tile server.
class FakeTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}
