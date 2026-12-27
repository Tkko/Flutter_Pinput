part of '../pinput.dart';

class _PinputSelectionGestureDetectorBuilder
    extends TextSelectionGestureDetectorBuilder {
  _PinputSelectionGestureDetectorBuilder({required _PinputState state})
    : _state = state,
      super(delegate: state);

  final _PinputState _state;

  /// Whether the current long press leaves the cursor where it is.
  bool _longPressKeepsCursor = false;

  @override
  void onForcePressStart(details) {
    super.onForcePressStart(details);
    if (delegate.selectionEnabled && shouldShowSelectionToolbar) {
      editableText.showToolbar();
    }
  }

  @override
  void onSingleTapUp(details) {
    _state._handleTap(
      details.kind,
      moveCursor: () {
        // A toggling tap skips super, which would decide based on the position
        // in the hidden text layout and could toggle the toolbar a second time.
        if (_state._canToggleToolbarOnTap(details.kind)) return;
        // The tap is outside the pin boxes (separators, padding).
        _keepCursor(() => super.onSingleTapUp(details));
      },
    );
  }

  /// Desktop platforms already move the cursor when the pointer goes down. The
  /// tapped pin moves it itself, once the gesture turns out to be a tap.
  @override
  void onTapDown(TapDragDownDetails details) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
        _keepCursor(() => super.onTapDown(details));
      case TargetPlatform.android:
      case TargetPlatform.fuchsia:
      case TargetPlatform.iOS:
        super.onTapDown(details);
    }
  }

  /// Runs [action], which may move the cursor to a position derived from the
  /// hidden text layout, and puts the cursor back.
  void _keepCursor(VoidCallback action) {
    final controller = _state._effectiveController;
    final selection = controller.selection;
    final pinTapSelection = _state._pinTapSelection;
    action();
    if (_state.widget.editMode == PinEditMode.none) return;
    _state._pinTapSelection = pinTapSelection;
    controller.selection = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: controller.text.length);
  }

  @override
  void onSingleLongTapEnd(LongPressEndDetails details) {
    super.onSingleLongTapEnd(details);
    if (_longPressKeepsCursor && shouldShowSelectionToolbar) {
      // Without a selection change there may be no selection overlay yet, and
      // then only toggleToolbar can open the menu.
      editableText
        ..hideToolbar(false)
        ..toggleToolbar(false);
    }
    _state.widget.onLongPress?.call();
  }

  @override
  void onSingleLongTapStart(details) {
    // On these platforms a long press on a focused field moves the cursor to the
    // finger. The position would come from the hidden text layout, not from the
    // pins, and typing there could clear the pins after it.
    _longPressKeepsCursor =
        delegate.selectionEnabled &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS) &&
        _state.widget.editMode != PinEditMode.none &&
        renderEditable.hasFocus &&
        !renderEditable.readOnly;
    if (_longPressKeepsCursor) {
      _state._requestKeyboard();
    } else {
      super.onSingleLongTapStart(details);
    }
    if (delegate.selectionEnabled) {
      Feedback.forLongPress(_state.context);
    }
  }

  @override
  void onSingleLongTapMoveUpdate(LongPressMoveUpdateDetails details) {
    if (!_longPressKeepsCursor) super.onSingleLongTapMoveUpdate(details);
  }
}
