/// Builds a valid connection record in the API's format.
///
/// Tests change one field of it, so a rejected record can only have been
/// rejected because of that field.
Map<String, Object?> connectionJson({
  Object? from = 'Alpha',
  Object? to = 'Beta',
  Object? price = 100,
  Object? fromPoint = const {'lat': 1.5, 'long': 2},
  Object? toPoint = const {'lat': -3, 'long': -4.5},
}) {
  return {
    'from': from,
    'to': to,
    'price': price,
    'coordinates': {'from': fromPoint, 'to': toPoint},
  };
}
