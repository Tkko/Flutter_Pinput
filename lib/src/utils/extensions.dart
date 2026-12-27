part of '../pinput.dart';

/// Helper methods for Pinput to easily set, delete, append the value programmatically
/// ``` dart
/// final controller = TextEditingController();
///
/// controller.setText('1234');
///
/// Pinput(
///   controller: controller,
/// );
/// ```
///
extension PinputControllerExt on TextEditingController {
  /// The number of pins in the value, counted in user-perceived characters.
  int get pinLength => text.characters.length;

  /// Sets Pinput value
  void setText(String pin) {
    _setPin(pin);
  }

  /// Deletes the last pin of the value.
  void deleteLastPin() {
    if (text.isEmpty) return;
    _setPin(text.characters.skipLast(1).string);
  }

  /// Appends [pin] at the end of the value. A [Pinput] using this controller
  /// ignores what goes past [Pinput.length].
  void appendPin(String pin) {
    _setPin('$text$pin');
  }

  /// Sets the text and the cursor in one step, so listeners run once and never
  /// see the invalid selection that the [text] setter leaves.
  void _setPin(String pin) {
    value = TextEditingValue(
      text: pin,
      selection: TextSelection.collapsed(offset: pin.length),
    );
  }

  /// Moves cursor at the end
  void moveCursorToEnd() {
    selection = TextSelection.collapsed(offset: text.length);
  }
}

/// The red text color of a `MaterialApp` outside of any `Material`. It is the same
/// in light and dark apps.
const _materialFallbackTextColor = Color(0xD0FF0000);

/// Whether [context] is in a dark part of the app. Pinput doesn't depend on a
/// design system, so the text color is the only hint about the app theme.
bool _isDarkContext(BuildContext context) {
  final textColor = DefaultTextStyle.of(context).style.color;
  if (textColor != null && textColor != _materialFallbackTextColor) {
    return textColor.computeLuminance() > 0.5;
  }
  return MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark;
}
