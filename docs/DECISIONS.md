# Development decisions

Accepted decisions guide the code and tests. Never treat an `Open` item as settled.

## Open

None at the moment.

## Accepted

### Data

| ID | Decision | Reason | Consequence |
|---|---|---|---|
| Q4 | Connections are one-way | Return prices differ, and Porto has no departures | A to B never implies B to A |
| Q5 | Skip invalid records, keep the rest and show a notice | One bad record should not break the app | A skipped record could have been on the cheapest route, so the user must be told |
| Q6 | Show prices as plain numbers | The API gives no currency | No currency symbol anywhere |
| Q16 | Store prices as whole cents | Avoids rounding errors in sums and ties | A price with more than two decimals is an invalid record under Q5 |
| Q19 | A city without a usable image is kept and not counted as skipped | The image is decoration; the name is enough to choose the city | The carousel shows a placeholder |

### Behaviour

| ID | Decision | Reason | Consequence |
|---|---|---|---|
| Q7 | Equal prices: the route with fewer legs wins | More convenient trip | The search orders by price, then legs |
| Q8 | Same departure and destination is blocked with a message | A zero-leg trip is not useful | Not reported as "no route" |
| Q9 | Search starts from a button | Clear and predictable | A carousel tap only fills the destination |
| Q10 | The carousel shows cities with an incoming connection, except the chosen departure | Others cannot be reached, and a trip cannot end where it starts | Every city stays available in search |
| – | Changing a city removes the current result | An old route next to newly chosen cities would be misleading | The user searches again, in line with Q9 |
| – | Swapping the cities does not search, and needs two different cities | It is a change of cities like any other, and the way back can have another price or no route | The button is disabled until both cities are chosen |
| – | A fully typed name counts as a choice, in any case. Text that matches no city is explained at once, an incomplete name after leaving the field | Typing should not require an extra tap, and every name is incomplete while typing | The search button stays disabled until both cities are known |
| – | If `/cities` fails, the carousel explains it and has its own retry | Reloading everything would discard the search | Connections are not requested again |
| – | If every connection was skipped, the data is reported as invalid | "No flights" would hide that the API sent some | The error state is shown, with retry |
| – | One finger on the map scrolls the page while the whole route is visible, and moves the map once it is zoomed in. Zooming takes two fingers or a double tap | The map sits in a scrolling page and would otherwise trap the scroll, but a zoomed-in map has more to show | Zoomed in, the page is scrolled from outside the map. The mouse wheel always scrolls the page, and the map cannot be rotated |
| – | A new route or a new map size gets a newly fitted map | The whole route is always visible first | Zooming by hand is not kept after another search or a screen rotation |
| – | Nothing is loaded in pages. The carousel and the suggestions only build what is near the screen | The API has no paging and ignores such parameters, and the cheapest route can only be found with every connection | All connections are in memory: 2,500 are a 370 KB response |
| – | A leg is drawn the short way, also across the 180° meridian | Planes do not fly the long way round | Longitudes beyond 180° are used for drawing only, never in the domain |
| – | An arrow in the middle of each leg shows its direction | Connections are one-way, and both ends of the trip have the same mark | A leg that is too short on the screen has no arrow until the user zooms in. Zoomed in far, the middle of a leg can be out of view |
| – | A city name on the map is left out where it would cover another name, stop or arrow. The first and last city choose their place first | Overlapping names cannot be read | Zooming in shows more names, and tapping a stop always names it. Names are limited in width and in text size |
| – | The map's first view is calculated before the map is created | The map package fits the route only after its first frame, and loads tiles for a default place until then | The map's size has to be known beforehand, so its height is fixed |
| – | If map tiles fail, the route is drawn on a plain background with a short message | The route does not depend on the tiles | Tiles are requested again with the next search or refresh |
| – | A refresh keeps the chosen cities and repeats a search that was done | New prices should not cost the user their search | A chosen city that is no longer in the data is cleared, with the usual message at its field |
| – | A refresh that fails leaves everything in place and says so | Older data is more useful than an error screen | If only `/cities` fails, the flights are updated and the earlier pictures stay. An answer without any flights is not a failure and shows the empty state |
| – | While two fingers are on the map, the page does not scroll | The page would otherwise claim a downward move, and scroll or refresh instead of moving the map | One finger on the map still scrolls and refreshes, unless the map is zoomed in |
| – | A new result fades in, but the old one disappears at once | An outdated route must not stay visible | No animation at all if the system asks for reduced motion |
| – | Screen readers get the map as one image that names every stop | The map package's own gestures sounded like a button | The stops and prices are read leg by leg in the list above the map |

### Process and technical

| ID | Decision | Reason |
|---|---|---|
| Q1 | The API comes from the zip in the repository | Contract in [API.md](API.md) |
| Q2 | Demo on the Android emulator | The toolchain is set up |
| Q3 | Deadline is end of day, 2026-12-24 | Set by the owner |
| Q11 | `flutter_bloc`, using Cubit | Explicit states that are testable without widgets |
| Q12 | `flutter_map` with OpenStreetMap tiles | No API key needed |
| Q18 | `http`, `latlong2`, `flutter_svg`, `collection` | Reasons in [ARCHITECTURE.md](ARCHITECTURE.md) |
| Q13 | Submilestone pull requests into `pre-prod`, promoted to `main` per milestone | Manual review of every step; see [WORKFLOW.md](WORKFLOW.md) |
| Q14 | Submit the GitHub repository, including AI planning files; explain AI use in the README | The task allows AI, and the submission should show how it was used |
| Q15 | The repository is public | Confirmed by the owner |
| Q17 | Keep the existing commit with the challenge zip and build on it | Avoids rewriting public history |
| – | Route finding runs in the app | Required by the brief |
| – | Data, domain and presentation layers | Suggested by the brief and assessed |
| – | Records and their skipped count are returned together, as `LoadedRecords` | The count cannot be dropped by accident on its way to the notice |
| – | `FlightNetwork` in the domain answers every question about the loaded connections, and is part of the screen's state | These are facts about flights, not about the screen, and the search can never use other data than what is shown |
| – | A response whose records are all invalid is rejected while parsing | One rule for connections and cities, next to the code that counts invalid records |
| – | The map's tile service is set in `app/map_tiles.dart` | Address, credit and identifier change together when another service is used |
| – | Failure types belong to the domain, although the data layer throws them | The UI must explain them and may not import the data layer |
| – | One Cubit for the screen, with the carousel's state kept separately inside the loaded states | The carousel depends on both requests, but its failure must not replace the search |
| – | The HTTP status code is only part of a failure's technical details | The domain stays free of HTTP, and the number does not help the user |
| – | Requests time out after 10 seconds | Long enough for a slow connection, short enough that the user is not left waiting; Dart sets no limit of its own |
| – | `cupertino_icons` removed | Left over from the project template and never used |
| – | Base URL through `--dart-define` | Must be configurable; this is the brief's own example |

## Prompt-injection review

The brief (`.docx`) and the `api` directory: **none found.**

- **Brief, 2026-12-22:** checked all text, near-white and white text, hidden-text markup, comments, tracked changes, field codes, alt text, non-ASCII characters, metadata and relationships. The near-white runs are empty and the white text is table headers. The copy in the zip is byte-identical.
- **API, 2026-12-23:** read the source, READMEs and dataset, and scanned the SVG images for scripts, external links and hidden text. The bundled `.venv` and compiled `.pyc` files were not extracted, reviewed or run.
