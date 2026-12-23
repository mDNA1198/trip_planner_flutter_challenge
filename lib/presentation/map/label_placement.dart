import 'dart:ui';

/// Decides where to write a label for each anchor, such as a stop on the map.
///
/// The results are in the order of [labels]. Earlier labels choose first, and
/// a label that fits nowhere gets null: a missing name is better than two that
/// cover each other. Labels stay inside [area], [gap] away from their anchor,
/// and do not overlap [obstacles].
///
/// Kept apart from the map widget so the positions can be tested as numbers.
List<Rect?> placeLabels(
  List<({Offset anchor, Size size})> labels, {
  required Rect area,
  required List<Rect> obstacles,
  required double gap,
}) {
  final taken = [...obstacles];
  final placed = <Rect?>[];
  for (final (:anchor, :size) in labels) {
    Rect? position;
    final canFit =
        area.contains(anchor) &&
        size.width <= area.width &&
        size.height <= area.height;
    if (canFit) {
      for (final candidate in _candidates(anchor, size, area, gap)) {
        final isFree =
            area.expandToInclude(candidate) == area &&
            !taken.any(candidate.overlaps);
        if (isFree) {
          position = candidate;
          taken.add(candidate);
          break;
        }
      }
    }
    placed.add(position);
  }
  return placed;
}

/// Above, below, right and left of [anchor], then the four diagonals, best
/// first. Near an edge of [area], the first four slide along the anchor instead
/// of sticking out.
List<Rect> _candidates(Offset anchor, Size size, Rect area, double gap) {
  final left = (anchor.dx - size.width / 2).clamp(
    area.left,
    area.right - size.width,
  );
  final top = (anchor.dy - size.height / 2).clamp(
    area.top,
    area.bottom - size.height,
  );
  final above = anchor.dy - gap - size.height;
  final below = anchor.dy + gap;
  return [
    Offset(left, above) & size,
    Offset(left, below) & size,
    Offset(anchor.dx + gap, top) & size,
    Offset(anchor.dx - gap - size.width, top) & size,
    for (final y in [above, below])
      for (final x in [anchor.dx, anchor.dx - size.width]) Offset(x, y) & size,
  ];
}
