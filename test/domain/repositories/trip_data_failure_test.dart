import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/domain/repositories/trip_data_failure.dart';

void main() {
  // The screen never shows this text, so a log is the only place where the
  // kind of failure and its technical details come together.
  for (final (failure, text) in const [
    (UnreachableFailure('refused'), 'UnreachableFailure: refused'),
    (TimeoutFailure('10 s'), 'TimeoutFailure: 10 s'),
    (ServerFailure('status 500'), 'ServerFailure: status 500'),
    (InvalidDataFailure('not JSON'), 'InvalidDataFailure: not JSON'),
  ]) {
    test('$text names the kind of failure and its details', () {
      expect('$failure', text);
    });
  }
}
