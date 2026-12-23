import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Writes a large dataset in the format of `GET /connections`:
///
///     dart run tool/generate_large_dataset.dart [connections] [file]
///
/// The random numbers are seeded, so the same count always gives the same file.
void main(List<String> arguments) {
  final count = arguments.isEmpty ? 2500 : int.parse(arguments.first);
  final path = arguments.length > 1
      ? arguments[1]
      : 'test/fixtures/large_dataset.json';

  final connections = _generate(count, Random(2026));
  // One connection per line keeps the file small and its changes readable.
  final lines = connections.map(jsonEncode).join(',\n');
  File(path).writeAsStringSync('{"connections": [\n$lines\n]}\n');
  stdout.writeln('Wrote ${connections.length} connections to $path');
}

/// A city that can be left but not reached, and one for the opposite case, so
/// that "no route" can be tried as well.
const _withoutArrivals = 'Longyearbyen';
const _withoutDepartures = 'Ushuaia';

/// Cheap to fly to and from, which makes changing flights worthwhile.
const _hubs = {
  'Amsterdam', 'Atlanta', 'Dubai', 'Frankfurt', 'Istanbul', 'Johannesburg', //
  'London', 'Los Angeles', 'New York', 'Sao Paulo', 'Singapore', 'Tokyo',
};

List<Map<String, Object>> _generate(int count, Random random) {
  final names = _cities.keys.toList();
  final connections = <Map<String, Object>>[];

  void connect(String from, String to) {
    if (from == to || from == _withoutDepartures || to == _withoutArrivals) {
      return;
    }
    connections.add({
      'from': from,
      'to': to,
      'price': _price(from, to, random),
      'coordinates': {'from': _point(from), 'to': _point(to)},
    });
  }

  // Every city gets a flight to and from a hub first. The rest is random, so
  // pairs can repeat at another price and most have no direct flight.
  final hubs = _hubs.toList();
  for (final name in names) {
    connect(name, hubs[random.nextInt(hubs.length)]);
    connect(hubs[random.nextInt(hubs.length)], name);
  }
  if (count < connections.length) {
    throw ArgumentError.value(
      count,
      'connections',
      'must be at least ${connections.length} to connect every city',
    );
  }
  while (connections.length < count) {
    connect(
      names[random.nextInt(names.length)],
      names[random.nextInt(names.length)],
    );
  }
  return connections..shuffle(random);
}

/// Grows with the distance and varies per flight. Whole numbers and prices with
/// decimals both occur, as the API allows either.
num _price(String from, String to, Random random) {
  final perKilometre = _hubs.contains(from) || _hubs.contains(to) ? 0.05 : 0.09;
  final factor = 0.7 + random.nextDouble() * 0.8;
  final amount = (25 + _kilometres(from, to) * perKilometre) * factor;
  return random.nextBool()
      ? amount.round()
      : double.parse(amount.toStringAsFixed(2));
}

double _kilometres(String from, String to) {
  double radians(double degrees) => degrees * pi / 180;
  final (latitude1, longitude1) = _cities[from]!;
  final (latitude2, longitude2) = _cities[to]!;
  final a =
      pow(sin(radians(latitude2 - latitude1) / 2), 2) +
      cos(radians(latitude1)) *
          cos(radians(latitude2)) *
          pow(sin(radians(longitude2 - longitude1) / 2), 2);
  return 2 * 6371 * asin(sqrt(a));
}

Map<String, double> _point(String city) {
  final (latitude, longitude) = _cities[city]!;
  return {'lat': latitude, 'long': longitude};
}

/// Approximate positions as (latitude, longitude).
const _cities = <String, (double, double)>{
  'Abu Dhabi': (24.45, 54.38),
  'Accra': (5.60, -0.19),
  'Addis Ababa': (9.03, 38.74),
  'Adelaide': (-34.93, 138.60),
  'Algiers': (36.75, 3.06),
  'Almaty': (43.24, 76.89),
  'Amman': (31.95, 35.93),
  'Amsterdam': (52.37, 4.90),
  'Anchorage': (61.22, -149.90),
  'Antananarivo': (-18.88, 47.51),
  'Apia': (-13.83, -171.77),
  'Asuncion': (-25.26, -57.58),
  'Athens': (37.98, 23.73),
  'Atlanta': (33.75, -84.39),
  'Auckland': (-36.85, 174.76),
  'Baku': (40.41, 49.87),
  'Bangkok': (13.76, 100.50),
  'Barcelona': (41.39, 2.17),
  'Beijing': (39.90, 116.41),
  'Beirut': (33.89, 35.50),
  'Belgrade': (44.79, 20.45),
  'Bengaluru': (12.97, 77.59),
  'Bergen': (60.39, 5.32),
  'Berlin': (52.52, 13.41),
  'Bogota': (4.71, -74.07),
  'Boston': (42.36, -71.06),
  'Brasilia': (-15.79, -47.88),
  'Brisbane': (-27.47, 153.03),
  'Brussels': (50.85, 4.35),
  'Bucharest': (44.43, 26.10),
  'Budapest': (47.50, 19.04),
  'Buenos Aires': (-34.60, -58.38),
  'Cairo': (30.04, 31.24),
  'Calgary': (51.04, -114.07),
  'Cancun': (21.16, -86.85),
  'Cape Town': (-33.92, 18.42),
  'Caracas': (10.48, -66.90),
  'Casablanca': (33.57, -7.59),
  'Chennai': (13.08, 80.27),
  'Chicago': (41.88, -87.63),
  'Christchurch': (-43.53, 172.64),
  'Colombo': (6.93, 79.86),
  'Copenhagen': (55.68, 12.57),
  'Dakar': (14.72, -17.47),
  'Dallas': (32.78, -96.80),
  'Dar es Salaam': (-6.79, 39.21),
  'Darwin': (-12.46, 130.84),
  'Delhi': (28.61, 77.21),
  'Denver': (39.74, -104.99),
  'Dhaka': (23.81, 90.41),
  'Doha': (25.29, 51.53),
  'Dubai': (25.20, 55.27),
  'Dublin': (53.35, -6.26),
  'Edinburgh': (55.95, -3.19),
  'Entebbe': (0.05, 32.46),
  'Frankfurt': (50.11, 8.68),
  'Geneva': (46.20, 6.14),
  'Guadalajara': (20.66, -103.35),
  'Guatemala City': (14.63, -90.51),
  'Hamburg': (53.55, 9.99),
  'Hanoi': (21.03, 105.85),
  'Harare': (-17.83, 31.05),
  'Havana': (23.11, -82.37),
  'Helsinki': (60.17, 24.94),
  'Ho Chi Minh City': (10.82, 106.63),
  'Hong Kong': (22.32, 114.17),
  'Honolulu': (21.31, -157.86),
  'Houston': (29.76, -95.37),
  'Istanbul': (41.01, 28.98),
  'Jakarta': (-6.21, 106.85),
  'Jeddah': (21.49, 39.19),
  'Johannesburg': (-26.20, 28.05),
  'Karachi': (24.86, 67.00),
  'Kathmandu': (27.72, 85.32),
  'Kinshasa': (-4.44, 15.27),
  'Kolkata': (22.57, 88.36),
  'Krakow': (50.06, 19.94),
  'Kuala Lumpur': (3.14, 101.69),
  'Kuwait City': (29.38, 47.99),
  'La Paz': (-16.49, -68.12),
  'Lagos': (6.52, 3.38),
  'Las Vegas': (36.17, -115.14),
  'Lima': (-12.05, -77.04),
  'Lisbon': (38.72, -9.14),
  'London': (51.51, -0.13),
  'Longyearbyen': (78.22, 15.65),
  'Los Angeles': (34.05, -118.24),
  'Luanda': (-8.84, 13.29),
  'Lusaka': (-15.39, 28.32),
  'Lyon': (45.76, 4.84),
  'Madrid': (40.42, -3.70),
  'Male': (4.18, 73.51),
  'Manila': (14.60, 120.98),
  'Maputo': (-25.97, 32.57),
  'Marrakesh': (31.63, -7.98),
  'Mauritius': (-20.16, 57.50),
  'Medellin': (6.24, -75.58),
  'Melbourne': (-37.81, 144.96),
  'Mexico City': (19.43, -99.13),
  'Miami': (25.76, -80.19),
  'Milan': (45.46, 9.19),
  'Montevideo': (-34.90, -56.16),
  'Montreal': (45.50, -73.57),
  'Moscow': (55.76, 37.62),
  'Mumbai': (19.08, 72.88),
  'Munich': (48.14, 11.58),
  'Muscat': (23.59, 58.41),
  'Nadi': (-17.80, 177.42),
  'Nairobi': (-1.29, 36.82),
  'Naples': (40.85, 14.27),
  'New Orleans': (29.95, -90.07),
  'New York': (40.71, -74.01),
  'Nice': (43.70, 7.27),
  'Noumea': (-22.28, 166.46),
  'Osaka': (34.69, 135.50),
  'Oslo': (59.91, 10.75),
  'Ottawa': (45.42, -75.70),
  'Palma': (39.57, 2.65),
  'Panama City': (8.98, -79.52),
  'Papeete': (-17.54, -149.57),
  'Paris': (48.86, 2.35),
  'Perth': (-31.95, 115.86),
  'Philadelphia': (39.95, -75.17),
  'Phoenix': (33.45, -112.07),
  'Phuket': (7.88, 98.39),
  'Porto': (41.16, -8.63),
  'Prague': (50.08, 14.44),
  'Punta Cana': (18.58, -68.37),
  'Quito': (-0.18, -78.47),
  'Recife': (-8.05, -34.88),
  'Reykjavik': (64.15, -21.94),
  'Riga': (56.95, 24.11),
  'Rio de Janeiro': (-22.91, -43.17),
  'Riyadh': (24.71, 46.68),
  'Rome': (41.90, 12.50),
  'Salvador': (-12.97, -38.50),
  'San Diego': (32.72, -117.16),
  'San Francisco': (37.77, -122.42),
  'San Jose': (9.93, -84.09),
  'San Juan': (18.47, -66.11),
  'Santiago': (-33.45, -70.67),
  'Santo Domingo': (18.49, -69.93),
  'Sao Paulo': (-23.55, -46.63),
  'Sapporo': (43.06, 141.35),
  'Seattle': (47.61, -122.33),
  'Seoul': (37.57, 126.98),
  'Seville': (37.39, -5.99),
  'Shanghai': (31.23, 121.47),
  'Singapore': (1.35, 103.82),
  'Sofia': (42.70, 23.32),
  'Stockholm': (59.33, 18.07),
  'Suva': (-18.14, 178.44),
  'Sydney': (-33.87, 151.21),
  'Taipei': (25.03, 121.57),
  'Tallinn': (59.44, 24.75),
  'Tashkent': (41.30, 69.24),
  'Tbilisi': (41.72, 44.79),
  'Tehran': (35.69, 51.39),
  'Tel Aviv': (32.09, 34.78),
  'Tenerife': (28.29, -16.63),
  'Tokyo': (35.68, 139.69),
  'Toronto': (43.65, -79.38),
  'Tunis': (36.81, 10.18),
  'Ushuaia': (-54.80, -68.30),
  'Valencia': (39.47, -0.38),
  'Vancouver': (49.28, -123.12),
  'Venice': (45.44, 12.32),
  'Victoria Falls': (-17.93, 25.83),
  'Vienna': (48.21, 16.37),
  'Vilnius': (54.69, 25.28),
  'Warsaw': (52.23, 21.01),
  'Washington': (38.91, -77.04),
  'Wellington': (-41.29, 174.78),
  'Windhoek': (-22.56, 17.08),
  'Winnipeg': (49.90, -97.14),
  'Yangon': (16.87, 96.20),
  'Zagreb': (45.81, 15.98),
  'Zanzibar': (-6.17, 39.20),
  'Zurich': (47.38, 8.54),
};
