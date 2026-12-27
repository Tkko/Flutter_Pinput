part of '../pinput.dart';

/// How the pins and the error content are laid out.
@immutable
final class PinLayout {
  /// Creates a layout configuration.
  const PinLayout({
    this.mainAxisAlignment = MainAxisAlignment.center,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.spacing,
    this.separatorBuilder,
    this.pinsPerRow,
    this.rowSpacing,
    this.textDirection,
  }) : assert(spacing == null || spacing >= 0),
       assert(
         crossAxisAlignment != CrossAxisAlignment.baseline,
         'The pins and the error content have no common baseline',
       ),
       assert(
         spacing == null || separatorBuilder == null,
         'Use either spacing or separatorBuilder',
       ),
       assert(pinsPerRow == null || pinsPerRow > 0),
       assert(rowSpacing == null || rowSpacing >= 0),
       assert(
         rowSpacing == null || pinsPerRow != null,
         'rowSpacing is only used with pinsPerRow',
       );

  /// Defines how the pins are placed inside the [Row], or inside each row when
  /// [pinsPerRow] is set.
  final MainAxisAlignment mainAxisAlignment;

  /// Defines how the pins and the error content are placed inside the [Column],
  /// so it moves them horizontally. [CrossAxisAlignment.baseline] is not
  /// supported.
  final CrossAxisAlignment crossAxisAlignment;

  /// Horizontal space between pins. Defaults to 8 when both this and
  /// [separatorBuilder] are null. Only one of them can be set.
  final double? spacing;

  /// Builds the separator between pins, for example a dash in the middle of the
  /// code. Use [spacing] when you only need a gap.
  final IndexedWidgetBuilder? separatorBuilder;

  /// Splits a long code into rows of this many pins. All pins are in one row when
  /// it is null.
  ///
  /// The separator between two rows is left out, while the index passed to
  /// [separatorBuilder] keeps counting over the whole code. Pins shrink to fit
  /// the width per row, so choose a number that divides [Pinput.length] evenly
  /// to keep the pins of every row the same size. The up and down arrow keys move
  /// the cursor between rows.
  ///
  /// ```dart
  /// Pinput(length: 16, layout: PinLayout(pinsPerRow: 4))
  /// ```
  final int? pinsPerRow;

  /// Vertical space between rows, 8 by default. Can only be set together with
  /// [pinsPerRow].
  final double? rowSpacing;

  /// Order of the pins. If null, uses the ambient [Directionality]. Set
  /// [TextDirection.ltr] to keep a numeric code left to right in an RTL app.
  final TextDirection? textDirection;

  @override
  String toString() =>
      'PinLayout(mainAxisAlignment: $mainAxisAlignment, crossAxisAlignment: $crossAxisAlignment, spacing: $spacing, separatorBuilder: $separatorBuilder, pinsPerRow: $pinsPerRow, rowSpacing: $rowSpacing, textDirection: $textDirection)';

  @override
  bool operator ==(Object other) =>
      other is PinLayout &&
      runtimeType == other.runtimeType &&
      mainAxisAlignment == other.mainAxisAlignment &&
      crossAxisAlignment == other.crossAxisAlignment &&
      spacing == other.spacing &&
      separatorBuilder == other.separatorBuilder &&
      pinsPerRow == other.pinsPerRow &&
      rowSpacing == other.rowSpacing &&
      textDirection == other.textDirection;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    mainAxisAlignment,
    crossAxisAlignment,
    spacing,
    separatorBuilder,
    pinsPerRow,
    rowSpacing,
    textDirection,
  );
}
