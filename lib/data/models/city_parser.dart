import '../../domain/entities/city.dart';
import '../../domain/repositories/loaded_records.dart';
import 'record_list_parser.dart';

/// Parses the decoded body of `GET /cities`.
///
/// [resolveImageUrl] turns an image address from the API into an absolute one,
/// or returns null if it is unusable. A city without a usable image is still
/// valid: the image is decoration, and the name is enough to choose the city.
///
/// Throws a [FormatException] if the body has no list of cities, or only invalid
/// ones.
LoadedRecords<City> parseCities(
  Object? json, {
  required Uri? Function(String reference) resolveImageUrl,
}) {
  return parseRecordList(
    json,
    key: 'cities',
    parseRecord: (record) {
      if (record case {'name': final String name} when name.trim().isNotEmpty) {
        final image = record['imageUrl'];
        return City(
          name: name,
          imageUrl: image is String ? resolveImageUrl(image) : null,
        );
      }
      throw const FormatException('Invalid city');
    },
  );
}
