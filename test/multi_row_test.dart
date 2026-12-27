import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';
import 'package:pinput/src/utils/pin_rows.dart';

import 'helpers/helpers.dart';

void main() {
  /// Pumps [length] pins of 40x40 that show their index, in [width].
  Future<TextEditingController> pump(
    WidgetTester tester, {
    required PinLayout layout,
    int length = 6,
    double width = 600,
    String text = '',
    PinEditMode editMode = PinEditMode.clearFollowing,
    PinValidationState validationState = const PinValidationState.idle(),
    ValueChanged<String>? onCompleted,
    FocusOnKeyEventCallback? onUnhandledKey,
  }) async {
    final controller = TextEditingController(text: text);
    addTearDown(controller.dispose);
    await tester.pumpApp(
      Center(
        child: SizedBox(
          width: width,
          child: Focus(
            onKeyEvent: onUnhandledKey,
            child: Pinput(
              length: length,
              controller: controller,
              layout: layout,
              editMode: editMode,
              validationState: validationState,
              onCompleted: onCompleted,
              itemBuilder: (context, item) => Flexible(
                child: SizedBox(
                  key: ValueKey(item.index),
                  width: 40,
                  height: 40,
                  child: Text(item.value),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return controller;
  }

  Rect pin(WidgetTester tester, int index) =>
      tester.getRect(find.byKey(ValueKey(index)));

  testWidgets('pins stay in one row without pinsPerRow', (tester) async {
    await pump(tester, layout: const PinLayout());
    for (var i = 1; i < 6; i++) {
      expect(pin(tester, i).top, pin(tester, 0).top);
    }
  });

  testWidgets('pinsPerRow splits the pins into aligned rows', (tester) async {
    await pump(tester, layout: const PinLayout(pinsPerRow: 3));
    for (var i = 0; i < 3; i++) {
      expect(pin(tester, i).top, pin(tester, 0).top);
      expect(pin(tester, i + 3).left, pin(tester, i).left);
      expect(pin(tester, i + 3).top - pin(tester, i).bottom, 8);
    }
    expect(pin(tester, 1).left - pin(tester, 0).right, 8);
  });

  testWidgets('rowSpacing sets the gap between rows', (tester) async {
    await pump(tester, layout: const PinLayout(pinsPerRow: 3, rowSpacing: 20));
    expect(pin(tester, 3).top - pin(tester, 0).bottom, 20);
  });

  testWidgets('a pinsPerRow above the length keeps one row', (tester) async {
    await pump(tester, layout: const PinLayout(pinsPerRow: 10));
    expect(pin(tester, 5).top, pin(tester, 0).top);
  });

  testWidgets('every row follows mainAxisAlignment', (tester) async {
    await pump(tester, length: 5, layout: const PinLayout(pinsPerRow: 3));
    final center = pin(tester, 1).center.dx;
    expect((pin(tester, 3).left + pin(tester, 4).right) / 2, center);

    await pump(
      tester,
      length: 5,
      layout: const PinLayout(
        pinsPerRow: 3,
        mainAxisAlignment: MainAxisAlignment.start,
      ),
    );
    expect(pin(tester, 3).left, pin(tester, 0).left);
    expect(pin(tester, 0).left, tester.getRect(find.byType(Pinput)).left);
  });

  testWidgets('pins shrink per row instead of overflowing', (tester) async {
    await pump(
      tester,
      length: 12,
      width: 100,
      layout: const PinLayout(pinsPerRow: 4),
    );
    expect(tester.takeException(), isNull);
    expect(pin(tester, 0).width, 19);
    expect(pin(tester, 11).width, 19);
  });

  testWidgets('the separator between rows is left out', (tester) async {
    final indexes = <int>[];
    await pump(
      tester,
      layout: PinLayout(
        pinsPerRow: 3,
        separatorBuilder: (context, index) {
          indexes.add(index);
          return const Text('-');
        },
      ),
    );
    expect(indexes, [0, 1, 3, 4]);
    expect(find.text('-'), findsNWidgets(4));
  });

  testWidgets('textDirection applies to every row', (tester) async {
    await pump(
      tester,
      layout: const PinLayout(pinsPerRow: 3, textDirection: TextDirection.rtl),
    );
    expect(pin(tester, 0).left, greaterThan(pin(tester, 1).left));
    expect(pin(tester, 3).left, pin(tester, 0).left);
    expect(pin(tester, 3).top, greaterThan(pin(tester, 0).top));
  });

  testWidgets('a pin in a later row can be tapped and edited', (tester) async {
    final completed = <String>[];
    final controller = await pump(
      tester,
      layout: const PinLayout(pinsPerRow: 3),
      text: '123456',
      editMode: PinEditMode.overwrite,
      onCompleted: completed.add,
    );
    await tester.tapAt(pin(tester, 4).center);
    await tester.pump();
    expect(controller.selection, const TextSelection.collapsed(offset: 4));

    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '1234956',
        selection: TextSelection.collapsed(offset: 5),
      ),
    );
    await tester.pump();
    expect(controller.text, '123496');
    expect(completed, isEmpty);
  }, variant: TargetPlatformVariant.mobile());

  testWidgets('typing runs over the row break and completes', (tester) async {
    final completed = <String>[];
    await pump(
      tester,
      layout: const PinLayout(pinsPerRow: 3),
      onCompleted: completed.add,
    );
    await tester.enterText(find.byType(EditableText), '123');
    await tester.pump();
    expect(completed, isEmpty);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    expect(completed, ['123456']);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(3)),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the error is below the last row', (tester) async {
    await pump(
      tester,
      layout: const PinLayout(pinsPerRow: 3),
      validationState: const PinValidationState.invalid('Wrong'),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Wrong')).top,
      greaterThanOrEqualTo(pin(tester, 5).bottom),
    );
  });

  testWidgets('works with the built-in pins', (tester) async {
    await tester.pumpApp(
      const Center(
        child: SingleChildScrollView(
          child: Pinput(length: 16, layout: PinLayout(pinsPerRow: 4)),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // 4 pins of 56x60 per row with gaps of 8.
    expect(tester.getSize(find.byType(Pinput)), const Size(248, 264));
  });

  group('scrolling to the active row', () {
    const viewport = 400.0;

    /// Pumps 16 pins in 4 rows, 250 from the top of a scroll view that shows
    /// [viewport] pixels, as with an open keyboard.
    Future<TextEditingController> pumpScrollable(
      WidgetTester tester, {
      String text = '',
    }) async {
      final controller = TextEditingController(text: text);
      addTearDown(controller.dispose);
      await tester.pumpApp(
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: viewport,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 250),
                  Pinput(
                    length: 16,
                    controller: controller,
                    layout: const PinLayout(pinsPerRow: 4),
                    itemBuilder: (context, item) => SizedBox(
                      key: ValueKey(item.index),
                      width: 56,
                      height: 60,
                    ),
                  ),
                  const SizedBox(height: 900),
                ],
              ),
            ),
          ),
        ),
      );
      return controller;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    void expectVisible(WidgetTester tester, int index) {
      expect(pin(tester, index).top, greaterThanOrEqualTo(0));
      expect(pin(tester, index).bottom, lessThanOrEqualTo(viewport));
    }

    testWidgets('typing keeps the active pin visible', (tester) async {
      await pumpScrollable(tester);
      for (final count in [1, 5, 9, 13]) {
        await tester.enterText(
          find.byType(EditableText),
          '1234567890123456'.substring(0, count),
        );
        await settle(tester);
        expectVisible(tester, count);
      }
    });

    testWidgets('typing in a visible row does not scroll', (tester) async {
      await pumpScrollable(tester, text: '123456789012');
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -380),
      );
      await settle(tester);
      final top = pin(tester, 12).top;
      expectVisible(tester, 12);

      await tester.tapAt(pin(tester, 12).center);
      await tester.pump();
      await tester.enterText(find.byType(EditableText), '1234567890123');
      await settle(tester);
      expect(pin(tester, 12).top, top);
    });

    testWidgets('arrow keys scroll to the new row', (tester) async {
      await pumpScrollable(tester, text: '1234567890123456');
      await tester.tapAt(pin(tester, 1).center);
      await tester.pump();
      for (var row = 1; row < 4; row++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await settle(tester);
        expectVisible(tester, row * 4 + 1);
      }
    });
  });

  group('arrow keys', () {
    Future<TextEditingController> pumpFocused(
      WidgetTester tester, {
      int length = 12,
      required int tapped,
      PinLayout layout = const PinLayout(pinsPerRow: 4),
      PinEditMode editMode = PinEditMode.clearFollowing,
      String text = '123456789012',
      FocusOnKeyEventCallback? onUnhandledKey,
    }) async {
      final controller = await pump(
        tester,
        length: length,
        text: text,
        layout: layout,
        editMode: editMode,
        onUnhandledKey: onUnhandledKey,
      );
      await tester.tapAt(pin(tester, tapped).center);
      await tester.pump();
      return controller;
    }

    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
    }

    testWidgets('up and down move one row', (tester) async {
      final controller = await pumpFocused(tester, tapped: 5);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(controller.selection.baseOffset, 9);
      // There is no row below.
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(controller.selection.baseOffset, 9);
      await press(tester, LogicalKeyboardKey.arrowUp);
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(controller.selection.baseOffset, 1);
      // There is no row above.
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(controller.selection.baseOffset, 1);
      expect(controller.text, '123456789012');
    }, variant: TargetPlatformVariant.all());

    testWidgets('down stops at the end of a shorter last row', (tester) async {
      final controller = await pumpFocused(
        tester,
        length: 10,
        text: '1234567890',
        tapped: 7,
      );
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(controller.selection.baseOffset, 9);
    });

    testWidgets('down does not go past the first empty pin', (tester) async {
      final controller = await pumpFocused(tester, text: '12345', tapped: 3);
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(controller.selection.baseOffset, 5);
    });

    group('are left to the text field', () {
      final unhandled = <LogicalKeyboardKey>[];
      setUp(unhandled.clear);

      KeyEventResult record(FocusNode node, KeyEvent event) {
        if (event is KeyDownEvent) unhandled.add(event.logicalKey);
        return KeyEventResult.handled;
      }

      testWidgets('while an input method is composing', (tester) async {
        final controller = await pumpFocused(
          tester,
          tapped: 5,
          onUnhandledKey: record,
        );
        await press(tester, LogicalKeyboardKey.arrowUp);
        expect(unhandled, isEmpty);

        controller.value = controller.value.copyWith(
          composing: const TextRange(start: 0, end: 1),
        );
        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(unhandled, [LogicalKeyboardKey.arrowDown]);
      });

      testWidgets('with one row', (tester) async {
        await pumpFocused(
          tester,
          tapped: 5,
          layout: const PinLayout(),
          onUnhandledKey: record,
        );
        await press(tester, LogicalKeyboardKey.arrowDown);
        expect(unhandled, [LogicalKeyboardKey.arrowDown]);
      });

      testWidgets('with PinEditMode.none', (tester) async {
        await pumpFocused(
          tester,
          tapped: 5,
          editMode: PinEditMode.none,
          onUnhandledKey: record,
        );
        await press(tester, LogicalKeyboardKey.arrowUp);
        expect(unhandled, [LogicalKeyboardKey.arrowUp]);
      });
    });
  });

  // An assert rejects these values in debug mode, so a widget test can't.
  test('effectivePinsPerRow is safe without asserts', () {
    expect(effectivePinsPerRow(0, 16), 1);
    expect(effectivePinsPerRow(-4, 16), 1);
    expect(effectivePinsPerRow(4, 16), 4);
    expect(effectivePinsPerRow(20, 16), 16);
    expect(effectivePinsPerRow(null, 16), 16);
  });

  test('PinLayout checks and compares the row options', () {
    expect(() => PinLayout(pinsPerRow: 0), throwsAssertionError);
    expect(() => PinLayout(rowSpacing: 4), throwsAssertionError);
    expect(
      () => PinLayout(pinsPerRow: 2, rowSpacing: -1),
      throwsAssertionError,
    );
    const layout = PinLayout(pinsPerRow: 4, rowSpacing: 12);
    expect(layout, isNot(const PinLayout(pinsPerRow: 4)));
    expect(layout, isNot(const PinLayout(pinsPerRow: 2, rowSpacing: 12)));
    expect(layout.toString(), contains('pinsPerRow: 4, rowSpacing: 12.0'));
  });
}
