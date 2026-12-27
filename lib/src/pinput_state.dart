part of 'pinput.dart';

class _PinputState extends State<Pinput>
    with RestorationMixin, _PinputUtilsMixin
    implements TextSelectionGestureDetectorBuilderDelegate, AutofillClient {
  @override
  late bool forcePressEnabled;

  @override
  final GlobalKey<EditableTextState> editableTextKey =
      GlobalKey<EditableTextState>();

  @override
  bool get selectionEnabled =>
      _editableText?.widget.selectionEnabled ??
      (widget.enableInteractiveSelection ??
          (!_isEffectivelyReadOnly || widget.obscuring == null));

  @override
  String get autofillId => _editableText!.autofillId;

  @override
  String? get restorationId => widget.restorationId;

  final GlobalKey _rowsKey = GlobalKey();

  late TextEditingValue _recentControllerValue;
  late final _PinputSelectionGestureDetectorBuilder _gestureDetectorBuilder;
  RestorableTextEditingController? _controller;
  FocusNode? _focusNode;
  bool _isHovering = false;

  /// Slot kept unmasked for [PinObscuring.revealDuration].
  int? _revealedSlot;
  Timer? _revealTimer;
  List<String?> _revealBaseline = const [];

  String? get _errorText => switch (widget.validationState) {
    PinValidationInvalid(:final message) => message,
    _ => null,
  };

  TextEditingController get _effectiveController =>
      widget.controller ?? _controller!.value;

  @protected
  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_focusNode ??= FocusNode());

  @protected
  bool get hasError => widget.validationState is PinValidationInvalid;

  @protected
  bool get isEnabled => widget.inputMode != PinInputMode.disabled;

  bool get _isReadOnly => widget.inputMode == PinInputMode.readOnly;

  bool get _isEffectivelyReadOnly =>
      _isReadOnly || !isEnabled || !_useNativeKeyboard;

  bool get _useNativeKeyboard =>
      widget.inputMode != PinInputMode.customKeyboard;

  late List<String?> _slots;
  int _focusedSlotIndex = 0;
  TextSelection? _pinTapSelection;

  /// Selection the controller had before its most recent selection change.
  /// Used to revert selection changes that Pinput doesn't support.
  TextSelection? _selectionBeforeChange;

  bool get _hasPinTapSelection =>
      _pinTapSelection != null &&
      _effectiveController.selection == _pinTapSelection;

  void _syncSlotsFromExternalText(String text) {
    final chars = text.characters.toList();
    _slots = List<String?>.generate(
      widget.length,
      (index) => index < chars.length ? chars[index] : null,
    );
    _focusedSlotIndex = chars.length.clamp(0, widget.length);
  }

  TextEditingValue _editingValueForSlot(int index) {
    _focusedSlotIndex = index.clamp(0, widget.length);
    return TextEditingValue(
      text: pin,
      selection: TextSelection.collapsed(
        offset: _offsetForSlot(_focusedSlotIndex),
      ),
    );
  }

  TextEditingValue _replacePinText(String text) {
    _syncSlotsFromExternalText(text);
    return _editingValueForSlot(_focusedSlotIndex);
  }

  TextEditingValue _insertPinText(String text, int index) {
    // Past the last pin there is nothing to type into, also when a gap is left.
    if (index >= widget.length) {
      return _editingValueForSlot(index);
    }
    var currentSlot = index.clamp(0, widget.length - 1);
    if (_slots[currentSlot] == null) {
      currentSlot = min(currentSlot, _firstEmptySlotIndex);
    }
    for (final char in text.characters) {
      if (currentSlot >= widget.length) break;
      _slots[currentSlot++] = char;
    }
    if (widget.editMode == PinEditMode.clearFollowing) {
      _slots.fillRange(currentSlot, widget.length, null);
    }
    return _editingValueForSlot(currentSlot);
  }

  TextEditingValue _deletePinAt(int index) {
    var currentSlot = index.clamp(0, widget.length - 1);
    final clearFollowing =
        _slots[currentSlot] != null &&
        widget.editMode == PinEditMode.clearFollowing;
    if (_slots[currentSlot] == null && currentSlot > 0) {
      currentSlot--;
    }
    _slots[currentSlot] = null;
    if (clearFollowing) {
      _slots.fillRange(currentSlot + 1, widget.length, null);
    }
    return _editingValueForSlot(currentSlot);
  }

  int get _firstEmptySlotIndex {
    for (int i = 0; i < widget.length && i < _slots.length; i++) {
      if (_slots[i] == null || _slots[i]!.isEmpty) return i;
    }
    return widget.length;
  }

  String _slotValue(int index) {
    if (index >= 0 && index < widget.length && index < _slots.length) {
      return _slots[index] ?? '';
    }
    return '';
  }

  int _offsetForSlot(int slotIndex) {
    int count = 0;
    for (
      int i = 0;
      i < slotIndex && i < widget.length && i < _slots.length;
      i++
    ) {
      if (_slots[i] != null && _slots[i]!.isNotEmpty) {
        count += _slots[i]!.length;
      }
    }
    return count;
  }

  int _slotForOffset(int offset) {
    int currentOffset = 0;
    for (int i = 0; i < widget.length && i < _slots.length; i++) {
      if (currentOffset >= offset) return i;
      if (_slots[i] != null && _slots[i]!.isNotEmpty) {
        currentOffset += _slots[i]!.length;
      }
    }
    return widget.length;
  }

  int get _currentFilledCount =>
      _slots.where((s) => s != null && s.isNotEmpty).length;

  int get _currentLength => _effectiveController.value.text.characters.length;

  EditableTextState? get _editableText => editableTextKey.currentState;

  /// Index of the active pin.
  int get selectedIndex {
    if (widget.editMode == PinEditMode.none) return _firstEmptySlotIndex;
    final selection = _effectiveController.selection;
    if (selection.isValid && selection.baseOffset >= 0) {
      final leadingOffset = min(
        selection.start,
        _effectiveController.text.length,
      );
      // Gaps can give multiple slots the same text offset. Keep an explicitly
      // focused slot when the controller still points at its boundary.
      if (selection.isCollapsed &&
          _offsetForSlot(_focusedSlotIndex) == leadingOffset) {
        return _focusedSlotIndex.clamp(0, widget.length);
      }
      return _slotForOffset(leadingOffset).clamp(0, widget.length);
    }
    return _focusedSlotIndex.clamp(0, widget.length);
  }

  String get pin => _slots.map((s) => s ?? '').join('');

  bool get _completed =>
      _effectiveController.text.characters.length == widget.length &&
      _slots.length == widget.length &&
      _slots.every((s) => s != null && s.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _gestureDetectorBuilder = _PinputSelectionGestureDetectorBuilder(
      state: this,
    );
    if (widget.controller != null) {
      _recentControllerValue = widget.controller!.value;
      widget.controller!.addListener(_handleTextEditingControllerChanges);
    } else {
      _createLocalController();
      _recentControllerValue = TextEditingValue.empty;
    }

    _syncSlotsFromExternalText(widget.controller?.text ?? '');
    _revealBaseline = List.of(_slots);
    if (widget.controller != null) _scheduleExcessTextTrim();
    _effectiveFocusNode.canRequestFocus = isEnabled;
  }

  /// Cuts programmatic text down to [Pinput.length], matching what the input
  /// formatters do for typed text. Returns whether the text changed.
  bool _trimExcessText({bool notify = true}) {
    final chars = _effectiveController.text.characters;
    if (chars.length <= widget.length) return false;
    final text = chars.take(widget.length).string;
    final value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    if (!notify) _recentControllerValue = value;
    _effectiveController.value = value;
    return true;
  }

  /// Controllers can't be changed during build, so trim after the frame. The
  /// text was already there, so this isn't reported as a change.
  void _scheduleExcessTextTrim() {
    if (_effectiveController.text.characters.length <= widget.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _trimExcessText(notify: false);
    });
  }

  /// Keeps a single newly entered pin unmasked for a moment. Replacing several
  /// pins at once, like a paste, is masked immediately.
  void _revealEnteredPin() {
    final previous = _revealBaseline;
    _revealBaseline = List.of(_slots);
    _revealTimer?.cancel();
    _revealedSlot = null;
    final duration = widget.obscuring?.revealDuration ?? Duration.zero;
    if (duration <= Duration.zero) return;
    final entered = [
      for (var i = 0; i < _slots.length; i++)
        if (_slots[i] != null &&
            (i >= previous.length || _slots[i] != previous[i]))
          i,
    ];
    if (entered.length != 1) return;
    _revealedSlot = entered.single;
    _revealTimer = Timer(duration, () {
      if (mounted) setState(() => _revealedSlot = null);
    });
  }

  void _handleTextEditingControllerChanges() {
    // Setting the trimmed text runs this listener again.
    if (_trimExcessText()) return;
    final currentText = _effectiveController.value.text;
    final textChanged = _recentControllerValue.text != currentText;
    if (_recentControllerValue.selection != _effectiveController.selection) {
      _selectionBeforeChange = _recentControllerValue.selection;
      // Only valid for the onSelectionChanged call in the same call stack. That
      // callback also fires for unchanged selections, which don't get here.
      scheduleMicrotask(() => _selectionBeforeChange = null);
    }
    _recentControllerValue = _effectiveController.value;
    if (!_hasPinTapSelection) _pinTapSelection = null;

    final currentFilled = _slots.map((s) => s ?? '').join('');
    if (currentText != currentFilled) {
      _syncSlotsFromExternalText(currentText);
    }

    if (textChanged) {
      _revealEnteredPin();
      _onChanged(pin);
    }
  }

  void _onChanged(String pin) {
    final restoringValue = _formRestoringValue;
    // The form field reports this value itself, once its error is gone.
    if (pin == restoringValue) return;
    widget.onChanged?.call(pin);
    // onChanged can set another text, which has already been reported.
    if (!mounted || pin != this.pin) return;
    if (_completed && restoringValue == null) {
      // While the user edits a pin in the middle, the PIN is only "completed"
      // once the cursor reaches the end, so auto-submitting apps never receive
      // a half-edited code.
      final cursorAtEnd = selectedIndex == widget.length;
      if (cursorAtEnd) widget.onCompleted?.call(pin);
      if (cursorAtEnd) _maybeCloseKeyboard();
    }
  }

  /// The initial value that a [PinputFormField] is restoring, or null. A reset
  /// must not submit the PIN again.
  String? get _formRestoringValue =>
      context.findAncestorStateOfType<_PinputFormFieldState>()?._restoringValue;

  void _maybeCloseKeyboard() {
    if (widget.closeKeyboardWhenCompleted && selectedIndex == widget.length) {
      _effectiveFocusNode.unfocus();
    }
  }

  @override
  void didUpdateWidget(Pinput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller == null && oldWidget.controller != null) {
      _createLocalController(oldWidget.controller!.value);
    } else if (widget.controller != null && oldWidget.controller == null) {
      unregisterFromRestoration(_controller!);
      _controller!.removeListener(_handleTextEditingControllerChanges);
      _controller!.dispose();
      _controller = null;
    }

    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_handleTextEditingControllerChanges);
      widget.controller?.addListener(_handleTextEditingControllerChanges);
      _syncSlotsFromExternalText(_effectiveController.text);
      _recentControllerValue = _effectiveController.value;
      _pinTapSelection = null;
      _revealBaseline = List.of(_slots);
      _scheduleExcessTextTrim();
    } else if (widget.length != oldWidget.length) {
      _syncSlotsFromExternalText(_effectiveController.text);
      _revealBaseline = List.of(_slots);
      _scheduleExcessTextTrim();
    }

    _effectiveFocusNode.canRequestFocus = isEnabled;
  }

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    if (_controller != null) {
      _registerController();
      _syncSlotsFromExternalText(_controller!.value.text);
      _revealBaseline = List.of(_slots);
    }
  }

  void _registerController() {
    assert(_controller != null);
    registerForRestoration(_controller!, 'controller');
  }

  void _createLocalController([TextEditingValue? value]) {
    assert(_controller == null);
    _controller = value == null
        ? RestorableTextEditingController()
        : RestorableTextEditingController.fromValue(value);
    _controller!.addListener(_handleTextEditingControllerChanges);
    if (!restorePending) {
      _registerController();
    }
  }

  @override
  void dispose() {
    _revealTimer?.cancel();
    widget.controller?.removeListener(_handleTextEditingControllerChanges);
    _controller?.removeListener(_handleTextEditingControllerChanges);
    _controller?.dispose();
    _focusNode?.dispose();
    super.dispose();
  }

  void _requestKeyboard() {
    if (_effectiveFocusNode.canRequestFocus) {
      _editableText?.requestKeyboard();
    }
  }

  void _handleSelectionChanged(
    TextSelection selection,
    SelectionChangedCause? cause,
  ) {
    final textLength = _effectiveController.text.length;
    final previous = _selectionBeforeChange;
    _selectionBeforeChange = null;
    // The iOS keyboard's floating cursor (long press on the space bar) and force
    // press report their selection with this cause. Moving the cursor that way
    // isn't supported, so revert it. Arrow keys on a hardware keyboard use a
    // different cause and keep working.
    final canRestore =
        previous != null && previous.isValid && previous.end <= textLength;
    if (cause == SelectionChangedCause.forcePress && canRestore) {
      _effectiveController.selection = previous;
      return;
    }
    if (widget.editMode != PinEditMode.none) {
      if (selection.isCollapsed && selection.baseOffset > textLength) {
        _effectiveController.selection = TextSelection.collapsed(
          offset: textLength,
        );
      }
    } else {
      // Selecting part of the text is not allowed.
      final allSelected = selection.start == 0 && selection.end == textLength;
      final lastCharOffset = _effectiveController.text.characters
          .take(max(0, _currentLength - 1))
          .string
          .length;
      final lastCharSelected =
          selection.start == lastCharOffset && selection.end == textLength;
      if (!allSelected && !lastCharSelected) {
        _effectiveController.selection = TextSelection.collapsed(
          offset: textLength,
        );
      }
    }

    if (cause == SelectionChangedCause.longPress ||
        cause == SelectionChangedCause.drag) {
      _editableText?.bringIntoView(selection.extent);
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
      case TargetPlatform.android:
        break;
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        if (cause == SelectionChangedCause.drag) {
          _editableText?.hideToolbar();
        }
        break;
    }
  }

  /// Toggle the toolbar when a selection handle is tapped.
  void _handleSelectionHandleTapped() {
    if (_effectiveController.selection.isCollapsed) {
      _editableText!.toggleToolbar();
    }
  }

  void _handleHover(bool hovering) {
    if (hovering != _isHovering) {
      setState(() => _isHovering = hovering);
    }
  }

  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasDirectionality(context));
    final isDense = widget.layout.mainAxisAlignment == MainAxisAlignment.center;

    return isDense ? IntrinsicWidth(child: _buildPinput()) : _buildPinput();
  }

  Widget _buildPinput() {
    VoidCallback? handleDidGainAccessibilityFocus;
    forcePressEnabled = defaultTargetPlatform == TargetPlatform.iOS;
    if (defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows) {
      handleDidGainAccessibilityFocus = () {
        if (!_effectiveFocusNode.hasFocus &&
            _effectiveFocusNode.canRequestFocus) {
          _effectiveFocusNode.requestFocus();
        }
      };
    }

    return MouseRegion(
      cursor: _effectiveMouseCursor,
      onEnter: (PointerEnterEvent event) => _handleHover(true),
      onExit: (PointerExitEvent event) => _handleHover(false),
      child: TextFieldTapRegion(
        child: IgnorePointer(
          ignoring: !isEnabled || !_useNativeKeyboard,
          child: AnimatedBuilder(
            animation: _effectiveController,
            builder: (_, Widget? child) => Semantics(
              label: widget.semanticsLabel,
              maxValueLength: widget.length,
              currentValueLength: _currentFilledCount,
              enabled: isEnabled,
              validationResult: switch (widget.validationState) {
                PinValidationInvalid() => SemanticsValidationResult.invalid,
                PinValidationValid() => SemanticsValidationResult.valid,
                _ => SemanticsValidationResult.none,
              },
              onTap: _isReadOnly ? null : _semanticsOnTap,
              onDidGainAccessibilityFocus: handleDidGainAccessibilityFocus,
              onFocus: isEnabled
                  ? () {
                      if (_effectiveFocusNode.canRequestFocus &&
                          !_effectiveFocusNode.hasFocus) {
                        _effectiveFocusNode.requestFocus();
                      } else if (!_isReadOnly) {
                        _requestKeyboard();
                      }
                    }
                  : null,
              child: child,
            ),
            child: _gestureDetectorBuilder.buildGestureDetector(
              behavior: HitTestBehavior.translucent,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  // the editable need to be the full size, otherwise the focus is not correct when getting the render box from the focus
                  Positioned.fill(child: _withRowSupport(_buildEditable())),
                  _buildFields(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditable() {
    final formatters = <TextInputFormatter>[
      _RejectingTextInputFormatter([
        ...?widget.inputFormatters,
        if (widget.inputFormatters == null &&
            widget.keyboard.type == TextInputType.number)
          _separatorFormatter,
      ]),
      if (widget.editMode != PinEditMode.none)
        _PinOverwriteTextInputFormatter(this),
      LengthLimitingTextInputFormatter(
        widget.length,
        maxLengthEnforcement: MaxLengthEnforcement.enforced,
      ),
    ];

    return RepaintBoundary(
      child: UnmanagedRestorationScope(
        bucket: bucket,
        child: EditableText(
          key: editableTextKey,
          maxLines: 1,
          style: _PinputConstants._hiddenTextStyle,
          // Nobody sees this text, and scaling it would shift long presses.
          textScaler: TextScaler.noScaling,
          onChanged: (value) {
            _maybeUseHaptic(widget.hapticFeedback);
          },
          expands: false,
          showCursor: false,
          autocorrect: _autocorrect,
          autofillClient: this,
          showSelectionHandles: false,
          rendererIgnoresPointer: true,
          enableInteractiveSelection: widget.enableInteractiveSelection,
          enableIMEPersonalizedLearning: false,
          // EditableText defaults to a newline for TextInputType.multiline.
          textInputAction:
              widget.keyboard.textInputAction ?? TextInputAction.done,
          textCapitalization: widget.keyboard.textCapitalization,
          selectionColor: _PinputConstants._transparent,
          keyboardType: widget.keyboard.type,
          obscureText: widget.obscuring != null,
          onSubmitted: widget.onSubmitted,
          onTapOutside: widget.onTapOutside,
          onTapUpOutside: widget.onTapUpOutside,
          mouseCursor: MouseCursor.defer,
          focusNode: _effectiveFocusNode,
          textAlign: TextAlign.center,
          textDirection: widget.layout.textDirection,
          autofocus: widget.autofocus,
          inputFormatters: formatters,
          restorationId: 'pinput',
          clipBehavior: Clip.hardEdge,
          cursorColor: _PinputConstants._transparent,
          controller: _effectiveController,
          autofillHints: widget.keyboard.autofillHints,
          scrollPadding: widget.scrollPadding,
          selectionWidthStyle: BoxWidthStyle.tight,
          backgroundCursorColor: _PinputConstants._transparent,
          selectionHeightStyle: BoxHeightStyle.tight,
          enableSuggestions: widget.keyboard.enableSuggestions,
          contextMenuBuilder: widget.contextMenuBuilder,
          obscuringCharacter: widget.obscuring?._character ?? '•',
          onSelectionChanged: _handleSelectionChanged,
          onSelectionHandleTapped: _handleSelectionHandleTapped,
          readOnly: _isEffectivelyReadOnly,
          selectionControls: _pinputSelectionControls,
          keyboardAppearance:
              widget.keyboard.appearance ??
              (_isDarkContext(context) ? Brightness.dark : Brightness.light),
        ),
      ),
    );
  }

  Widget _withRowSupport(Widget editable) {
    return _ActiveRowRevealer(
      activeRow: _findActiveRow,
      scrollPadding: widget.scrollPadding,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _handleRowKeyEvent,
        child: editable,
      ),
    );
  }

  int get _pinsPerRow =>
      effectivePinsPerRow(widget.layout.pinsPerRow, widget.length);

  bool get _isComposing {
    final composing = _effectiveController.value.composing;
    return composing.isValid && !composing.isCollapsed;
  }

  RenderBox? _findActiveRow() {
    final rows = _rowsKey.currentContext?.findRenderObject();
    if (rows is! RenderFlex) return null;
    final activePin = selectedIndex.clamp(0, widget.length - 1);
    return rows.getChildrenAsList()[activePin ~/ _pinsPerRow];
  }

  /// Moves the cursor between rows. The hidden text has a single line, where the
  /// up and down arrow keys would jump to the start and the end.
  KeyEventResult _handleRowKeyEvent(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final down = const SingleActivator(
      LogicalKeyboardKey.arrowDown,
    ).accepts(event, keyboard);
    final up = const SingleActivator(
      LogicalKeyboardKey.arrowUp,
    ).accepts(event, keyboard);
    if (!up && !down ||
        _pinsPerRow >= widget.length ||
        widget.editMode == PinEditMode.none ||
        _isEffectivelyReadOnly ||
        // The keys choose a suggestion while an input method is composing.
        _isComposing) {
      return KeyEventResult.ignored;
    }
    final target = pinInAdjacentRow(
      index: selectedIndex.clamp(0, widget.length - 1),
      length: widget.length,
      pinsPerRow: _pinsPerRow,
      down: down,
    );
    if (target != null) {
      _editableText?.hideToolbar();
      _moveCursorToPin(target);
      _editableText?.bringIntoView(_effectiveController.selection.extent);
    }
    return KeyEventResult.handled;
  }

  /// With autocorrect off, iOS stops inserting the SMS code after the user typed
  /// and deleted a digit. Numeric keyboards never correct text, so it is only
  /// turned off for keyboards that could change a typed code.
  bool get _autocorrect {
    final type = widget.keyboard.type.index;
    return type == TextInputType.number.index ||
        type == TextInputType.phone.index;
  }

  MouseCursor get _effectiveMouseCursor {
    return WidgetStateProperty.resolveAs<MouseCursor>(
      widget.mouseCursor ??
          (_useNativeKeyboard
              ? WidgetStateMouseCursor.textable
              : SystemMouseCursors.basic),
      <WidgetState>{
        if (!isEnabled) WidgetState.disabled,
        if (_isHovering) WidgetState.hovered,
        if (_effectiveFocusNode.hasFocus) WidgetState.focused,
        if (hasError) WidgetState.error,
      },
    );
  }

  void _semanticsOnTap() {
    if (!_effectiveController.selection.isValid) {
      _effectiveController.selection = TextSelection.collapsed(
        offset: _effectiveController.text.length,
      );
    }
    _focusedSlotIndex = _firstEmptySlotIndex;
    _requestKeyboard();
  }

  bool _isFocusedPin(int index) =>
      hasFocus && index == selectedIndex.clamp(0, widget.length - 1);

  bool _isCursorAt(int index) =>
      isEnabled &&
      index == selectedIndex &&
      (_effectiveFocusNode.hasFocus || !_useNativeKeyboard);

  PinItemState _pinItemState(int index) => PinItemState(
    value: _slotValue(index),
    index: index,
    type: _getState(index),
    isFocused: isEnabled && _isFocusedPin(index),
    showCursor: _isCursorAt(index),
    validation: widget.validationState,
  );

  /// [PinAnimation.duration], unless the platform asks to reduce motion.
  Duration _animationDuration(BuildContext context) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
      ? Duration.zero
      : widget.animation.duration;

  PinItemStateType _getState(int index) {
    if (!isEnabled) {
      return PinItemStateType.disabled;
    }

    if (showErrorState) {
      return PinItemStateType.error;
    }

    if (_isFocusedPin(index)) {
      return PinItemStateType.focused;
    }

    if (widget.editMode != PinEditMode.none) {
      if (_slotValue(index).isNotEmpty) {
        return PinItemStateType.filled;
      }
      return PinItemStateType.empty;
    }

    if (index < selectedIndex) {
      return PinItemStateType.filled;
    }

    return PinItemStateType.empty;
  }

  /// Whether a tap should toggle the context menu, mirroring [TextField] on
  /// iOS: a finger tap on an already focused field toggles it.
  bool _canToggleToolbarOnTap(PointerDeviceKind kind) {
    final isTouch =
        kind == PointerDeviceKind.touch || kind == PointerDeviceKind.unknown;
    final isIOSTouch = defaultTargetPlatform == TargetPlatform.iOS && isTouch;
    final hasMenu = selectionEnabled && widget.contextMenuBuilder != null;
    final isReadOnlyCursor =
        _isEffectivelyReadOnly && _effectiveController.selection.isCollapsed;
    return isIOSTouch &&
        hasMenu &&
        _effectiveFocusNode.hasFocus &&
        !isReadOnlyCursor;
  }

  /// Shared handling for taps on and outside pin boxes. Like [TextField], the
  /// context menu only toggles when the tap didn't move the cursor.
  void _handleTap(PointerDeviceKind kind, {required VoidCallback moveCursor}) {
    final canToggleToolbar = _canToggleToolbarOnTap(kind);
    final selectionBeforeTap = _effectiveController.selection;
    final focusedSlotBeforeTap = _focusedSlotIndex;

    moveCursor();

    // Gap slots share a text offset, so compare the slot as well.
    final cursorMoved =
        selectionBeforeTap != _effectiveController.selection ||
        focusedSlotBeforeTap != _focusedSlotIndex;
    if (canToggleToolbar && !cursorMoved) {
      // Creates the selection overlay as well, which is null while
      // rendererIgnoresPointer is true.
      _editableText?.toggleToolbar(false);
    } else {
      _editableText?.hideToolbar();
    }
    _requestKeyboard();
    widget.onTap?.call();
  }

  void _onPinTap(int index, PointerDeviceKind kind) {
    if (!isEnabled) return;
    _handleTap(kind, moveCursor: () => _moveCursorToPin(index));
  }

  void _moveCursorToPin(int index) {
    if (widget.editMode == PinEditMode.none || _isReadOnly) return;
    _focusedSlotIndex = index.clamp(0, widget.length - 1);
    if (_slots[_focusedSlotIndex] == null) {
      _focusedSlotIndex = min(_focusedSlotIndex, _firstEmptySlotIndex);
    }
    final offset = _offsetForSlot(_focusedSlotIndex);
    // At offset zero a mobile keyboard may send no backspace edit. Selecting
    // the first digit gives it a native deletion target.
    _pinTapSelection = _focusedSlotIndex == 0 && _slotValue(0).isNotEmpty
        ? TextSelection(
            baseOffset: offset,
            extentOffset: offset + _slotValue(0).length,
          )
        : null;
    _effectiveController.selection =
        _pinTapSelection ?? TextSelection.collapsed(offset: offset);
    setState(() {});
  }

  /// Adds tap handling to a pin item without breaking [Flex] parent data when
  /// a custom builder returns [Flexible] / [Expanded].
  Widget _wrapWithPinTap(int index, Widget child) {
    Widget detector(Widget c) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (details) => _onPinTap(index, details.kind),
      child: c,
    );

    if (child is Flexible) {
      return Flexible(
        key: child.key,
        flex: child.flex,
        fit: child.fit,
        child: detector(child.child),
      );
    }
    return detector(child);
  }

  Widget _buildFields() {
    Widget onlyFields() {
      return _SeparatedRaw(
        separatorBuilder: widget.layout.separatorBuilder,
        spacing: widget.layout.spacing,
        pinsPerRow: _pinsPerRow,
        rowsKey: _rowsKey,
        rowSpacing: widget.layout.rowSpacing,
        mainAxisAlignment: widget.layout.mainAxisAlignment,
        textDirection: widget.layout.textDirection,
        children: Iterable<int>.generate(widget.length).map<Widget>((index) {
          final itemBuilder = widget.itemBuilder;
          if (itemBuilder != null) {
            final child = itemBuilder(context, _pinItemState(index));
            return _wrapWithPinTap(index, child);
          }

          return _PinItem(state: this, index: index);
        }).toList(),
      );
    }

    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _effectiveFocusNode,
          _effectiveController,
        ]),
        builder: (BuildContext context, Widget? child) {
          final content = Column(
            crossAxisAlignment: widget.layout.crossAxisAlignment,
            // The value is exposed by the EditableText. Without this the
            // pin content is announced a second time.
            children: [
              ExcludeSemantics(child: onlyFields()),
              _buildError(),
            ],
          );
          final duration = _animationDuration(context);
          // AnimatedSize marks itself dirty during layout when its animation
          // completes immediately, which throws.
          if (duration == Duration.zero) return content;
          return AnimatedSize(
            duration: duration,
            curve: widget.animation.curve,
            alignment: Alignment.topCenter,
            child: content,
          );
        },
      ),
    );
  }

  @protected
  bool get hasFocus {
    final isLastPin = selectedIndex == widget.length;
    return _effectiveFocusNode.hasFocus || (!_useNativeKeyboard && !isLastPin);
  }

  @protected
  bool get showErrorState {
    return hasError;
  }

  Widget _buildError() {
    if (!hasError) return const SizedBox.shrink();
    final errorText = _errorText;
    if (widget.errorBuilder != null) {
      return widget.errorBuilder!.call(context, errorText, pin);
    }

    if (errorText != null) {
      final isDark = _isDarkContext(context);
      final defaultErrorStyle = TextStyle(
        color: isDark
            ? _PinputConstants._defaultDarkErrorColor
            : _PinputConstants._defaultLightErrorColor,
        fontSize: 12,
        decoration: TextDecoration.none,
      );
      return Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, top: 8),
        child: Semantics(
          liveRegion: true,
          child: Text(
            errorText,
            style: defaultErrorStyle.merge(widget.errorTextStyle),
          ),
        ),
      );
    }

    assert(_debugWarnInvisibleError());
    return const SizedBox.shrink();
  }

  bool _debugDidWarnInvisibleError = false;

  /// Warns once when [PinValidationState.invalid] changes nothing on screen.
  bool _debugWarnInvisibleError() {
    if (_debugDidWarnInvisibleError || widget.itemBuilder != null) return true;
    final themes =
        widget.theme ??
        context.getInheritedWidgetOfExactType<DefaultPinThemes>()?.themes;
    if (themes is _PinThemesNamed &&
        themes.base != null &&
        themes.error == null) {
      _debugDidWarnInvisibleError = true;
      debugPrint(
        'Pinput: validationState is invalid() without a message, and theme has '
        'a base but no error theme, so the user sees no error. Set '
        'PinThemes(error: ...), pass a message, or use errorBuilder.',
      );
    }
    return true;
  }

  // AutofillClient implementation start.
  @override
  void autofill(TextEditingValue newEditingValue) =>
      _editableText!.autofill(newEditingValue);

  @override
  TextInputConfiguration get textInputConfiguration {
    final List<String>? autofillHints = widget.keyboard.autofillHints?.toList(
      growable: false,
    );
    final AutofillConfiguration autofillConfiguration = autofillHints != null
        ? AutofillConfiguration(
            uniqueIdentifier: autofillId,
            autofillHints: autofillHints,
            currentEditingValue: _effectiveController.value,
          )
        : AutofillConfiguration.disabled;

    return _editableText!.textInputConfiguration.copyWith(
      autofillConfiguration: autofillConfiguration,
    );
  }
}
