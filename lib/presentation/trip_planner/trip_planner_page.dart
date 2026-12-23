import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/search_form.dart';
import 'trip_planner_cubit.dart';
import 'trip_planner_state.dart';

/// The app's single screen. Search, results, carousel and map all live here
/// because the brief asks for the route, its price and the map together.
class TripPlannerPage extends StatelessWidget {
  const TripPlannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip Planner')),
      body: SafeArea(
        child: BlocBuilder<TripPlannerCubit, TripPlannerState>(
          builder: (context, state) => switch (state) {
            TripPlannerLoaded() => _LoadedView(state),
            _ => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

class _LoadedView extends StatelessWidget {
  const _LoadedView(this.state);

  final TripPlannerLoaded state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TripPlannerCubit>();
    // Not a lazy list: that would drop half-typed text when the form scrolls
    // out of view.
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          _Section(
            child: SearchForm(
              data: state.data,
              onDepartureChanged: cubit.selectDeparture,
              onDestinationChanged: cubit.selectDestination,
              onSearch: cubit.search,
            ),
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
