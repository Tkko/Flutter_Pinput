part of '../pinput.dart';

/// Resolves the [PinTheme] of a pin item from the item (its index, value and
/// state) and the app-supplied validation state.
typedef PinThemeResolver =
    PinTheme Function(PinItemState item, PinValidationState validation);

/// Theme of the individual pin items for each [PinItemStateType].
@immutable
class PinTheme {
  /// width of each [Pinput] field
  final double? width;

  /// height of each [Pinput] field
  final double? height;

  /// The style of the pin content.
  /// If null, inherits the ambient [DefaultTextStyle].
  final TextStyle? textStyle;

  /// Empty space to surround the [Pinput] field container.
  final EdgeInsetsGeometry? margin;

  /// Empty space to inscribe the [Pinput] field container.
  /// For example space between border and text
  final EdgeInsetsGeometry? padding;

  /// Additional constraints to apply to the each field container.
  /// properties
  /// ```dart
  ///  this.minWidth = 0.0,
  ///  this.maxWidth = double.infinity,
  ///  this.minHeight = 0.0,
  ///  this.maxHeight = double.infinity,
  ///  ```
  final BoxConstraints? constraints;

  ///  Decoration of each pin item, for example a [BoxDecoration] or a
  ///  [ShapeDecoration]. You can customize every pixel with it.
  ///  Properties are being animated implicitly when the value changes.
  ///  The [BoxDecoration] properties are:
  ///  ```dart
  ///  this.color,
  ///  this.image,
  ///  this.border,
  ///  this.borderRadius,
  ///  this.boxShadow,
  ///  this.gradient,
  ///  this.backgroundBlendMode,
  ///  this.shape = BoxShape.rectangle,
  ///  ```
  final Decoration? decoration;

  /// Widget displayed in an empty pin that does not show the cursor.
  final Widget? placeholder;

  /// Defines how content within the pin container is aligned.
  final AlignmentGeometry? alignment;

  /// The built-in theme used when no [Pinput.theme] is set. Derive from it with
  /// [copyWith] to change only part of the default look.
  static const defaults = PinTheme(
    width: 56,
    height: 60,
    textStyle: TextStyle(),
    decoration: _PinputConstants._defaultPinputDecoration,
  );

  static const _defaultFocused = PinTheme(
    width: 56,
    height: 60,
    textStyle: TextStyle(),
    decoration: _PinputConstants._defaultFocusedDecoration,
  );

  static const _defaultDisabled = PinTheme(
    width: 56,
    height: 60,
    textStyle: TextStyle(color: _PinputConstants._defaultDisabledTextColor),
    decoration: _PinputConstants._defaultDisabledDecoration,
  );

  static const _defaultError = PinTheme(
    width: 56,
    height: 60,
    textStyle: TextStyle(),
    decoration: _PinputConstants._defaultErrorDecoration,
  );

  /// Theme of the individual pin items for each [PinItemStateType].
  const PinTheme({
    this.width,
    this.height,
    this.margin,
    this.padding,
    this.textStyle,
    this.decoration,
    this.constraints,
    this.placeholder,
    this.alignment,
  });

  /// Linearly interpolates between two themes. [placeholder] is not
  /// interpolated; it switches at the midpoint.
  static PinTheme? lerp(PinTheme? a, PinTheme? b, double t) {
    if (identical(a, b)) return a;
    return PinTheme(
      width: lerpDouble(a?.width, b?.width, t),
      height: lerpDouble(a?.height, b?.height, t),
      margin: EdgeInsetsGeometry.lerp(a?.margin, b?.margin, t),
      padding: EdgeInsetsGeometry.lerp(a?.padding, b?.padding, t),
      textStyle: TextStyle.lerp(a?.textStyle, b?.textStyle, t),
      decoration: Decoration.lerp(a?.decoration, b?.decoration, t),
      constraints: BoxConstraints.lerp(a?.constraints, b?.constraints, t),
      placeholder: t < 0.5 ? a?.placeholder : b?.placeholder,
      alignment: AlignmentGeometry.lerp(a?.alignment, b?.alignment, t),
    );
  }

  /// Create a new [PinTheme] from the current instance
  PinTheme copyWith({
    double? width,
    double? height,
    TextStyle? textStyle,
    BoxConstraints? constraints,
    Decoration? decoration,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Widget? placeholder,
    AlignmentGeometry? alignment,
  }) {
    return PinTheme(
      width: width ?? this.width,
      height: height ?? this.height,
      textStyle: textStyle ?? this.textStyle,
      constraints: constraints ?? this.constraints,
      decoration: decoration ?? this.decoration,
      padding: padding ?? this.padding,
      margin: margin ?? this.margin,
      placeholder: placeholder ?? this.placeholder,
      alignment: alignment ?? this.alignment,
    );
  }

  /// Returns this theme with the non-null properties of [other] on top, like
  /// [TextStyle.merge]. Text styles are merged as well, a decoration replaces
  /// the whole decoration.
  PinTheme merge(PinTheme? other) {
    if (other == null) return this;
    return copyWith(
      width: other.width,
      height: other.height,
      textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
      constraints: other.constraints,
      decoration: other.decoration,
      padding: other.padding,
      margin: other.margin,
      placeholder: other.placeholder,
      alignment: other.alignment,
    );
  }

  @override
  String toString() =>
      'PinTheme(width: $width, height: $height, textStyle: $textStyle, margin: $margin, padding: $padding, constraints: $constraints, decoration: $decoration, placeholder: $placeholder, alignment: $alignment)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PinTheme &&
          width == other.width &&
          height == other.height &&
          margin == other.margin &&
          padding == other.padding &&
          textStyle == other.textStyle &&
          decoration == other.decoration &&
          constraints == other.constraints &&
          placeholder == other.placeholder &&
          alignment == other.alignment);

  @override
  int get hashCode => Object.hash(
    PinTheme,
    width,
    height,
    margin,
    padding,
    textStyle,
    decoration,
    constraints,
    placeholder,
    alignment,
  );
}

/// Provides the [PinThemes] of every descendant [Pinput] that has no
/// [Pinput.theme], so an app can style its pins in one place.
class DefaultPinThemes extends InheritedWidget {
  /// Creates a widget that provides [themes] to its descendants.
  const DefaultPinThemes({
    required this.themes,
    required super.child,
    super.key,
  });

  /// The themes of the descendant [Pinput] widgets.
  final PinThemes themes;

  /// The closest [themes] above [context], or null if there is none.
  static PinThemes? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DefaultPinThemes>()?.themes;

  @override
  bool updateShouldNotify(DefaultPinThemes oldWidget) =>
      themes != oldWidget.themes;

  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      'DefaultPinThemes(themes: $themes)';
}

/// Themes of the pin items, resolved per [PinItemStateType].
///
/// Mirrors [WidgetStateProperty]:
/// ```dart
/// Pinput(
///   theme: PinThemes(
///     fallback: base,
///     focused: PinTheme(decoration: focusedDecoration),
///   ),
/// )
///
/// Pinput(
///   theme: PinThemes.resolveWith((item, validation) => switch (item.type) {
///     PinItemStateType.focused => focused,
///     PinItemStateType.filled => base,
///     PinItemStateType.empty => base,
///     PinItemStateType.disabled => base,
///     PinItemStateType.error => error,
///   }),
/// )
/// ```
///
/// Implement this class to share a theme as your own type; only [resolve] is
/// required.
// ignore: one_member_abstracts
abstract class PinThemes {
  /// Abstract const constructor for subclasses.
  const PinThemes._();

  /// Uses [fallback] for every state, with the theme of the current state merged
  /// on top. A state theme only needs the properties that differ, see
  /// [PinTheme.merge].
  ///
  /// Without a [fallback] the built-in look is used, which marks the focused,
  /// disabled and error states. With a [fallback], a state without its own theme
  /// looks like the fallback, so set [error] to make the pins show
  /// [PinValidationState.invalid].
  ///
  /// [valid] and [validating] are merged on top of the state theme of every pin
  /// that is not disabled or in the error state, while the app supplies
  /// [PinValidationState.valid] or [PinValidationState.validating]. When they
  /// are null, validation does not change the look of the pins.
  const factory PinThemes({
    PinTheme? fallback,
    PinTheme? focused,
    PinTheme? filled,
    PinTheme? empty,
    PinTheme? disabled,
    PinTheme? error,
    PinTheme? valid,
    PinTheme? validating,
  }) = _PinThemesNamed;

  /// Resolves the theme with [callback] and uses the result as it is; call
  /// [PinTheme.merge] to derive it from a base theme. Use a `switch` without a
  /// wildcard to get compile-time exhaustiveness over [PinItemStateType].
  const factory PinThemes.resolveWith(PinThemeResolver callback) =
      _PinThemesResolveWith;

  /// Uses [theme] in every state, so focus, disabled input and errors do not
  /// change the look of the pins.
  const factory PinThemes.all(PinTheme theme) = _PinThemesAll;

  /// Returns the theme for [item] under the current [validation] state.
  PinTheme resolve(PinItemState item, PinValidationState validation);
}

class _PinThemesResolveWith extends PinThemes {
  const _PinThemesResolveWith(this._callback) : super._();

  final PinThemeResolver _callback;

  @override
  PinTheme resolve(PinItemState item, PinValidationState validation) =>
      _callback(item, validation);

  @override
  String toString() => 'PinThemes.resolveWith(...)';
}

class _PinThemesAll extends PinThemes {
  const _PinThemesAll(this._theme) : super._();

  final PinTheme _theme;

  @override
  PinTheme resolve(PinItemState item, PinValidationState validation) => _theme;

  @override
  bool operator ==(Object other) =>
      other is _PinThemesAll &&
      runtimeType == other.runtimeType &&
      _theme == other._theme;

  @override
  int get hashCode => Object.hash(runtimeType, _theme);

  @override
  String toString() => 'PinThemes.all($_theme)';
}

class _PinThemesNamed extends PinThemes {
  const _PinThemesNamed({
    this.fallback,
    this.focused,
    this.filled,
    this.empty,
    this.disabled,
    this.error,
    this.valid,
    this.validating,
  }) : super._();

  final PinTheme? fallback;
  final PinTheme? focused;
  final PinTheme? filled;
  final PinTheme? empty;
  final PinTheme? disabled;
  final PinTheme? error;
  final PinTheme? valid;
  final PinTheme? validating;

  @override
  PinTheme resolve(PinItemState item, PinValidationState validation) {
    final theme = switch (item.type) {
      PinItemStateType.focused => (fallback ?? PinTheme._defaultFocused).merge(
        focused,
      ),
      PinItemStateType.filled => (fallback ?? PinTheme.defaults).merge(filled),
      PinItemStateType.empty => (fallback ?? PinTheme.defaults).merge(empty),
      PinItemStateType.disabled =>
        (fallback ?? PinTheme._defaultDisabled).merge(disabled),
      PinItemStateType.error => (fallback ?? PinTheme._defaultError).merge(
        error,
      ),
    };
    return switch ((item.type, validation)) {
      (PinItemStateType.disabled || PinItemStateType.error, _) => theme,
      (_, PinValidationValid()) => theme.merge(valid),
      (_, PinValidationValidating()) => theme.merge(validating),
      _ => theme,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is _PinThemesNamed &&
      runtimeType == other.runtimeType &&
      fallback == other.fallback &&
      focused == other.focused &&
      filled == other.filled &&
      empty == other.empty &&
      disabled == other.disabled &&
      error == other.error &&
      valid == other.valid &&
      validating == other.validating;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    fallback,
    focused,
    filled,
    empty,
    disabled,
    error,
    valid,
    validating,
  );

  @override
  String toString() =>
      'PinThemes(fallback: $fallback, focused: $focused, filled: $filled, empty: $empty, disabled: $disabled, error: $error, valid: $valid, validating: $validating)';
}
