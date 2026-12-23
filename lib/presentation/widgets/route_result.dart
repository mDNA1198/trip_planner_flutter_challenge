import 'package:material_ui/material_ui.dart';

import '../../domain/entities/connection.dart';
import '../../domain/entities/trip_route.dart';
import '../formatting/price_text.dart';
import 'panel.dart';

/// The cheapest route: its total price and every leg in travel order.
class RouteResult extends StatelessWidget {
  const RouteResult({super.key, required this.route});

  final TripRoute route;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Summary(route),
            const SizedBox(height: 20),
            for (final (index, leg) in route.legs.indexed)
              Semantics(
                container: true,
                excludeSemantics: true,
                label:
                    'Flight ${index + 1} of ${route.legs.length}: '
                    '${leg.from} to ${leg.to}, price ${priceText(leg.price)}',
                child: _LegRow(leg, isFirst: index == 0),
              ),
            Semantics(
              container: true,
              excludeSemantics: true,
              label: 'Arrival in ${route.to}',
              child: _Stop(
                isEndpoint: true,
                child: Text(route.to, style: _cityStyle(context)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle? _cityStyle(BuildContext context) =>
    Theme.of(context).textTheme.titleMedium;

class _Summary extends StatelessWidget {
  const _Summary(this.route);

  final TripRoute route;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final legCount = route.legs.length;
    final flights = legCount == 1 ? '1 flight' : '$legCount flights';
    final total = priceText(route.totalPrice);
    return Semantics(
      container: true,
      excludeSemantics: true,
      // Read aloud when it appears, away from the button that was pressed.
      liveRegion: true,
      label:
          'Cheapest route from ${route.from} to ${route.to}: '
          '$flights, total price $total',
      // Wraps, so a long total moves to its own line instead of overflowing.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 16,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cheapest route', style: theme.textTheme.titleLarge),
              Text(flights, style: muted),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Total price', style: muted),
              Text(
                total,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegRow extends StatelessWidget {
  const _LegRow(this.leg, {required this.isFirst});

  final Connection leg;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Stop(
      isEndpoint: isFirst,
      hasNext: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            Text(leg.from, style: _cityStyle(context)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    'Flight to ${leg.to}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(priceText(leg.price), style: theme.textTheme.titleSmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A city on the route line: filled where the trip starts and ends, open where
/// the traveller changes flights.
class _Stop extends StatelessWidget {
  const _Stop({
    required this.isEndpoint,
    this.hasNext = false,
    required this.child,
  });

  final bool isEndpoint;
  final bool hasNext;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    // Gives the line the height of the text next to it.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isEndpoint ? color : null,
                  border: Border.all(color: color, width: 2),
                ),
              ),
              if (hasNext) Expanded(child: Container(width: 2, color: color)),
            ],
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
