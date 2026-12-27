part of '../pinput.dart';

/// Keyboard and autofill settings of the hidden input behind the pins.
@immutable
class PinKeyboard {
  /// Creates a keyboard configuration.
  const PinKeyboard({
    this.type = TextInputType.number,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.keyboardAppearance,
    this.enableSuggestions = true,
    this.autofillHints = const [AutofillHints.oneTimeCode],
  }) : assert(
         textInputAction != TextInputAction.newline,
         'Pinput is not multiline',
       );

  /// See [EditableText.keyboardType]
  final TextInputType type;

  /// See [EditableText.textCapitalization]
  final TextCapitalization textCapitalization;

  /// The type of action button to use for the keyboard.
  ///
  /// Defaults to [TextInputAction.done] if null.
  final TextInputAction? textInputAction;

  /// The appearance of the keyboard.
  /// This setting is only honored on iOS devices.
  /// If unset, it is dark when the ambient [DefaultTextStyle] has a light color,
  /// and follows the system brightness when that style has no color. Set it when
  /// the text color around the pins differs from the rest of the app.
  final Brightness? keyboardAppearance;

  /// See [EditableText.enableSuggestions]
  final bool enableSuggestions;

  /// See [EditableText.autofillHints]. Null disables autofill.
  final Iterable<String>? autofillHints;

  @override
  String toString() =>
      'PinKeyboard(type: $type, textCapitalization: $textCapitalization, textInputAction: $textInputAction, keyboardAppearance: $keyboardAppearance, enableSuggestions: $enableSuggestions, autofillHints: $autofillHints)';

  @override
  bool operator ==(Object other) =>
      other is PinKeyboard &&
      runtimeType == other.runtimeType &&
      type == other.type &&
      textCapitalization == other.textCapitalization &&
      textInputAction == other.textInputAction &&
      keyboardAppearance == other.keyboardAppearance &&
      enableSuggestions == other.enableSuggestions &&
      listEquals(autofillHints?.toList(), other.autofillHints?.toList());

  @override
  int get hashCode => Object.hash(
    runtimeType,
    type,
    textCapitalization,
    textInputAction,
    keyboardAppearance,
    enableSuggestions,
    autofillHints == null ? null : Object.hashAll(autofillHints!),
  );
}
