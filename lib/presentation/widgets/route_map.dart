import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/trip_route.dart';
import '../map/route_geometry.dart';
import 'panel.dart';

/// The cheapest route on a map: a marker per stop and a line per leg.
class RouteMap extends StatelessWidget {
  const RouteMap({
    super.key,
    required this.route,
    required this.createTileProvider,
  });

  final TripRoute route;

  /// Supplies the background tiles. A function, because each map closes its
  /// provider when it is removed.
  final TileProvider Function() createTileProvider;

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
              createTileProvider: createTileProvider,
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
    required this.createTileProvider,
  });

  final TripRoute route;
  final TileProvider Function() createTileProvider;

  @override
  State<_FittedMap> createState() => _FittedMapState();
}

class _FittedMapState extends State<_FittedMap> {
  /// Kept here so a rebuild does not open another connection. The tile layer
  /// disposes it.
  late final _tileProvider = widget.createTileProvider();
  late final _geometry = RouteGeometry.of(widget.route);
  var _hasFailedTiles = false;

  void _onTileError(TileImage _, Object _, StackTrace? _) {
    // Usually many tiles fail together, and one message covers them all.
    if (mounted && !_hasFailedTiles) setState(() => _hasFailedTiles = true);
  }

  String get _description {
    final TripRoute(:from, :to, :legs) = widget.route;
    final changes = [for (final leg in legs.skip(1)) leg.from];
    return [
      'Map of the route from $from to $to',
      if (changes.isNotEmpty) 'by way of ${changes.join(', ')}',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          // Keeps the credit apart, which has to stay readable by itself.
          explicitChildNodes: true,
          image: true,
          label: _description,
          child: SizedBox(height: 280, child: _buildMap(theme.colorScheme)),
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
        initialCameraFit: CameraFit.coordinates(
          coordinates: _geometry.points,
          // Room for the markers, and for the attribution below them.
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 44),
          // Stops close together, or at the same place, still need some
          // surroundings to be recognisable.
          maxZoom: 10,
          minZoom: _minZoom,
        ),
        minZoom: _minZoom,
        maxZoom: 18,
        backgroundColor: colors.surfaceContainerLow,
        backgroundGridOptions: PlaceholderGridOptions(
          color: colors.outlineVariant,
        ),
        interactionOptions: const InteractionOptions(
          // One finger, or the mouse wheel, scrolls the page instead of the
          // map. Moving the map takes two fingers.
          flags:
              InteractiveFlag.pinchZoom |
              InteractiveFlag.pinchMove |
              InteractiveFlag.doubleTapZoom,
          // Otherwise the map takes the keyboard focus when it appears.
          keyboardOptions: KeyboardOptions.disabled(),
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          // OpenStreetMap requires apps to identify themselves.
          userAgentPackageName: 'com.example.trip_planner_flutter_challenge',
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
        // The description of the map already names every stop, in travel order.
        ExcludeSemantics(
          child: MarkerLayer(
            markers: [
              for (final (index, stop) in _geometry.stops.indexed)
                Marker(
                  point: stop.position,
                  width: 32,
                  height: 32,
                  child: _StopMarker(
                    city: stop.city,
                    isEndpoint:
                        index == 0 || index == _geometry.stops.length - 1,
                  ),
                ),
            ],
          ),
        ),
        SimpleAttributionLayer(
          backgroundColor: colors.surfaceContainerLow,
          foregroundColor: colors.onSurface,
          // Large text would otherwise cover the lowest stops of the route.
          builder: (_) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: const Text(
              '© OpenStreetMap contributors',
              style: TextStyle(fontSize: 11, height: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

/// Marked as in the list of legs: filled where the trip starts and ends, open
/// where the traveller changes flights. A tap shows the city's name.
class _StopMarker extends StatelessWidget {
  const _StopMarker({required this.city, required this.isEndpoint});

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
          width: 16,
          height: 16,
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
