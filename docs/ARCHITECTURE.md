# Architecture

Decisions behind this design are in [DECISIONS.md](DECISIONS.md), and the API contract is in [API.md](API.md).

## Layers

```
presentation  ->  domain  <-  data
```

```
lib/
  main.dart                 entry point
  app/                      composition root, config, map tiles, theme
  domain/
    entities/               City, Coordinates, Price, Connection, TripRoute
    repositories/           abstract TripRepository, LoadedRecords, TripDataFailure
    services/               FlightNetwork, RouteFinder (interface), DijkstraRouteFinder
  data/
    api/                    HTTP client wrapper: timeout, failures, image URLs
    models/                 JSON parsing and validation
    repositories/           ApiTripRepository
  presentation/
    trip_planner/           state holder, state classes, screen, search form, carousel
    map/                    where to draw a route and its names, and where map tiles come from
    widgets/                city field, result, map, status views; independent of the screen
test/                       mirrors lib/, plus fixtures/
tool/                       generator for the large test dataset
```

- **Domain** is pure Dart, so route finding is tested without Flutter or HTTP.
- **Data** turns JSON into domain objects and exceptions into typed failures.
- **Presentation** depends on domain interfaces only. Concrete classes are wired by constructor injection in `app/`.
- Widgets that need the screen's state live next to it in `trip_planner/`, so `widgets/` never imports the screen.

`test/architecture_test.dart` checks these import rules.

## Data flow

1. Startup loads connections and builds a `FlightNetwork` from them. It knows the city names, the reachable destinations and the cheapest routes, so the Cubit only manages the screen's state.
2. `/cities` supplies carousel images. If it fails, search still works.
3. Choosing two cities runs `RouteFinder` locally and yields a route, or no route.
4. One screen renders the legs, total and map from the same `TripRoute`.

## Route finding

Dijkstra's algorithm over a directed graph: cities are nodes, connections are edges, price is the weight.

- Build an adjacency list once per dataset.
- Use a priority queue ordered by total price, then number of legs.
- Skip stale queue entries, and stop when the destination is removed from the queue.
- Store the incoming connection per city to rebuild the ordered legs.

Complexity with V cities and E connections: O(E log E) time per search in the worst case, O(V + E) space for the graph plus O(E) for the queue.

Dijkstra requires non-negative weights, so negative prices must be rejected during parsing.

Prices are held as integer cents, which avoids floating-point drift in sums and ties. A price with more than two decimals is an invalid record.

**Correctness check:** a property test compares results with an exhaustive search on small, seeded random graphs. On the generated dataset with 2,500 connections, which is too large for that, results are compared with Bellman-Ford.

## Dependencies

Versions are the latest on pub.dev on 2026-12-22.

| Package | Version | Why |
|---|---|---|
| `http` | 1.7.0 | Two GET requests do not need a larger client |
| `flutter_bloc` | 9.1.4 | Cubit gives explicit states that are testable without widgets |
| `flutter_map` | 8.4.0 | Map without an API key |
| `latlong2` | 0.10.1 | Coordinate type required by `flutter_map` |
| `flutter_svg` | 2.6.0 | City images are SVG, which `Image.network` cannot decode |
| `collection` | 1.19.1 | Maintained `PriorityQueue` |
| `material_ui` | 1.14.0 | Material widgets, which the generated project imports from this package |

No packages for dependency injection, routing, code generation or value equality: the app is too small to need them.

## Platform setup needed

- **Android (done):** `INTERNET` is declared in the main manifest, because Flutter only adds it to debug and profile builds. No cleartext setting is needed: `package:http` uses Dart's own sockets on Android, which do not apply the platform's cleartext policy. Checked on an API 37 emulator.
- **macOS:** add the `network.client` entitlement; only `network.server` is present, in debug.
- **iOS:** `Info.plist` has no App Transport Security entry. Check whether local HTTP needs one, especially on a physical device.
- **Image URLs:** `/cities` returns relative paths, so resolve them against the configured base URL.

## Testing

| Level | Covers |
|---|---|
| Unit, domain | Cheapest route, ties, cycles, no route, random-graph comparison |
| Unit, data | Valid and malformed JSON, HTTP errors, timeouts |
| Unit, state | Every state transition, retry |
| Widget | Search, results, carousel prefill, each status view |
| Manual | Real API and map on the Android emulator, faulty servers and unusual data; see [MANUAL_TESTS.md](MANUAL_TESTS.md) |
