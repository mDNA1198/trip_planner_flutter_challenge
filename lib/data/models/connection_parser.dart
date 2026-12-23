import '../../domain/entities/connection.dart';
import '../../domain/entities/coordinates.dart';
import '../../domain/entities/price.dart';
import '../../domain/repositories/loaded_records.dart';
import 'record_list_parser.dart';

/// Parses the decoded body of `GET /connections`.
///
/// Throws a [FormatException] if the body has no list of connections, or only
/// invalid ones.
LoadedRecords<Connection> parseConnections(Object? json) =>
    parseRecordList(json, key: 'connections', parseRecord: _parseConnection);

Connection _parseConnection(Object? json) {
  if (json
      case {
        'from': final String from,
        'to': final String to,
        'price': final num price,
        'coordinates': {'from': final fromPoint, 'to': final toPoint},
      }
      when from.trim().isNotEmpty && to.trim().isNotEmpty) {
    return Connection(
      from: from,
      to: to,
      fromCoordinates: _parseCoordinates(fromPoint),
      toCoordinates: _parseCoordinates(toPoint),
      price: Price.fromAmount(price),
    );
  }
  throw const FormatException('Invalid connection');
}

Coordinates _parseCoordinates(Object? json) {
  // The API names the longitude "long", not "lng" or "lon".
  if (json case {'lat': final num latitude, 'long': final num longitude}) {
    return Coordinates(
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
    );
  }
  throw const FormatException('Invalid coordinates');
}
