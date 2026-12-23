/// Records loaded from a data source, plus how many had to be left out.
///
/// The count travels with the records because a skipped connection could have
/// been part of the cheapest route, so the user has to be told about it.
class LoadedRecords<T> {
  LoadedRecords(List<T> records, {this.skippedCount = 0})
    : records = List.unmodifiable(records);

  final List<T> records;

  /// Number of invalid records missing from [records].
  final int skippedCount;
}
