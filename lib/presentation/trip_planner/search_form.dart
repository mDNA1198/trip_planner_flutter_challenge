import 'package:material_ui/material_ui.dart';

import '../widgets/city_field.dart';
import 'trip_planner_state.dart';

/// Departure and destination fields, with buttons to swap them and to search.
class SearchForm extends StatelessWidget {
  const SearchForm({
    super.key,
    required this.data,
    required this.onDepartureChanged,
    required this.onDestinationChanged,
    required this.onSwap,
    required this.onSearch,
  });

  final TripData data;
  final ValueChanged<String?> onDepartureChanged;
  final ValueChanged<String?> onDestinationChanged;
  final VoidCallback onSwap;
  final VoidCallback onSearch;

  void _swap() {
    // Otherwise the field being edited would offer suggestions for the city it
    // receives.
    FocusManager.instance.primaryFocus?.unfocus();
    onSwap();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 4,
          children: [
            Expanded(
              child: Column(
                spacing: 12,
                children: [
                  CityField(
                    label: 'From',
                    semanticLabel: 'Departure city',
                    icon: Icons.trip_origin,
                    cities: data.cities,
                    selected: data.departure,
                    onChanged: onDepartureChanged,
                  ),
                  CityField(
                    label: 'To',
                    semanticLabel: 'Destination city',
                    icon: Icons.place_outlined,
                    cities: data.cities,
                    selected: data.destination,
                    onChanged: onDestinationChanged,
                    errorText: data.hasSameCity
                        ? 'Choose two different cities'
                        : null,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Swap departure and destination',
              icon: const Icon(Icons.swap_vert),
              onPressed: data.canSwap ? _swap : null,
            ),
          ],
        ),
        FilledButton(
          onPressed: data.canSearch ? onSearch : null,
          child: const Text('Find cheapest route'),
        ),
      ],
    );
  }
}
