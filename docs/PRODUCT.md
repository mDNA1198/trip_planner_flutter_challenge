# Product

## Goal

Help a user choose a departure and a destination, see the cheapest way to get there, and browse destinations in a swipeable carousel. "Most convenient" in the brief means **lowest total price**.

## Core requirements

| ID | Requirement | Accepted when |
|---|---|---|
| C1 | Fetch and parse `GET /connections` | Valid data becomes domain objects; bad payloads produce a clear error, not a crash |
| C2 | Select any departure and any destination in the data | Every city is selectable, including pairs with no direct connection |
| C3 | Find the cheapest route, direct or multi-leg | Result matches a brute-force check on random datasets |
| C4 | Ordered legs and total price on the same screen | Both appear together, and the total equals the sum of the legs |
| C5 | Map of the selected route | Every leg is drawn from supplied coordinates and the camera fits the route |
| C6 | No route is communicated clearly | A distinct message naming both cities, separate from errors |

## Functional UI

| ID | Requirement | Accepted when |
|---|---|---|
| U1 | Swipeable destination carousel | Card shows city and image from `GET /cities`; tapping it fills the destination |
| U2 | Route search | Clear departure and destination inputs |
| U3 | Results | Ordered legs, per-leg details, prominent total |
| U4 | Map | See C5 |
| U5 | States | Loading, empty, error and no route are each visible and tested |

## Bonus

| ID | Requirement |
|---|---|
| B1 | Autocomplete city fields |
| B2 | Light polish: transitions, travel theme, illustrations |
| B3 | Retry and pull-to-refresh |

## Non-functional

| ID | Requirement |
|---|---|
| N1 | Configurable base URL through `--dart-define` |
| N2 | SOLID, with separate data, domain and presentation layers |
| N3 | Latest stable Flutter and Dart |
| N4 | TDD, with meaningful tests for route finding and parsing; widget tests for key screens |
| N5 | Works with unseen datasets |
| N6 | `flutter analyze` and `flutter test` pass |
| N7 | Every dependency can be justified |

## Edge cases

The agreed behaviour is in [DECISIONS.md](DECISIONS.md).

- A multi-leg route is cheaper than the direct flight
- Cycles, disconnected cities, and several connections for the same pair
- Connections are one-way
- Equal total price: fewer legs wins
- Departure equals destination: ask for two different cities
- City with only incoming or only outgoing connections
- Empty connection list
- Integer prices, prices with up to two decimals, zero prices
- Invalid records are skipped with a notice: negative, missing or non-numeric values, more than two decimals, out-of-range coordinates
- `/cities` fails, or disagrees with `/connections`: search must still work
- Image fails to load: show a placeholder
- Map tiles unavailable: the route is still drawn
- Leg crossing the 180° meridian

## Out of scope

Booking, accounts, dates and schedules, currency conversion, changes to the API.

## Submission

- Complete project as a ZIP or GitHub repository
- Short note: architecture, decisions, algorithm and complexity, trade-offs, improvements
- Confirmation that analysis and tests pass
- API base URL, if not the default
