import 'dart:math' as math;
import 'dart:ui';

/// Where each photo goes and which part of it shows, all as fractions. The preview and the native
/// painter use the same numbers.
class CollageCell {
  const CollageCell(this.to, this.from);

  final Rect to, from;

  Map<String, Object?> toMap() => {
    'to': [to.left, to.top, to.right, to.bottom],
    'from': [from.left, from.top, from.right, from.bottom],
  };
}

class CollagePlan {
  const CollagePlan(this.width, this.height, this.cells);

  final int width, height;
  final List<CollageCell> cells;
}

/// Ways to spread [n] photos over rows, such as [1, 2] for one above two.
List<List<int>> collageRows(int n) {
  final all = <List<int>>[];
  void fill(List<int> rows, int left) {
    if (left == 0) return all.add([...rows]);
    if (rows.length == 4) return;
    for (var k = math.min(3, left); k >= 1; k--) {
      fill([...rows, k], left - k);
    }
  }

  fill([], n);
  // Even rows look calmest, so they come first.
  int spread(List<int> r) => (r.reduce(math.max) - r.reduce(math.min)) * 4 + (r.length - math.sqrt(n).round()).abs();
  all.sort((a, b) => spread(a).compareTo(spread(b)));
  return all.take(6).toList();
}

/// The largest part of a [w] x [h] photo with the shape [ratio] (width / height), centred on [focus].
Rect coverPart(double w, double h, double ratio, Offset focus) {
  final own = w / h;
  final fw = own > ratio ? ratio / own : 1.0;
  final fh = own > ratio ? 1.0 : own / ratio;
  return Rect.fromLTWH((1 - fw) * focus.dx, (1 - fh) * focus.dy, fw, fh);
}

/// A grid in a fixed shape. [gap] is a fraction of the width.
CollagePlan gridCollage({
  required List<Size> photos,
  required List<int> rows,
  required double ratio,
  required double gap,
  required List<Offset> focus,
  int longSide = 2400,
}) {
  final width = ratio >= 1 ? longSide : (longSide * ratio).round();
  final height = (width / ratio).round();
  final g = gap * width;
  final cells = <CollageCell>[];
  final rowH = (height - g * (rows.length + 1)) / rows.length;
  var i = 0;
  for (final (r, n) in rows.indexed) {
    final cellW = (width - g * (n + 1)) / n;
    for (var c = 0; c < n; c++) {
      final to = Rect.fromLTWH((g + c * (cellW + g)) / width, (g + r * (rowH + g)) / height, cellW / width, rowH / height);
      cells.add(CollageCell(to, coverPart(photos[i].width, photos[i].height, cellW / rowH, focus[i])));
      i++;
    }
  }
  return CollagePlan(width, height, cells);
}

/// Nothing is cropped: photos share one width (or height) and follow each other.
CollagePlan strip({required List<Size> photos, required bool down, required double gap, int side = 1440, int limit = 14000}) {
  const whole = Rect.fromLTWH(0, 0, 1, 1);
  final g = gap * side;
  var lengths = [for (final p in photos) side * (down ? p.height / p.width : p.width / p.height)];
  var total = lengths.fold(0.0, (a, b) => a + b) + g * (photos.length + 1);
  // Very long strips shrink as a whole instead of running out of memory.
  final k = total > limit ? limit / total : 1.0;
  lengths = [for (final v in lengths) v * k];
  total *= k;
  final across = (side + g * 2) * k;
  final cells = <CollageCell>[];
  var at = g * k;
  for (final v in lengths) {
    cells.add(
      CollageCell(
        down
            ? Rect.fromLTWH(g * k / across, at / total, side * k / across, v / total)
            : Rect.fromLTWH(at / total, g * k / across, v / total, side * k / across),
        whole,
      ),
    );
    at += v + g * k;
  }
  return CollagePlan((down ? across : total).round(), (down ? total : across).round(), cells);
}
