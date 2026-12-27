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
    this.textDirection,
  }) : assert(spacing == null || spacing >= 0),
       assert(
         crossAxisAlignment != CrossAxisAlignment.baseline,
         'The pins and the error content have no common baseline',
       ),
       assert(
         spacing == null || separatorBuilder == null,
         'Use either spacing or separatorBuilder',
       );

  /// Defines how the pins are placed inside the [Row].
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

  /// Order of the pins. If null, uses the ambient [Directionality]. Set
  /// [TextDirection.ltr] to keep a numeric code left to right in an RTL app.
  final TextDirection? textDirection;

  @override
  String toString() =>
      'PinLayout(mainAxisAlignment: $mainAxisAlignment, crossAxisAlignment: $crossAxisAlignment, spacing: $spacing, separatorBuilder: $separatorBuilder, textDirection: $textDirection)';

  @override
  bool operator ==(Object other) =>
      other is PinLayout &&
      runtimeType == other.runtimeType &&
      mainAxisAlignment == other.mainAxisAlignment &&
      crossAxisAlignment == other.crossAxisAlignment &&
      spacing == other.spacing &&
      separatorBuilder == other.separatorBuilder &&
      textDirection == other.textDirection;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    mainAxisAlignment,
    crossAxisAlignment,
    spacing,
    separatorBuilder,
    textDirection,
  );
}
