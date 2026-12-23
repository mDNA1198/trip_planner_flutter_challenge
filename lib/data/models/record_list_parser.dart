import '../../domain/repositories/loaded_records.dart';

/// Parses the list stored under [key], leaving out and counting the records
/// that [parseRecord] rejects.
///
/// Throws a [FormatException] if there is no such list, or if none of its
/// records is valid. Then the response as a whole is wrong, and reporting an
/// empty dataset would hide that.
LoadedRecords<T> parseRecordList<T>(
  Object? json, {
  required String key,
  required T Function(Object? json) parseRecord,
}) {
  final items = json is Map ? json[key] : null;
  if (items is! List) {
    throw FormatException('Expected an object with a list named "$key"');
  }

  final records = <T>[];
  var skippedCount = 0;
  for (final item in items) {
    // Only the two errors that mean "invalid record" are caught, so a mistake
    // in the parsing code itself is not silently counted as bad data.
    try {
      records.add(parseRecord(item));
    } on FormatException {
      skippedCount++;
    } on ArgumentError {
      // Thrown by the entities, which own the rules for valid values.
      skippedCount++;
    }
  }
  if (records.isEmpty && skippedCount > 0) {
    throw FormatException('All $skippedCount records in "$key" are invalid');
  }
  return LoadedRecords(records, skippedCount: skippedCount);
}
