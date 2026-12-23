import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../../domain/entities/trip_route.dart';

/// Where to draw a route: a stop per city and a line per leg.
///
/// Kept apart from the map widget so the positions can be tested as numbers.
class RouteGeometry {
  const RouteGeometry._({required this.stops, required this.lines});

  factory RouteGeometry.of(TripRoute route) {
    final ends = [
      for (final leg in route.legs) ...[leg.fromCoordinates, leg.toCoordinates],
    ];
    final longitudes = _centred(
      unwrapLongitudes([for (final end in ends) end.longitude]),
    );
    final lines = [
      for (var i = 0; i < ends.length; i += 2)
        [
          LatLng(ends[i].latitude, longitudes[i]),
          LatLng(ends[i + 1].latitude, longitudes[i + 1]),
        ],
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

  /// Both ends of each leg, from that leg's own coordinates. Longitudes can be
  /// beyond 180°, see [unwrapLongitudes].
  final List<List<LatLng>> lines;

  /// Everything the camera has to show.
  List<LatLng> get points => [for (final line in lines) ...line];
}

/// Shifts longitudes by whole turns so that none is more than 180° from the one
/// before it.
///
/// On a flat map, 140° is far to the right of -118°. Written as -220° it is the
/// same place, but a line to it takes the short way across the 180° meridian.
List<double> unwrapLongitudes(List<double> longitudes) {
  final unwrapped = <double>[];
  for (final longitude in longitudes) {
    final previous = unwrapped.isEmpty ? longitude : unwrapped.last;
    final turns = ((longitude - previous) / 360).round();
    unwrapped.add(longitude - turns * 360);
  }
  return unwrapped;
}

/// The westernmost and easternmost of [longitudes], which must not be empty.
({double west, double east}) longitudeBounds(List<double> longitudes) =>
    (west: longitudes.reduce(min), east: longitudes.reduce(max));

/// Shifts the whole route by full turns until its middle is on the globe,
/// because the map's camera cannot be centred further than one turn away.
List<double> _centred(List<double> longitudes) {
  final (:west, :east) = longitudeBounds(longitudes);
  final turns = ((west + east) / 2 / 360).round();
  return [for (final longitude in longitudes) longitude - turns * 360];
}
