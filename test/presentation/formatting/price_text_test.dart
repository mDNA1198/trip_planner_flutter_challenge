import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';
import 'package:trip_planner_flutter_challenge/presentation/formatting/price_text.dart';

void main() {
  for (final (amount, text) in [
    (0, '0'),
    (220, '220'),
    (12.0, '12'),
    (19.99, '19.99'),
    (19.5, '19.50'),
    (0.05, '0.05'),
    (12345, '12345'),
  ]) {
    test('shows $amount as $text', () {
      expect(priceText(Price.fromAmount(amount)), text);
    });
  }
}
