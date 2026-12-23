import 'package:material_ui/material_ui.dart';

import '../trip_planner/trip_planner_state.dart';
import 'city_field.dart';

/// Departure and destination fields with the button that starts the search.
class SearchForm extends StatelessWidget {
  const SearchForm({
    super.key,
    required this.data,
    required this.onDepartureChanged,
    required this.onDestinationChanged,
    required this.onSearch,
  });

  final TripData data;
  final ValueChanged<String?> onDepartureChanged;
  final ValueChanged<String?> onDestinationChanged;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
          errorText: data.hasSameCity ? 'Choose two different cities' : null,
        ),
        FilledButton(
          onPressed: data.canSearch ? onSearch : null,
          child: const Text('Find cheapest route'),
        ),
      ],
    );
  }
}
