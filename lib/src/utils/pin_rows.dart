/// Number of pins in a full row, always between 1 and [length].
///
/// Asserts are removed from release builds, so a [pinsPerRow] below 1, such as
/// one calculated from a zero width, has to be handled here as well.
int effectivePinsPerRow(int? pinsPerRow, int length) =>
    (pinsPerRow ?? length).clamp(1, length);

/// The pin that the up or down arrow key moves to from the pin at [index], or
/// null when there is no row in that direction.
int? pinInAdjacentRow({
  required int index,
  required int length,
  required int pinsPerRow,
  required bool down,
}) {
  if (!down) return index < pinsPerRow ? null : index - pinsPerRow;
  final lastPin = length - 1;
  if (index ~/ pinsPerRow == lastPin ~/ pinsPerRow) return null;
  // The last row can be shorter than the others.
  return index + pinsPerRow > lastPin ? lastPin : index + pinsPerRow;
}
