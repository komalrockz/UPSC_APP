final _parts = RegExp(r'\d+|\D+');

/// Case-insensitive catalogue ordering with numeric runs compared numerically.
int naturalCompare(String a, String b) {
  final left = _parts
      .allMatches(a.trim().toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  final right = _parts
      .allMatches(b.trim().toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final x = BigInt.tryParse(left[i]);
    final y = BigInt.tryParse(right[i]);
    final result = x != null && y != null
        ? x.compareTo(y)
        : left[i].compareTo(right[i]);
    if (result != 0) return result;
  }
  final lengthOrder = left.length.compareTo(right.length);
  return lengthOrder != 0 ? lengthOrder : a.compareTo(b);
}
