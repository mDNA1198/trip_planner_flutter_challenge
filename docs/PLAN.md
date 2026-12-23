# Development plan

IDs such as C3 refer to [PRODUCT.md](PRODUCT.md). Each submilestone is one pull request into `pre-prod`; see [WORKFLOW.md](WORKFLOW.md).

A submilestone is done when its tests were written first, `dart format`, `flutter analyze` and `flutter test` are clean, and its box is ticked in the same pull request.

## M0: Planning and baseline
- [x] Requirements, architecture, verified API contract
- [x] Data, behaviour and process decisions
- [x] Initial commit on `main`

## M1: Foundation
- [x] **M1.1 App shell (N1, N2):** agreed packages, folder structure, `API_BASE_URL` configuration, demo counter removed
- [x] **M1.2 Android setup:** network permission for release builds, app reaches the API from the emulator

## M2: Route finding
- [x] **M2.1 Entities (N2):** cities, coordinates, connections, price in whole cents, route total
- [x] **M2.2 Cheapest route (C3, C6):** direct, multi-leg, multi-leg cheaper than direct, ties, cycles, repeated pairs, one-way, no route
- [x] **M2.3 Correctness proof (C3, N5):** seeded random graphs compared with exhaustive search

## M3: Data
- [x] **M3.1 Parsing (C1, N5):** connections and cities, decimal prices, invalid records skipped and counted
- [x] **M3.2 API access (C1):** client with timeout and typed failures, repository, image URL resolution

## M4: Search and results
- [x] **M4.1 Screen state (C2, U5, B3):** load, empty, error, retry, selection, result, no route; `/cities` failure leaves search usable
- [x] **M4.2 Search form (U2, B1):** autocomplete fields, search button, same-city message
- [x] **M4.3 Results and status views (U3, U5, C4, C6):** ordered legs, total, skipped-data notice
- [x] **M4.4 Carousel (U1):** images, placeholder, tap fills the destination

## M5: Map
- [x] **M5.1 Route on map (C5, U4):** markers, a line per leg, camera fitted, attribution
- [x] **M5.2 Map edge cases (C5):** 180° meridian, tile failure

## M6: Polish and submission
- [x] **M6.1 Polish (B2, B3):** theme, transitions, pull-to-refresh, accessibility labels
- [x] **M6.2 Submission (N6, N7):** run against a second dataset, README with setup, architecture, algorithm, complexity, trade-offs, improvements and how AI was used

## M7: Architecture review
- [x] **M7.1 Flight network (N2):** rules about connections and invalid data moved out of the Cubit
- [x] **M7.2 Map tile source (N2):** tile address, credit and app identifier configured in `app/`
- [x] **M7.3 Folder dependencies (N2):** `widgets/` no longer depends on the screen, import rules checked by a test
- [x] **M7.4 Failures without HTTP (N2):** the status code stays in the data layer

## M8: Test review
- [x] **M8.1 Coverage (N4):** tests for every line and branch that can be executed
- [x] **M8.2 Manual tests (N4, N5):** recorded in [MANUAL_TESTS.md](MANUAL_TESTS.md), with fixes for map tiles loaded for a place that is never shown (C5) and for names that differ only in case (C2)

## M9: Owner testing
- [x] **M9.1 Fixes (C5, U1):** one finger moves a zoomed-in map, the chosen departure is left out of the carousel
- [x] **M9.2 Large dataset (C3, N5):** generated data with 2,500 connections, search compared with a second algorithm, lists checked with 3,000 cities

If time runs short, cut the B2 work in M6.1 first, then pull-to-refresh. Do not cut tests or the README.

## M10: Improvements after owner testing
- [x] **M10.1 Route direction (C5):** an arrow on every leg shows which way it is flown
- [x] **M10.2 City names on the map (C5):** every stop is named where there is room
- [x] **M10.3 Swap button (U2):** exchanges the chosen departure and destination
- [x] **M10.4 Small improvements (B1, B2):** scroll to top button, elevated app bar, "No such city" while typing

## Risks

| Risk | Response |
|---|---|
| Supplied data never makes an indirect route beat a direct one | Covered by our own fixtures in M2.2 and random graphs in M2.3 |
| Los Angeles to Tokyo crosses the 180° meridian | Dedicated work in M5.2 |
| Only Android can be built on the dev machine | State in the README that other platforms were not tested |
| Public map tiles need internet and have a usage policy | Draw the route independently of tiles; show attribution |
