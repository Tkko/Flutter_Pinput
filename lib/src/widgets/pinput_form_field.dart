part of '../pinput.dart';

/// A [FormField] that contains a [Pinput].
///
/// It keeps the form value and the controller in sync, shows the validation
/// error on the pins, and restores the initial value when the [Form] is reset.
/// A reset calls [Pinput.onChanged], but not [Pinput.onCompleted].
///
/// ```dart
/// PinputFormField(
///   validator: (pin) => pin == '222222' ? null : 'Pin is incorrect',
///   onSaved: (pin) => code = pin,
/// )
/// ```
///
/// [validator] is synchronous. Show the result of an asynchronous check with
/// [forceErrorText], or with [Pinput.validationState] on a plain [Pinput].
///
/// The other parameters are the same as in [Pinput].
class PinputFormField extends FormField<String> {
  /// Creates a [FormField] that contains a [Pinput].
  ///
  /// Set either [controller] or [initialValue]. With a [controller], its text at
  /// the time the field is created is the initial value.
  ///
  /// [validationState] is shown while the field has no error.
  PinputFormField({
    this.controller,
    String? initialValue,
    super.validator,
    super.onSaved,
    super.onReset,
    super.forceErrorText,
    super.autovalidateMode,
    super.restorationId,
    this.length = _PinputConstants._defaultLength,
    PinThemes? theme,
    PinItemWidgetBuilder? itemBuilder,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onCompleted,
    ValueChanged<String>? onSubmitted,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    TapRegionCallback? onTapOutside,
    TapRegionUpCallback? onTapUpOutside,
    FocusNode? focusNode,
    PinLayout layout = const PinLayout(),
    PinAnimation animation = const PinAnimation.scale(),
    PinInputMode inputMode = PinInputMode.editable,
    bool autofocus = false,
    PinObscuring? obscuring,
    PinCursor cursor = const PinCursor.blinking(),
    PinEditMode editMode = PinEditMode.clearFollowing,
    bool? enableInteractiveSelection,
    HapticFeedbackType hapticFeedback = HapticFeedbackType.disabled,
    bool closeKeyboardWhenCompleted = true,
    PinKeyboard keyboard = const PinKeyboard(),
    List<TextInputFormatter> inputFormatters = const [],
    TextSelectionControls? selectionControls,
    MouseCursor? mouseCursor,
    PinValidationState validationState = const PinValidationState.idle(),
    PinErrorBuilder? errorBuilder,
    TextStyle? errorTextStyle,
    String? semanticsLabel,
    EdgeInsets scrollPadding = const EdgeInsets.all(20),
    EditableTextContextMenuBuilder? contextMenuBuilder =
        Pinput._defaultContextMenuBuilder,
    super.key,
  }) : assert(
         controller == null || initialValue == null,
         'Set the initial value on the controller',
       ),
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         enabled: inputMode != PinInputMode.disabled,
         builder: (field) {
           final state = field as _PinputFormFieldState;
           final errorText = state.errorText;
           return UnmanagedRestorationScope(
             bucket: state.bucket,
             child: Pinput(
               controller: state._effectiveController,
               validationState: errorText == null
                   ? validationState
                   : PinValidationState.invalid(errorText),
               restorationId: restorationId,
               length: length,
               theme: theme,
               itemBuilder: itemBuilder,
               onChanged: onChanged,
               onCompleted: onCompleted,
               onSubmitted: onSubmitted,
               onTap: onTap,
               onLongPress: onLongPress,
               onTapOutside: onTapOutside,
               onTapUpOutside: onTapUpOutside,
               focusNode: focusNode,
               layout: layout,
               animation: animation,
               inputMode: inputMode,
               autofocus: autofocus,
               obscuring: obscuring,
               cursor: cursor,
               editMode: editMode,
               enableInteractiveSelection: enableInteractiveSelection,
               hapticFeedback: hapticFeedback,
               closeKeyboardWhenCompleted: closeKeyboardWhenCompleted,
               keyboard: keyboard,
               inputFormatters: inputFormatters,
               selectionControls: selectionControls,
               mouseCursor: mouseCursor,
               errorBuilder: errorBuilder,
               errorTextStyle: errorTextStyle,
               semanticsLabel: semanticsLabel,
               scrollPadding: scrollPadding,
               contextMenuBuilder: contextMenuBuilder,
             ),
           );
         },
       );

  /// See [Pinput.controller]. If null, the field creates its own controller.
  final TextEditingController? controller;

  /// See [Pinput.length].
  final int length;

  @override
  FormFieldState<String> createState() => _PinputFormFieldState();
}

class _PinputFormFieldState extends FormFieldState<String> {
  RestorableTextEditingController? _controller;
  late final String _initialValue;

  /// Whether [reset] is writing the initial value to the controller.
  bool _isRestoringInitialValue = false;

  /// Whether the next [setState] is the one of [FormFieldState.reset].
  bool _isResettingValue = false;

  PinputFormField get _field => super.widget as PinputFormField;

  TextEditingController get _effectiveController =>
      _field.controller ?? _controller!.value;

  @override
  void initState() {
    super.initState();
    _initialValue = _cut(_field.initialValue ?? '');
    setValue(_initialValue);
    if (_field.controller == null) {
      _createLocalController(_valueOf(_initialValue));
    } else {
      _field.controller!.addListener(_handleControllerChanged);
    }
  }

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    super.restoreState(oldBucket, initialRestore);
    if (_controller != null) {
      registerForRestoration(_controller!, 'controller');
    }
    setValue(_cut(_effectiveController.text));
  }

  @override
  void didUpdateWidget(PinputFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_field.controller == oldWidget.controller) return;
    oldWidget.controller?.removeListener(_handleControllerChanged);
    if (_field.controller == null) {
      _createLocalController(oldWidget.controller!.value);
    } else {
      _field.controller!.addListener(_handleControllerChanged);
      setValue(_cut(_field.controller!.text));
      if (_controller != null) {
        unregisterFromRestoration(_controller!);
        _disposeLocalController();
      }
    }
  }

  @override
  void dispose() {
    _field.controller?.removeListener(_handleControllerChanged);
    _disposeLocalController();
    super.dispose();
  }

  @override
  void didChange(String? value) {
    super.didChange(value);
    if (_effectiveController.text != (value ?? '')) {
      _effectiveController.value = _valueOf(value ?? '');
    }
  }

  @override
  void reset() {
    // Set first, so the controller listener doesn't count it as a user edit.
    setValue(_initialValue);
    _isRestoringInitialValue = true;
    try {
      _effectiveController.value = _valueOf(_initialValue);
    } finally {
      _isRestoringInitialValue = false;
    }
    _isResettingValue = true;
    super.reset();
  }

  /// [FormFieldState.reset] sets the value to [FormField.initialValue], which
  /// follows the controller and can be the old text. Correct it in the same
  /// call, so [FormField.onReset] and [Form.onChanged] see what the pins show.
  @override
  void setState(VoidCallback fn) {
    final isResettingValue = _isResettingValue;
    _isResettingValue = false;
    super.setState(() {
      fn();
      if (isResettingValue) setValue(_cut(_effectiveController.text));
    });
  }

  void _handleControllerChanged() {
    final text = _effectiveController.text;
    // Pinput cuts longer text right after this, which runs the listener again.
    if (text != value && _cut(text) == text) didChange(text);
  }

  void _createLocalController(TextEditingValue value) {
    _controller = RestorableTextEditingController.fromValue(value)
      ..addListener(_handleControllerChanged);
    if (!restorePending) registerForRestoration(_controller!, 'controller');
  }

  void _disposeLocalController() {
    _controller?.removeListener(_handleControllerChanged);
    _controller?.dispose();
    _controller = null;
  }

  String _cut(String text) => text.characters.take(_field.length).string;

  static TextEditingValue _valueOf(String text) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}
