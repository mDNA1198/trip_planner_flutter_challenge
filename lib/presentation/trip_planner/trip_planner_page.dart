import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/destination_carousel.dart';
import '../widgets/fade_in.dart';
import '../widgets/load_failure_view.dart';
import '../widgets/panel.dart';
import '../widgets/route_map.dart';
import '../widgets/route_result.dart';
import '../widgets/search_form.dart';
import '../widgets/skipped_data_notice.dart';
import '../widgets/status_message.dart';
import 'trip_planner_cubit.dart';
import 'trip_planner_state.dart';

/// The app's single screen. Search, results, carousel and map all live here
/// because the brief asks for the route, its price and the map together.
class TripPlannerPage extends StatelessWidget {
  const TripPlannerPage({
    super.key,
    this.createTileProvider = NetworkTileProvider.new,
  });

  /// Replaced in tests, which must not request real map tiles.
  final TileProvider Function() createTileProvider;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TripPlannerCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Trip Planner')),
      body: SafeArea(
        child: BlocBuilder<TripPlannerCubit, TripPlannerState>(
          builder: (context, state) => switch (state) {
            TripPlannerLoading() => const _FullScreen(child: _LoadingView()),
            TripPlannerEmpty() => _FullScreen(
              child: StatusMessage(
                icon: Icons.flight_outlined,
                title: 'No flights available',
                message: 'The flight service has no connections right now.',
                actionLabel: 'Check again',
                onAction: cubit.load,
              ),
            ),
            TripPlannerError(:final failure) => _FullScreen(
              child: LoadFailureView(failure: failure, onRetry: cubit.load),
            ),
            TripPlannerLoaded() => _LoadedView(state, createTileProvider),
          },
        ),
      ),
    );
  }
}

/// Centres a message, and lets it scroll if large text makes it too tall.
class _FullScreen extends StatelessWidget {
  const _FullScreen({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(child: SingleChildScrollView(child: child));
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [CircularProgressIndicator(), Text('Loading flights')],
    );
  }
}

class _LoadedView extends StatefulWidget {
  const _LoadedView(this.state, this.createTileProvider);

  final TripPlannerLoaded state;
  final TileProvider Function() createTileProvider;

  @override
  State<_LoadedView> createState() => _LoadedViewState();
}

class _LoadedViewState extends State<_LoadedView> {
  /// Pointers touching the map, by their ID.
  final _mapFingers = <int>{};

  /// With two fingers the map moves and the page holds still. Otherwise the
  /// page would claim a downward move, and scroll or refresh instead.
  bool get _isMovingMap => _mapFingers.length > 1;

  void _onMapTouched(PointerDownEvent event) =>
      setState(() => _mapFingers.add(event.pointer));

  void _onMapReleased(PointerEvent event) {
    // The map can be gone before the finger is lifted.
    _mapFingers.remove(event.pointer);
    if (mounted) setState(() {});
  }

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await context.read<TripPlannerCubit>().refresh();
    final message = switch (outcome) {
      RefreshOutcome.updated => null,
      RefreshOutcome.destinationsFailed =>
        'Flights are up to date, but destinations couldn’t refresh.',
      RefreshOutcome.failed =>
        'Couldn’t refresh. You still see the earlier flights.',
    };
    if (message == null || !messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(onRefresh: _refresh, child: _buildContent(context));
  }

  Widget _buildContent(BuildContext context) {
    final state = widget.state;
    final cubit = context.read<TripPlannerCubit>();
    final skippedCount = state.data.skippedCount;
    // Not a lazy list: that would drop half-typed text when the form scrolls
    // out of view.
    return SingleChildScrollView(
      // Always, because a page that fits the screen can be pulled down as well.
      physics: _isMovingMap
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          if (skippedCount > 0)
            _Section(child: SkippedDataNotice(count: skippedCount)),
          _Section(
            child: SearchForm(
              data: state.data,
              onDepartureChanged: cubit.selectDeparture,
              onDestinationChanged: cubit.selectDestination,
              onSearch: cubit.search,
            ),
          ),
          ...switch (state) {
            TripPlannerReady() => const [],
            TripPlannerResult(:final route) => [
              FadeIn(
                key: ValueKey(route),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 20,
                  children: [
                    _Section(child: RouteResult(route: route)),
                    _Section(
                      child: Listener(
                        onPointerDown: _onMapTouched,
                        onPointerUp: _onMapReleased,
                        onPointerCancel: _onMapReleased,
                        child: RouteMap(
                          route: route,
                          createTileProvider: widget.createTileProvider,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            TripPlannerNoRoute(:final from, :final to) => [
              FadeIn(
                key: ValueKey((from, to)),
                child: _Section(
                  child: Panel(
                    // Read aloud when it appears, away from the button.
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: StatusMessage(
                        icon: Icons.wrong_location_outlined,
                        title: 'No route from $from to $to',
                        message:
                            'None of the available flights connect these '
                            'cities. Try another departure or destination.',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          },
          // Not inside a section: its cards scroll to the edge of the screen.
          DestinationCarousel(
            destinations: state.data.destinations,
            selected: state.data.destination,
            onSelected: cubit.selectDestination,
            onRetry: cubit.loadDestinations,
          ),
        ],
      ),
    );
  }
}

/// Side margins, and a width limit that keeps lines readable on large screens.
class _Section extends StatelessWidget {
  const _Section({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: child,
        ),
      ),
    );
  }
}
