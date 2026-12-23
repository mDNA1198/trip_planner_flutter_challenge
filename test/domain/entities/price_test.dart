import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/entities/price.dart';

void main() {
  group('Price', () {
    // 19.99, 1.15 and 0.29 are not exact in binary: multiplying them by 100
    // gives 1998.99..., 114.99... and 28.99..., so truncating would lose a cent.
    for (final (amount, cents) in [
      (0, 0),
      (220, 22000),
      (49.5, 4950),
      (19.99, 1999),
      (1.15, 115),
      (0.29, 29),
    ]) {
      test('stores $amount as $cents cents', () {
        expect(Price.fromAmount(amount).cents, cents);
      });
    }

    for (final invalid in [
      -1,
      -0.01,
      10.999,
      0.001,
      double.nan,
      double.infinity,
      1e300,
    ]) {
      test('rejects $invalid', () {
        expect(() => Price.fromAmount(invalid), throwsArgumentError);
      });
    }

    test('is equal to the same amount, however it was written', () {
      final whole = Price.fromAmount(20);
      final decimal = Price.fromAmount(20.00);

      expect(whole, decimal);
      expect(whole.hashCode, decimal.hashCode);
      expect(whole, isNot(Price.fromAmount(20.01)));
    });

    test('adds without floating-point drift', () {
      // As doubles, 0.1 + 0.2 is 0.30000000000000004.
      expect(
        Price.fromAmount(0.1) + Price.fromAmount(0.2),
        Price.fromAmount(0.3),
      );
    });

    test('is described in its exact unit', () {
      expect('${Price.fromAmount(19.99)}', 'Price(1999 cents)');
    });

    test('orders by amount', () {
      final prices = [30, 9.99, 10].map(Price.fromAmount).toList()..sort();

      expect(prices, [9.99, 10, 30].map(Price.fromAmount));
    });
  });
}
