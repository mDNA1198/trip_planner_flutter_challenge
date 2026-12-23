import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Checks the import rules in docs/ARCHITECTURE.md, which the analyzer does
/// not know about.
void main() {
  /// What the files below lib/[folder] import: paths below lib/ for the app's
  /// own files, and the full text, such as `dart:io`, for everything else.
  Set<String> importsOf(String folder) {
    final files = Directory('lib/$folder')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    // A renamed folder must not make its rule pass without checking anything.
    expect(files, isNotEmpty, reason: folder);

    final directive = RegExp(
      r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );
    const ownPackage = 'package:trip_planner_flutter_challenge/';
    return {
      for (final file in files)
        for (final match in directive.allMatches(file.readAsStringSync()))
          if (match[1]!.startsWith(ownPackage))
            match[1]!.substring(ownPackage.length)
          else if (match[1]!.contains(':'))
            match[1]!
          else
            file.absolute.uri
                .resolve(match[1]!)
                .path
                .substring(Directory('lib').absolute.uri.path.length),
    };
  }

  Matcher startsWithAny(List<String> prefixes) => predicate<String>(
    (path) => prefixes.any(path.startsWith),
    'starts with one of $prefixes',
  );

  test('the domain is pure Dart and depends on no other layer', () {
    expect(
      importsOf('domain'),
      everyElement(startsWithAny(['domain/', 'package:collection/'])),
    );
  });

  test('the data layer knows neither the screen nor the app', () {
    expect(
      importsOf('data'),
      everyElement(isNot(startsWithAny(['presentation/', 'app/']))),
    );
  });

  test('the presentation layer knows neither the data layer nor the app', () {
    expect(
      importsOf('presentation'),
      everyElement(isNot(startsWithAny(['data/', 'app/', 'package:http/']))),
    );
  });

  test('shared widgets do not depend on a screen', () {
    expect(
      importsOf('presentation/widgets'),
      everyElement(isNot(startsWithAny(['presentation/trip_planner/']))),
    );
  });
}
