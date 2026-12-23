import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/trip_route.dart';
import '../map/label_placement.dart';
import '../map/map_tile_source.dart';
import '../map/route_geometry.dart';
import 'panel.dart';

/// The cheapest route on a map: a marker per stop, and a line with an arrow
/// per leg.
class RouteMap extends StatelessWidget {
  const RouteMap({super.key, required this.route, required this.tiles});

  final TripRoute route;
  final MapTileSource tiles;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Padding(
        // Keeps the panel's outline visible.
        padding: const EdgeInsets.all(1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: LayoutBuilder(
            builder: (context, constraints) => _FittedMap(
              // The camera is fitted when a map is created, so another route or
              // another width, such as after a rotation, gets a new map.
              key: ValueKey((route, constraints.maxWidth)),
              route: route,
              tiles: tiles,
              width: constraints.maxWidth,
            ),
          ),
        ),
      ),
    );
  }
}

/// Below 0, where the whole world is 256 pixels wide, because a route can go
/// most of the way around it and a small phone still has to show all of it.
const _minZoom = -1.0;

class _FittedMap extends StatefulWidget {
  const _FittedMap({
    super.key,
    required this.route,
    required this.tiles,
    required this.width,
  });

  static const height = 280.0;

  final TripRoute route;
  final MapTileSource tiles;
  final double width;

  @override
  State<_FittedMap> createState() => _FittedMapState();
}

class _FittedMapState extends State<_FittedMap> {
  /// Kept here so a rebuild does not open another connection. The tile layer
  /// disposes it.
  late final _tileProvider = widget.tiles.createTileProvider();
  late final _geometry = RouteGeometry.of(widget.route);
  late final _initialCamera = _fitCamera();
  var _hasFailedTiles = false;

  /// Whether part of the route can be out of view, so that the user needs to
  /// move the map.
  var _isZoomedIn = false;

  /// Calculated here, because `MapOptions.initialCameraFit` is only applied
  /// after the first frame. Until then the map would load tiles for a default
  /// place that is never shown, and report them as missing if they fail.
  MapCamera _fitCamera() =>
      CameraFit.coordinates(
        coordinates: _geometry.points,
        // Room for the markers, and for the attribution below them.
        padding: const EdgeInsets.fromLTRB(32, 32, 32, 44),
        // Stops close together, or at the same place, still need some
        // surroundings to be recognisable.
        maxZoom: 10,
        minZoom: _minZoom,
      ).fit(
        MapCamera(
          crs: const Epsg3857(),
          center: _geometry.points.first,
          zoom: 0,
          rotation: 0,
          // Without it, the fit does not go below 0.
          minZoom: _minZoom,
          nonRotatedSize: Size(widget.width, _FittedMap.height),
        ),
      );

  void _onTileError(TileImage _, Object _, StackTrace? _) {
    // Usually many tiles fail together, and one message covers them all.
    if (mounted && !_hasFailedTiles) setState(() => _hasFailedTiles = true);
  }

  void _onCameraMoved(MapCamera camera, bool _) {
    // Zooming back out by hand rarely ends at exactly the first zoom level.
    final isZoomedIn = camera.zoom > _initialCamera.zoom + 0.1;
    if (isZoomedIn != _isZoomedIn) setState(() => _isZoomedIn = isZoomedIn);
  }

  String get _description {
    final TripRoute(:from, :to, :legs) = widget.route;
    final changes = [for (final leg in legs.skip(1)) leg.from];
    final via = changes.isEmpty ? '' : ', by way of ${changes.join(', ')}';
    return 'Map of the route from $from to $to$via.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          // The map's gestures would make it sound like a button.
          excludeSemantics: true,
          image: true,
          label: '$_description Map data ${widget.tiles.credit}',
          child: SizedBox(
            height: _FittedMap.height,
            child: _buildMap(theme.colorScheme),
          ),
        ),
        if (_hasFailedTiles)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Text(
              'Some of the map background could not be loaded. '
              'The route itself is complete.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMap(ColorScheme colors) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: _initialCamera.center,
        initialZoom: _initialCamera.zoom,
        minZoom: _minZoom,
        maxZoom: 18,
        backgroundColor: colors.surfaceContainerLow,
        backgroundGridOptions: PlaceholderGridOptions(
          color: colors.outlineVariant,
        ),
        onPositionChanged: _onCameraMoved,
        interactionOptions: InteractionOptions(
          // While the whole route is visible, one finger scrolls the page, so
          // the page never gets stuck on the map. Zoomed in, it moves the map.
          // The mouse wheel always scrolls the page.
          flags:
              InteractiveFlag.pinchZoom |
              InteractiveFlag.pinchMove |
              InteractiveFlag.doubleTapZoom |
              (_isZoomedIn ? InteractiveFlag.drag : InteractiveFlag.none),
          // Otherwise the map takes the keyboard focus when it appears.
          keyboardOptions: const KeyboardOptions.disabled(),
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: widget.tiles.urlTemplate,
          userAgentPackageName: widget.tiles.userAgentPackageName,
          tileProvider: _tileProvider,
          errorTileCallback: _onTileError,
        ),
        PolylineLayer(
          // Off, because it fails on longitudes beyond 180°. It only saves
          // work for lines with very many points.
          cullingMargin: null,
          polylines: [
            for (final line in _geometry.lines)
              Polyline(points: line, strokeWidth: 3, color: colors.primary),
          ],
        ),
        _RouteMarkers(_geometry),
        SimpleAttributionLayer(
          backgroundColor: colors.surfaceContainerLow,
          foregroundColor: colors.onSurface,
          // Large text would otherwise cover the lowest stops of the route.
          builder: (_) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              widget.tiles.credit,
              style: const TextStyle(fontSize: 11, height: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

/// The stops with their names, and an arrow on each leg that shows which way it
/// is flown.
class _RouteMarkers extends StatelessWidget {
  const _RouteMarkers(this.geometry);

  /// On a shorter leg, the arrow would touch the stops at its ends.
  static const _minLegLength = 44.0;

  /// Space at the bottom of the map that is left to the attribution.
  static const _creditHeight = 32.0;

  final RouteGeometry geometry;

  @override
  Widget build(BuildContext context) {
    // Rebuilds with every camera movement, because zooming in makes room for
    // more arrows and names.
    final camera = MapCamera.of(context);
    bool hasRoom(List<LatLng> line) =>
        (camera.projectAtZoom(line.last) - camera.projectAtZoom(line.first))
            .distance >=
        _minLegLength;

    final RouteGeometry(:stops, :lines, :arrows) = geometry;
    // The ends of the trip matter most: they are drawn on top, and choose the
    // place of their name first.
    final byImportance = [
      stops.first,
      stops.last,
      ...stops.sublist(1, stops.length - 1),
    ];
    final visibleArrows = [
      for (final (index, arrow) in arrows.indexed)
        if (arrow != null && hasRoom(lines[index])) arrow,
    ];
    return MarkerLayer(
      markers: [
        // In drawing order: the stops are on top of the arrows, and the ends of
        // the trip on top of the other stops.
        for (final arrow in visibleArrows)
          Marker(
            point: arrow.position,
            width: _DirectionArrow.size,
            height: _DirectionArrow.size,
            child: _DirectionArrow(angle: arrow.angle),
          ),
        for (final stop in byImportance.reversed)
          Marker(
            point: stop.position,
            width: 32,
            height: 32,
            child: _StopMarker(
              city: stop.city,
              isEndpoint: stop == stops.first || stop == stops.last,
            ),
          ),
        ..._nameMarkers(context, camera, byImportance, visibleArrows),
      ],
    );
  }

  List<Marker> _nameMarkers(
    BuildContext context,
    MapCamera camera,
    List<RouteStop> byImportance,
    List<RouteArrow> arrows,
  ) {
    final style = _CityName.styleOf(context);
    final labels = [
      for (final stop in byImportance)
        (
          anchor: camera.latLngToScreenOffset(stop.position),
          size: _CityName.measure(context, stop.city, style),
        ),
    ];
    final places = placeLabels(
      labels,
      area: Rect.fromLTRB(
        0,
        0,
        camera.size.width,
        camera.size.height - _creditHeight,
      ),
      obstacles: [
        for (final label in labels)
          Rect.fromCircle(center: label.anchor, radius: _StopMarker.size / 2),
        for (final arrow in arrows)
          Rect.fromCircle(
            center: camera.latLngToScreenOffset(arrow.position),
            radius: _DirectionArrow.size / 2,
          ),
      ],
      gap: _StopMarker.size / 2 + 3,
    );
    return [
      for (final (index, place) in places.indexed)
        if (place != null)
          Marker(
            point: byImportance[index].position,
            width: place.width,
            height: place.height,
            alignment: Marker.computePixelAlignment(
              width: place.width,
              height: place.height,
              left: labels[index].anchor.dx - place.left,
              top: labels[index].anchor.dy - place.top,
            ),
            child: _CityName(byImportance[index].city, style),
          ),
    ];
  }
}

/// A stop's name, on a background that keeps it readable on any map.
class _CityName extends StatelessWidget {
  const _CityName(this.city, this.style);

  static const _padding = EdgeInsets.symmetric(horizontal: 6, vertical: 2);
  static const _maxWidth = 140.0;

  final String city;
  final TextStyle style;

  static TextStyle styleOf(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTextStyle.of(context).style
        .merge(theme.textTheme.labelMedium)
        .copyWith(
          color: theme.colorScheme.onSurface,
          // Text does this by itself, but the size is measured without it.
          fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
        );
  }

  /// Limited, so that large text leaves something of the map to see. The names
  /// are also in the list of legs, in full size.
  static TextScaler _scalerOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);

  /// The size has to be known before a place can be chosen.
  static Size measure(BuildContext context, String city, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: city, style: style),
      textDirection: Directionality.of(context),
      textScaler: _scalerOf(context),
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: _maxWidth - _padding.horizontal);
    final size = _padding.inflateSize(painter.size);
    painter.dispose();
    return Size(size.width.ceilToDouble(), size.height.ceilToDouble());
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: _padding,
        child: Text(
          city,
          style: style,
          textScaler: _scalerOf(context),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _DirectionArrow extends StatelessWidget {
  const _DirectionArrow({required this.angle});

  static const size = 22.0;

  /// Clockwise from north, in radians.
  final double angle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Transform.rotate(
      angle: angle,
      child: Icon(
        Icons.navigation,
        size: size,
        color: colors.primary,
        // An outline, so the arrow stands out from its own line.
        shadows: [
          for (final offset in const [
            Offset(-1.5, 0),
            Offset(1.5, 0),
            Offset(0, -1.5),
            Offset(0, 1.5),
          ])
            Shadow(color: colors.surfaceContainerLow, offset: offset),
        ],
      ),
    );
  }
}

/// Marked as in the list of legs: filled where the trip starts and ends, open
/// where the traveller changes flights. A tap shows the city's name, for when
/// there is no room to write it or it is shortened.
class _StopMarker extends StatelessWidget {
  const _StopMarker({required this.city, required this.isEndpoint});

  /// Of the visible mark. The area to tap is larger.
  static const size = 16.0;

  final String city;
  final bool isEndpoint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: city,
      triggerMode: TooltipTriggerMode.tap,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isEndpoint ? colors.primary : colors.surfaceContainerLow,
            border: Border.all(color: colors.primary, width: 3),
          ),
        ),
      ),
    );
  }
}
