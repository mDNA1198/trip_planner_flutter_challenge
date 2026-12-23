import '../../domain/entities/price.dart';

/// Writes a price as a plain number. The API gives no currency, so showing one
/// would be a guess.
String priceText(Price price) {
  final whole = price.cents ~/ 100;
  final cents = price.cents % 100;
  return cents == 0 ? '$whole' : '$whole.${cents.toString().padLeft(2, '0')}';
}
