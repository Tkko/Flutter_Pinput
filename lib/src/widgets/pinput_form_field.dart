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
/// Without an [autovalidateMode], the PIN is validated when it is completed or
/// submitted, before [Pinput.onCompleted] or [Pinput.onSubmitted] is called. The
/// error disappears when the PIN is edited, but stays when it is cleared, so an
/// app can empty the pins and keep the message. Any other [autovalidateMode]
/// works as in a `TextFormField`; use [AutovalidateMode.disabled] to only
/// validate with [FormFieldState.validate].
///
/// [validator] is synchronous. Show the result of an asynchronous check with
/// [forceErrorText], or with [Pinput.validationState] on a plain [Pinput].
///
/// The other parameters are the same as in [Pinput].
class PinputFormField extends FormField<String> {
  /// Creates a [FormField] that contains a [Pinput].
  ///
  /// [onCompleted] is also called when [validator] returns an error, so check
  /// the PIN before you submit it from there.
  ///
  /// Set either [controller] or [initialValue]. With a [controller], its text at
  /// the time the field is created is the initial value.
  ///
  /// [validationState] is shown while the field has no error. It can't be
  /// [PinValidationState.invalid], because the [Form] would still count the field
  /// as valid; use [forceErrorText] for that.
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
    List<TextInputFormatter>? inputFormatters,
    MouseCursor? mouseCursor,
    PinValidationState validationState = const PinValidationState.idle(),
    PinErrorBuilder? errorBuilder,
    TextStyle? errorTextStyle,
    String? semanticsLabel,
    EdgeInsets scrollPadding = const EdgeInsets.all(20),
    EditableTextContextMenuBuilder? contextMenuBuilder =
        Pinput._defaultContextMenuBuilder,
    super.key,
  }) : assert(length > 0),
       assert(
         itemBuilder == null || theme == null,
         'theme is not used with itemBuilder, style the pins in the builder',
       ),
       assert(
         errorBuilder == null || errorTextStyle == null,
         'errorTextStyle is not used with errorBuilder, style the text in the '
         'builder',
       ),
       assert(
         controller == null || initialValue == null,
         'Set the initial value on the controller',
       ),
       assert(
         validationState is! PinValidationInvalid,
         'Use forceErrorText to show an error in a PinputFormField',
       ),
       _validatesOnCompletion = autovalidateMode == null,
       _onChanged = onChanged,
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         enabled: inputMode != PinInputMode.disabled,
         builder: (field) {
           final state = field as _PinputFormFieldState;
           final errorText = state.errorText;
           final validates =
               autovalidateMode == null &&
               validator != null &&
               inputMode != PinInputMode.disabled;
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
               onCompleted: validates
                   ? (pin) {
                       state.validate();
                       onCompleted?.call(pin);
                     }
                   : onCompleted,
               onSubmitted: validates
                   ? (pin) {
                       state.validate();
                       onSubmitted?.call(pin);
                     }
                   : onSubmitted,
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

  /// Whether [autovalidateMode] was omitted.
  final bool _validatesOnCompletion;

  final ValueChanged<String>? _onChanged;

  @override
  FormFieldState<String> createState() => _PinputFormFieldState();
}

class _PinputFormFieldState extends FormFieldState<String> {
  RestorableTextEditingController? _controller;
  late final String _initialValue;

  /// The initial value while [reset] writes it to the controller, else null.
  String? _restoringValue;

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
    if (_field.controller != oldWidget.controller) {
      _updateController(oldWidget);
    }
    // Pinput cuts the text after this frame. Set first, so the controller
    // listener doesn't count it as a user edit.
    if (_field.length != oldWidget.length) {
      setValue(_cut(_effectiveController.text));
    }
  }

  void _updateController(PinputFormField oldWidget) {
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
    final isEdit = value != this.value && (value ?? '').isNotEmpty;
    if (isEdit && _clearsErrorOnEdit) {
      // Set first, so Form.onChanged sees the new value.
      setValue(value);
      clearError();
    }
    super.didChange(value);
    if (_effectiveController.text != (value ?? '')) {
      _effectiveController.value = _valueOf(value ?? '');
    }
  }

  @override
  void reset() {
    // Set first, so the controller listener doesn't count it as a user edit.
    final initialValue = _cut(_initialValue);
    final changesPins = _effectiveController.text != initialValue;
    setValue(initialValue);
    _restoringValue = initialValue;
    try {
      _effectiveController.value = _valueOf(initialValue);
    } finally {
      _restoringValue = null;
    }
    _isResettingValue = true;
    super.reset();
    // Last, like in TextFormField, so the callback doesn't see the old error.
    // An edit in onReset has already been reported.
    if (changesPins && _effectiveController.text == initialValue) {
      _field._onChanged?.call(initialValue);
    }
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
    if (text == value || _cut(text) != text) return;
    didChange(text);
  }

  /// A form that validates while the user types updates the error itself.
  bool get _clearsErrorOnEdit =>
      hasError &&
      _field._validatesOnCompletion &&
      _field.forceErrorText == null &&
      switch (Form.maybeOf(context)?.widget.autovalidateMode) {
        null || AutovalidateMode.disabled || AutovalidateMode.onUnfocus => true,
        AutovalidateMode.always ||
        AutovalidateMode.onUserInteraction ||
        AutovalidateMode.onUserInteractionIfError => false,
      };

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
