/// A non-negative amount of money, stored as whole cents.
///
/// Integer cents keep sums and comparisons exact. With doubles, two routes that
/// cost the same could differ by a rounding error, and the tie would be decided
/// by noise instead of by the number of legs.
///
/// There is no currency because the API does not provide one.
class Price implements Comparable<Price> {
  const Price._(this.cents);

  /// Converts an amount such as `19.99`.
  ///
  /// Throws an [ArgumentError] if [amount] is negative, not finite, too large
  /// to be exact, or has more than two decimals. Rounding a third decimal
  /// could change which route is cheapest, so it is rejected instead.
  factory Price.fromAmount(num amount) {
    // NaN fails every comparison, so this range check rejects it as well.
    final isInRange = amount >= 0 && amount <= _maxExactCents / 100;
    if (!isInRange) {
      throw ArgumentError.value(amount, 'amount', 'is negative or too large');
    }

    final cents = (amount * 100).round();
    // Dividing back gives the original number only if nothing was rounded off.
    if (cents / 100 != amount) {
      throw ArgumentError.value(amount, 'amount', 'has over two decimals');
    }
    return Price._(cents);
  }

  static const zero = Price._(0);

  /// Largest integer a double holds exactly (2^53 - 1). On the web, Dart
  /// integers are doubles, so this limit applies there too.
  static const _maxExactCents = 9007199254740991;

  final int cents;

  Price operator +(Price other) => Price._(cents + other.cents);

  @override
  int compareTo(Price other) => cents.compareTo(other.cents);

  @override
  bool operator ==(Object other) => other is Price && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  @override
  String toString() => 'Price($cents cents)';
}
