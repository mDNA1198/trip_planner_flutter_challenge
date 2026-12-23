import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_flutter_challenge/presentation/map/label_placement.dart';

void main() {
  const area = Rect.fromLTWH(0, 0, 300, 200);
  const size = Size(60, 20);

  List<Rect?> place(
    List<Offset> anchors, {
    Size size = size,
    List<Rect> obstacles = const [],
  }) => placeLabels(
    [for (final anchor in anchors) (anchor: anchor, size: size)],
    area: area,
    obstacles: obstacles,
    gap: 10,
  );

  test('puts a label centred above its anchor', () {
    expect(place([const Offset(150, 100)]), [
      const Rect.fromLTWH(120, 70, 60, 20),
    ]);
  });

  test('puts it below where there is no room above', () {
    expect(place([const Offset(150, 15)]), [
      const Rect.fromLTWH(120, 25, 60, 20),
    ]);
  });

  test('puts it beside the anchor when above and below are taken', () {
    const above = Rect.fromLTWH(140, 75, 20, 10);
    const below = Rect.fromLTWH(140, 115, 20, 10);
    const right = Rect.fromLTWH(170, 95, 10, 10);

    expect(place([const Offset(150, 100)], obstacles: [above, below]), [
      const Rect.fromLTWH(160, 90, 60, 20),
    ]);
    expect(place([const Offset(150, 100)], obstacles: [above, below, right]), [
      const Rect.fromLTWH(80, 90, 60, 20),
    ]);
  });

  test('puts it diagonally when all four sides are taken', () {
    const sides = [
      Rect.fromLTWH(140, 75, 20, 10),
      Rect.fromLTWH(140, 115, 20, 10),
      Rect.fromLTWH(170, 95, 10, 10),
      Rect.fromLTWH(110, 95, 10, 10),
    ];

    expect(place([const Offset(130, 100)], obstacles: sides), [
      const Rect.fromLTWH(70, 70, 60, 20),
    ]);
  });

  test('moves a label sideways to keep it inside the area', () {
    expect(place([const Offset(5, 100), const Offset(295, 100)]), [
      const Rect.fromLTWH(0, 70, 60, 20),
      const Rect.fromLTWH(240, 70, 60, 20),
    ]);
  });

  test('leaves a label out when nothing fits, and favours earlier ones', () {
    // More labels for one place than there are positions around it.
    final placed = place(List.filled(9, const Offset(150, 100)));

    expect(placed.take(4), everyElement(isNotNull));
    expect(placed.last, isNull);
  });

  test('leaves out labels of anchors outside the area', () {
    expect(place([const Offset(-1, 100), const Offset(150, 201)]), [
      isNull,
      isNull,
    ]);
  });

  test('leaves out a label that is larger than the area', () {
    expect(place([const Offset(150, 100)], size: const Size(301, 20)), [
      isNull,
    ]);
    expect(place([const Offset(150, 100)], size: const Size(60, 201)), [
      isNull,
    ]);
  });

  test('labels never overlap each other or an obstacle', () {
    final random = Random(3);
    Offset anywhere() =>
        Offset(random.nextDouble() * 300, random.nextDouble() * 200);
    for (var run = 0; run < 200; run++) {
      final anchors = List.generate(12, (_) => anywhere());
      final obstacles = [
        for (final anchor in anchors)
          Rect.fromCircle(center: anchor, radius: 8),
      ];
      final placed = place(anchors, obstacles: obstacles).nonNulls.toList();

      expect(placed, isNotEmpty);
      for (final (index, label) in placed.indexed) {
        expect(area.expandToInclude(label), area);
        for (final other in [...obstacles, ...placed.skip(index + 1)]) {
          expect(label.overlaps(other), isFalse);
        }
      }
    }
  });
}
