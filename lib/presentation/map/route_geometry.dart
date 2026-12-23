import 'package:latlong2/latlong.dart';

import '../../domain/entities/coordinates.dart';
import '../../domain/entities/trip_route.dart';

/// Where to draw a route: a stop per city and a line per leg.
///
/// Kept apart from the map widget so the positions can be tested as numbers.
class RouteGeometry {
  const RouteGeometry._({required this.stops, required this.lines});

  factory RouteGeometry.of(TripRoute route) {
    final lines = [
      for (final leg in route.legs)
        [_toLatLng(leg.fromCoordinates), _toLatLng(leg.toCoordinates)],
    ];
    return RouteGeometry._(
      lines: lines,
      stops: [
        for (final (index, leg) in route.legs.indexed)
          (city: leg.from, position: lines[index].first),
        (city: route.to, position: lines.last.last),
      ],
    );
  }

  /// In travel order.
  final List<({String city, LatLng position})> stops;

  /// Both ends of each leg, from that leg's own coordinates.
  final List<List<LatLng>> lines;

  /// Everything the camera has to show.
  List<LatLng> get points => [for (final line in lines) ...line];
}

LatLng _toLatLng(Coordinates coordinates) =>
    LatLng(coordinates.latitude, coordinates.longitude);
