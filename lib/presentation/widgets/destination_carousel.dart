import 'package:material_ui/material_ui.dart';

import '../../domain/entities/city.dart';
import '../trip_planner/trip_planner_state.dart';
import 'city_image.dart';

/// Destinations to browse by swiping. Tapping one chooses it.
class DestinationCarousel extends StatelessWidget {
  const DestinationCarousel({
    super.key,
    required this.destinations,
    required this.selected,
    required this.onSelected,
    required this.onRetry,
  });

  final DestinationsState destinations;

  /// Name of the chosen destination, which is marked in the list.
  final String? selected;

  final ValueChanged<String> onSelected;
  final VoidCallback onRetry;

  static const _margin = EdgeInsets.symmetric(horizontal: 20);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Padding(
          padding: _margin,
          child: Semantics(
            header: true,
            child: Text(
              'Destinations',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        switch (destinations) {
          DestinationsLoading() => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading destinations',
              ),
            ),
          ),
          DestinationsError() => Padding(
            padding: _margin,
            child: _LoadError(onRetry: onRetry),
          ),
          DestinationsLoaded(cities: []) => const Padding(
            padding: _margin,
            child: Text('No destinations to show'),
          ),
          DestinationsLoaded(:final cities) => _cards(context, cities),
        },
      ],
    );
  }

  Widget _cards(BuildContext context, List<City> cities) {
    // A horizontal list needs a height, and the name grows with the user's
    // text size.
    final nameHeight = MediaQuery.textScalerOf(context).scale(24) + 24;
    return SizedBox(
      height: _DestinationCard.imageHeight + nameHeight,
      // Built lazily, so a large dataset does not load every picture at once.
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: _margin,
        itemCount: cities.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final city = cities[index];
          return _DestinationCard(
            city: city,
            isSelected: city.name == selected,
            onTap: () => onSelected(city.name),
          );
        },
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Destinations can’t be shown right now. '
          'You can still search for a route.',
        ),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.city,
    required this.isSelected,
    required this.onTap,
  });

  static const _width = 204.0;

  /// Keeps the 3:2 shape of the supplied pictures.
  static const imageHeight = _width * 2 / 3;

  final City city;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Merged with the tap below, so the card is a single button.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        onTapHint: 'choose as destination',
        child: SizedBox(
          width: _width,
          child: Material(
            color: colors.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isSelected ? colors.primary : colors.outlineVariant,
                width: 2,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: imageHeight,
                    child: CityImage(url: city.imageUrl),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          city.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
