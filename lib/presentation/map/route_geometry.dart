import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/trip_route.dart';

/// Where to draw a route: a stop per city and a line per leg.
///
/// Kept apart from the map widget so the positions can be tested as numbers.
class RouteGeometry {
  RouteGeometry._({required this.stops, required this.lines});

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
  final List<RouteStop> stops;

  /// Both ends of each leg, from that leg's own coordinates. Longitudes can be
  /// beyond 180°, see [unwrapLongitudes].
  final List<List<LatLng>> lines;

  /// One per leg, in the middle of its line. Null if the leg starts and ends at
  /// the same place, which has no direction.
  late final List<RouteArrow?> arrows = [
    for (final line in lines) _arrowOn(line.first, line.last),
  ];

  /// Everything the camera has to show.
  List<LatLng> get points => [for (final line in lines) ...line];
}

/// A city on the route, and where to draw it.
typedef RouteStop = ({String city, LatLng position});

/// Where to draw an arrow, and its angle clockwise from north in radians.
typedef RouteArrow = ({LatLng position, double angle});

/// Calculated on the flat map, not on the globe: the arrow has to match the
/// straight line that is drawn, and the map stretches high latitudes.
RouteArrow? _arrowOn(LatLng from, LatLng to) {
  const crs = Epsg3857();
  // The zoom level does not matter for a middle or an angle.
  final start = crs.latLngToOffset(from, 0);
  final end = crs.latLngToOffset(to, 0);
  if (start == end) return null;

  final leg = end - start;
  return (
    position: crs.offsetToLatLng((start + end) / 2, 0),
    // Up is negative on the screen.
    angle: atan2(leg.dx, -leg.dy),
  );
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
