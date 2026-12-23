# Trip Planner

A Flutter app that finds the cheapest flight route between two cities, direct or with changes, and shows its legs, total price and map on one screen. Destinations can be browsed in a swipeable carousel.

**Only Android was tested**, on an API 37 emulator. The iOS, web and desktop folders are as Flutter generated them and were not built or run.

## Run it

You need Flutter 3.50.4 or later (Dart 3.14.4), an Android emulator or device, and Python 3 for the API.

**1. Start the API** in the `api` directory supplied with the challenge. It is also inside `TUI Challenge.zip` in this repository.

```bash
python3 simple_server.py
```

**2. Start the app** from this repository:

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

| App runs on | `API_BASE_URL` |
|---|---|
| Android emulator | `http://10.0.2.2:8000`, the emulator's address for your computer |
| Physical device (not tested) | `http://<your computer's LAN IP>:8000`, on the same network |
| Not set | `http://localhost:8000`, which does **not** work on the emulator |

The address is fixed when the app is built, so a release build needs it too:

```bash
flutter build apk --release --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

The map background needs internet access. Without it the route is still drawn.

**3. Run the checks:**

```bash
flutter analyze
flutter test
```

To try other data, use a copy of the `api` directory with a different `connections.json`, such as [test/fixtures/second_dataset.json](test/fixtures/second_dataset.json), and pull the page down to refresh.

[test/fixtures/large_dataset.json](test/fixtures/large_dataset.json) has 2,500 connections between 179 cities. The prices are invented. To generate another size:

```bash
dart run tool/generate_large_dataset.dart 3000 /path/to/api/connections.json
```

## Architecture

```
presentation  ->  domain  <-  data
```

- **Domain** (`lib/domain`): cities, prices, connections, routes and the route search. Pure Dart, without Flutter, HTTP or JSON.
- **Data** (`lib/data`): calls the API, validates its JSON and turns errors into typed failures.
- **Presentation** (`lib/presentation`): one screen, one Cubit and small widgets. It knows only the domain's interfaces.
- **App** (`lib/app`): configuration, theme, and the place where the parts are connected.

The screen's states are sealed classes, so the compiler checks that loading, empty, error, result and no route are all handled. The reason for each package is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Cheapest route

The search uses **Dijkstra's algorithm**. Cities are nodes, one-way connections are edges, and the price is the weight. A priority queue always continues with the cheapest arrival so far, so the search can stop when it reaches the destination. At equal prices, the route with fewer flights wins.

For V cities and E connections:

| | Cost |
|---|---|
| One search | O(E log E) time in the worst case |
| Memory | O(V + E) for the graph and O(E) for the queue |

- Dijkstra needs prices that are not negative, so parsing rejects negative ones.
- Prices are whole cents. Decimal rounding errors could otherwise decide a tie.

## Decisions and trade-offs

| Decision | Trade-off |
|---|---|
| Invalid records are skipped, with a notice | The app stays usable, but a skipped flight could have been the cheapest |
| Connections are one-way | Return prices differ in the data, so a return flight is never assumed |
| `/cities` is only needed for the carousel | If it fails, searching still works |
| Searching starts from a button | One more tap, but no result appears while the user is still choosing |
| One finger on the map scrolls the page, and moves the map only when it is zoomed in | The page does not get stuck on the map, but the same gesture does two things |
| All data is loaded at once | The API has no paging, and the cheapest route needs every connection. Lists only build what is near the screen |
| A refresh keeps the search, and a failed one keeps the old data | The data can be older than it looks, so a message says that the refresh failed |
| OpenStreetMap tiles | No API key, but the public server is not meant for heavy production use |
| No currency | The API does not supply one |

All decisions are in [docs/DECISIONS.md](docs/DECISIONS.md).

## Test results

On 2026-12-23, with Flutter 3.50.4:

- `flutter analyze`: no issues
- `flutter test`: 347 passed
- `flutter test --coverage --branch-coverage`: every line and branch that can be executed is covered
- Manual tests: 79 cases, including faulty servers and unusual data, recorded in [docs/MANUAL_TESTS.md](docs/MANUAL_TESTS.md)

The tests cover the route search, parsing, API failures, every screen state, the map, refresh and accessibility labels. One test compares the search with an exhaustive search on 1,500 random graphs, and another with Bellman-Ford on 2,500 generated connections. Tests were written before the code they describe, which the commit history shows.

A release build was checked on the Android emulator with two datasets. It reached the API and loaded the map.

| Dataset | Search | Result |
|---|---|---|
| Supplied | London to Sydney | 320, 2 flights |
| Supplied | New York to Cape Town | 570, 4 flights, across the 180° meridian |
| Supplied | Porto to London | No route |
| Second | Berlin to Athens | 110.49 through Vienna, cheaper than the direct flight for 180 |
| Second | Vienna to Nairobi | 300 direct, although a detour costs the same |
| Second | Auckland to Honolulu | 410.25, across the 180° meridian |
| Second | Berlin to Reykjavík | No route |
| Second | Any | Notice that one invalid record was left out |

Large text (200%), a 320 x 568 dp screen, landscape and reduced motion were checked on the emulator with a debug build. Screen reader labels were checked in Android's accessibility tree, not by listening to TalkBack.

## Possible improvements

- Test on iOS, the web and physical devices
- Keep the last data on the device, so the app works offline
- Offer alternatives, such as the route with the fewest flights
- Draw flights as curved great-circle lines
- Use a map tile service meant for production
- Add automated end-to-end tests, and run all checks on every pull request
- Translate the texts, and format prices for the user's region

## How AI was used

**Claude Code** was the only AI tool. It wrote the code, tests and documentation from my requirements and decisions.

I made the decisions recorded in [docs/DECISIONS.md](docs/DECISIONS.md), reviewed every pull request before merging it, asked for changes, and tried the app on the emulator myself.

The files that guided the AI are part of the repository:

- [CLAUDE.md](CLAUDE.md): working rules, such as writing tests first and never hard-coding cities
- [docs/PRODUCT.md](docs/PRODUCT.md), [docs/PLAN.md](docs/PLAN.md) and [docs/WORKFLOW.md](docs/WORKFLOW.md): requirements, milestones and the pull request process
