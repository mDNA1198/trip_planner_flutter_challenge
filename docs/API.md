# Connections API

Verified on 2026-12-23 by running the supplied `simple_server.py`. `main.py` (FastAPI) was read but not run.

Source: `TUI Challenge.zip` in the GitHub repository. Do not modify it. Skip its bundled `.venv` and `__pycache__`: they are macOS build leftovers.

## Contract

`GET /connections`

```json
{"connections": [{
  "from": "A", "to": "B", "price": 220,
  "coordinates": {
    "from": {"lat": 1.0, "long": 2.0},
    "to": {"lat": 3.0, "long": 4.0}
  }
}]}
```

- The longitude key is `long`, not `lng` or `lon`.
- Prices are integers in this dataset. Others may use decimals.
- There is no currency, ID, airline, date or duration.

`GET /cities`

```json
{"cities": [{"name": "A", "imageUrl": "/assets/cities/a.svg"}]}
```

- Names are sorted and cover every departure and destination.
- `imageUrl` is relative to the base URL. Unknown cities get `default.svg`.
- Images are SVG with a 1200 x 800 view box.

There is no paging: both lists always arrive complete, and parameters such as `page` or `limit` are ignored.

`GET /health` returns `{"status": "ok"}`. In `simple_server.py`, unknown paths return 404 with `{"error": "..."}`.

The dataset is reread on every request, so it can be swapped while the server runs. A connection without `from` or `to` breaks `/cities` in `simple_server.py`, while `/connections` still responds.

## Supplied dataset

7 cities, 9 one-way connections, 42 ordered city pairs.

- **Return prices differ:** London to Tokyo is 220, Tokyo to London is 200.
- **No route:** Porto has no departures, so all 6 routes from it fail.
- **180° meridian:** Los Angeles to Tokyo crosses it, and 11 of the 36 cheapest routes use that leg.
- **Not covered:** no pair has an indirect route cheaper than its direct flight, and no pair has tied cheapest routes. A wrong algorithm that always prefers direct flights would still pass, so tests need their own fixtures.

Useful manual checks:

| Route | Expected |
|---|---|
| London to Sydney | London, Tokyo, Sydney: 320 |
| New York to Cape Town | New York, Los Angeles, Tokyo, Sydney, Cape Town: 570 |
| Porto to London | No route |
