# Manual test record

Tests done in the running app, including attempts to break it. Automated tests are listed in the [README](../README.md#test-results).

## How it was done

| | |
|---|---|
| Date | 2026-12-23 |
| Device | Android emulator, API 37, 1080 x 2400 at 420 dpi |
| Tester | Claude Code, at the owner's request. Taps, swipes and typing were sent with `adb`; results were read from the screen's accessibility tree and from screenshots |
| Builds | Debug, to see every Flutter error. The cases marked **R** were repeated with the final release build |
| Servers | The supplied `simple_server.py` with the supplied data and with [second_dataset.json](../test/fixtures/second_dataset.json) (section 1), and a temporary server that sends faulty or unusual answers (all other sections) |
| Log | Checked for Flutter exceptions and native crashes after each group. Only failed tile downloads while offline were found |

**Result:** 79 cases. 75 passed, 2 found defects that were fixed and passed again, 2 are known limitations. The app never crashed.

## Defects found

| ID | Defect | Found in | Fix |
|---|---|---|---|
| BUG1 | Every new map first requested about 16 tiles for a default place in the map package that is never shown. Offline, these caused the message "Some of the map background could not be loaded" under a complete map | G1 | The camera is calculated before the map is created. Covered by `only requests tiles for the area it shows` |
| BUG2 | If names differ only in upper and lower case or outer spaces, typing one of them exactly and pressing Enter could choose another one | E6 | The city named by the text is always the first suggestion. Covered by `submitting a full name chooses that city, not a similar one` |

The first version of the BUG1 fix zoomed in too far on routes around the globe. Repeating D7 showed this. An existing widget test used a route that was too short to notice, so it was extended.

## Known limitations

| ID | Behaviour | Why it is left |
|---|---|---|
| L1 | A route that circles the globe more than about twice does not fit on the map, and its background stays empty without a message. The list of legs and the total are correct | Needs dozens of very long legs, which is not realistic flight data |
| L2 | If Android ends the app in the background, the search is empty when the user returns | Nothing is stored on the device; listed under possible improvements in the README |

## 1. Expected use

| ID | Steps | Expected | Result |
|---|---|---|---|
| A1 **R** | London to Sydney | Through Tokyo, 220 + 100 = 320 | Pass |
| A2 **R** | New York to Cape Town | 4 flights, 570, line crosses the 180° meridian the short way | Pass |
| A3 **R** | Porto to London | "No route from Porto to London", no map | Pass |
| A4 | London to Tokyo, then Tokyo to London | 220 and 200, because connections are one-way | Pass |
| A5 | Tap a card in the carousel | Fills the destination and marks the card, does not search | Pass |
| A6 | Swipe the carousel | More cards with their pictures | Pass |
| A7 **R** | Second dataset: Berlin to Athens | Through Vienna for 110.49, cheaper than the direct flight for 180; notice about 1 invalid connection | Pass |
| A8 **R** | Second dataset: Vienna to Nairobi | Direct for 300, although a detour costs the same | Pass |
| A9 **R** | Second dataset: Auckland to Honolulu | 410.25 | Pass |
| A10 **R** | Second dataset: Berlin to Reykjavík | No route | Pass |

## 2. Input

| ID | Steps | Expected | Result |
|---|---|---|---|
| B1 | Same city in both fields | "Choose two different cities", button disabled | Pass |
| B2 | A city that does not exist | "Choose a city from the list", button disabled | Pass |
| B3 | Only spaces; symbols such as `%\;\&` | Not accepted, button disabled | Pass |
| B4 | About 1,900 characters | Field scrolls, layout unchanged, button disabled | Pass |
| B5 | Space and mixed case: ` lON` | Suggests London | Pass |
| B6 | Part of a name, then Enter | Chooses the first suggestion | Pass |
| B7 | Enter in an empty field | Chooses nothing | Pass |
| B8 | Delete one letter after a result | Result disappears, button disabled | Pass |
| B9 | Clear button after a result | Field and result are cleared | Pass |
| B10 | Tap the search button 10 times at once | One correct result | Pass |

## 3. Server failures

Tried while starting the app, unless the steps say otherwise.

| ID | Server | Expected | Result |
|---|---|---|---|
| C1 | Not running | "Can't reach the flight service" | Pass |
| C2 | Closes the connection | Same as C1 | Pass |
| C3 | Stops in the middle of an answer | Same as C1 | Pass |
| C4 | Status 500 | "The flight service has a problem" | Pass |
| C5 | Status 503 | Same as C4 | Pass |
| C6 | Status 404 | Same as C4 | Pass |
| C7 | Status 204 without content | Same as C4 | Pass |
| C8 | Redirect to a missing page | Same as C4 | Pass |
| C9 | Answers after 5 seconds | Loading, then the data | Pass |
| C10 | Answers after 12 seconds | "Taking too long" after 10 seconds | Pass |
| C11 | Sends one byte per second | Same as C10 | Pass |
| C12 | HTML, as from a Wi-Fi login page | "The flight data is invalid" | Pass |
| C13 | Empty body | Same as C12 | Pass |
| C14 | Invalid UTF-8 | Same as C12 | Pass |
| C15 | `null`, or an object instead of the list | Same as C12 | Pass |
| C16 | 200,000 nested lists | Same as C12, no crash | Pass |
| C17 | Only `/connections` fails | Error screen | Pass |
| C18 | Only `/cities` fails | Search works, carousel explains it, its own retry brings it back | Pass |
| C19 | Only `/cities` is slow | Search works meanwhile | Pass |
| C20 | "Try again" after the server recovers | The data is shown | Pass |

## 4. Unusual data

| ID | Data | Expected | Result |
|---|---|---|---|
| D1 | No connections | "No flights available" with "Check again" | Pass |
| D2 | Only invalid connections | "The flight data is invalid" | Pass |
| D3 | 4 valid and 15 invalid connections: wrong types, negative price, three decimals, missing names, impossible coordinates | Valid ones work, notice counts 15 | Pass |
| D4 | Price `1e999` | Rejected as invalid | Pass |
| D5 | All prices zero, with a cycle | Direct flight, total 0 | Pass |
| D6 | Direct and indirect route cost the same | Direct flight | Pass |
| D7 | Route more than once around the globe; route between both poles | Every stop is visible | Pass, also after the BUG1 fix |
| D8 | Same pair three times, plus a flight from a city to itself | Cheapest of the three, 15.50 | Pass |
| D9 | Both cities at the same place | Result and map are shown | Pass |
| D10 | Largest accepted price, twice | Exact total, wraps without overflow | Pass |
| D11 | Route with 40 legs | All legs listed, total 40.40 | L1 |
| D12 | 3,000 cities and 60,000 connections | Loads and finds a 12-leg route, no freeze noticed | Pass |
| D13 | `/cities` with an unknown city, a duplicate, missing pictures and a `javascript:` address | Only reachable cities, each once, with placeholders | Pass |
| D14 | `/cities` is empty | "No destinations to show", search works | Pass |
| D15 | Pictures are missing or damaged | Placeholders | Pass |

## 5. Unusual names

| ID | Name | Expected | Result |
|---|---|---|---|
| E1 | More than 200 characters | Wraps in the list of legs | Pass |
| E2 | Japanese and accented letters | Shown correctly | Pass |
| E3 | Arabic, written right to left | Shown correctly | Pass |
| E4 | Emoji; HTML and quotes | Shown as plain text | Pass |
| E5 | Line break in a name | Can be chosen and searched | Pass |
| E6 | `Paris`, `PARIS` and ` Paris ` in one dataset | Typing one exactly chooses that one | **Failed**, fixed (BUG2), then pass |

## 6. Refresh

| ID | Steps | Expected | Result |
|---|---|---|---|
| F1 | Pull down after prices changed | Same search with the new price | Pass |
| F2 | The chosen city no longer exists | Result removed, message at the field | Pass |
| F3 | Refresh fails | Old result stays, message explains it | Pass |
| F4 | Only the destinations fail | Message says the flights are up to date | Pass |
| F5 | No flights any more | "No flights available" | Pass |
| F6 | Slow refresh: clear a city and pull twice more meanwhile | The newer choice is kept | Pass |

## 7. Map, device and lifecycle

| ID | Steps | Expected | Result |
|---|---|---|---|
| G1 | Airplane mode with the map already cached | Complete map without a warning | **Failed**, fixed (BUG1), then pass |
| G2 | Start in airplane mode, then reconnect and retry | Error, then the data | Pass |
| G3 | Double tap on the map | Zooms in | Pass |
| G4 | Swipe over the map with one finger, not zoomed in | Page scrolls, map stays | Pass |
| G5 | Tap a stop on the map | Shows the city's name | Pass |
| G6 | Rotate with a result, and back | Result and cities stay | Pass |
| G7 | Home and return | Everything stays | Pass |
| G8 | Android ends the app in the background | App starts again without an error | L2 |
| G9 | Text size 200% | Nothing is cut off or overlaps | Pass |
| G10 | 320 x 568 dp screen | Start screen fits | Pass |
| G11 | System dark mode | Stays light and readable; there is no dark theme | Pass |
| G12 | 1,500 random touches, swipes, pinches and rotations with `monkey` | No crash, no error in the log | Pass |

## 8. After owner testing

Done by Claude Code later on 2026-12-23, with a debug build and the supplied server serving [large_dataset.json](../test/fixtures/large_dataset.json): 2,500 connections, 179 cities. These cases are not part of the 79 above.

| ID | Steps | Expected | Result |
|---|---|---|---|
| H1 | Start the app | All destinations are available, no error in the log | Pass |
| H2 | Choose Abu Dhabi as departure | It disappears from the carousel | Pass |
| H3 | Type `an` as destination | Names starting with it come first | Pass |
| H4 | Abu Dhabi to Papeete | 4 flights through Dubai, Venice and Amsterdam, 889 | Pass |
| H5 | Swipe over the map with one finger, not zoomed in | Page scrolls | Pass |
| H6 | Double tap the map, then drag with one finger | Map follows the finger, page stays | Pass |
| H7 | Swipe quickly through the carousel | No skipped-frame warning or error in the log | Pass |

## 9. After the improvements of milestone 10

Done by Claude Code on 2026-12-23 in the same way as section 8. These cases are not part of the 79 either. Since then, B2 shows "No such city" instead.

| ID | Steps | Expected | Result |
|---|---|---|---|
| I1 | Abu Dhabi to Papeete | Arrows point west on the long legs; Abu Dhabi, Venice, Amsterdam and Papeete are named. Dubai is too close to Abu Dhabi and is left out | Pass |
| I2 | Swap the cities, then search | Fields are exchanged and the result disappears; the way back takes another route for 1465.11 | Pass |
| I3 | Type `Atlantis` as departure | "No such city" while typing, search and swap disabled | Pass |
| I4 | Scroll down, then tap the button | Button appears, returns to the top and disappears | Pass |
| I5 | Scroll the page | The app bar keeps its colour and shadow | Pass |

## Not tested

- A deliberate two-finger pinch: `adb` cannot send one. Widget tests cover it, and G12 includes random ones
- Physical devices, iOS, the web and desktop
- Listening to TalkBack

One start stayed on "Loading flights" because the request took more than 10 seconds to reach the temporary server. The app then showed its timeout message, as intended. It did not happen again in 10 further starts and was not explained.
