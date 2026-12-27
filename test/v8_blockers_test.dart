import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';

import 'helpers/helpers.dart';

void main() {
  Finder pinAt(int index) => find.byType(AnimatedContainer).at(index);

  TextEditingController newController([String? text]) {
    final controller = TextEditingController(text: text);
    addTearDown(controller.dispose);
    return controller;
  }

  Future<void> edit(WidgetTester tester, String text, int cursor) async {
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: cursor),
      ),
    );
    await tester.pump();
  }

  for (final mode in [PinEditMode.clearFollowing, PinEditMode.overwrite]) {
    testWidgets('a rejected character keeps the selected pin, ${mode.name}', (
      tester,
    ) async {
      final controller = newController('1234');
      await tester.pumpApp(
        Pinput(
          length: 4,
          controller: controller,
          editMode: mode,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
      );
      await tester.tap(pinAt(0));
      await tester.pump();
      await edit(tester, 'a234', 1);
      expect(controller.text, '1234');
      expect(
        controller.selection,
        const TextSelection(baseOffset: 0, extentOffset: 1),
      );

      // Typing an accepted character and deleting still work.
      await edit(tester, '9234', 1);
      final replaced = mode == PinEditMode.overwrite ? '9234' : '9';
      expect(controller.text, replaced);
      await tester.tap(pinAt(0));
      await tester.pump();
      await edit(tester, replaced.substring(1), 0);
      expect(controller.text, mode == PinEditMode.overwrite ? '234' : '');
    });
  }

  testWidgets('completing the PIN in onChanged calls onCompleted once', (
    tester,
  ) async {
    final controller = newController();
    final completed = <String>[];
    await tester.pumpApp(
      Pinput(
        length: 4,
        controller: controller,
        onChanged: (pin) {
          if (pin == '123') controller.setText('1234');
        },
        onCompleted: completed.add,
      ),
    );
    controller.setText('123');
    await tester.pump();
    expect(completed, ['1234']);
  });

  test('controller helpers notify once with the cursor at the end', () {
    final controller = newController();
    final values = <TextEditingValue>[];
    controller.addListener(() => values.add(controller.value));
    controller
      ..setText('12')
      ..appendPin('3')
      ..deleteLastPin();
    expect(values, [
      for (final text in ['12', '123', '12'])
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
    ]);
  });

  testWidgets('a selection set in onCompleted survives setText', (
    tester,
  ) async {
    final controller = newController();
    const all = TextSelection(baseOffset: 0, extentOffset: 4);
    await tester.pumpApp(
      Pinput(
        length: 4,
        controller: controller,
        onCompleted: (_) => controller.selection = all,
      ),
    );
    controller.setText('1234');
    await tester.pump();
    expect(controller.selection, all);
  });

  testWidgets('a zero blinkDuration shows a static cursor', (tester) async {
    Widget pinput(Duration blinkDuration) => Pinput(
      autofocus: true,
      cursor: PinCursor.blinking(
        blinkDuration: blinkDuration,
        child: const Text('cursor'),
      ),
    );
    await tester.pumpApp(pinput(Duration.zero));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('cursor'), findsOneWidget);

    await tester.pumpApp(pinput(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpApp(pinput(Duration.zero));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('cursor'), findsOneWidget);
  });

  testWidgets('typing past the last pin keeps it when there is a gap', (
    tester,
  ) async {
    final controller = newController('1234');
    await tester.pumpApp(
      Pinput(
        length: 4,
        controller: controller,
        editMode: PinEditMode.overwrite,
      ),
    );
    await tester.tap(pinAt(1));
    await tester.pump();
    await edit(tester, '134', 1);
    await tester.tap(pinAt(3));
    await tester.pump();
    await edit(tester, '1394', 3);
    expect(controller.text, '139');
    await edit(tester, '1398', 4);
    expect(controller.text, '139');
  });

  for (final (mode, cursor) in [
    (PinInputMode.editable, SystemMouseCursors.text),
    (PinInputMode.readOnly, SystemMouseCursors.text),
    (PinInputMode.disabled, SystemMouseCursors.basic),
    (PinInputMode.customKeyboard, SystemMouseCursors.basic),
  ]) {
    testWidgets('mouse cursor with ${mode.name}', (tester) async {
      await tester.pumpApp(Pinput(inputMode: mode));
      final gesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        pointer: 1,
      );
      await gesture.addPointer(location: tester.getCenter(pinAt(0)));
      await tester.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        cursor,
      );
    });
  }

  testWidgets('a multiline keyboard still shows the done action', (
    tester,
  ) async {
    await tester.pumpApp(
      const Pinput(
        autofocus: true,
        keyboard: PinKeyboard(type: TextInputType.multiline),
      ),
    );
    await tester.pump();
    expect(
      tester.testTextInput.setClientArgs!['inputAction'],
      'TextInputAction.done',
    );
  });

  testWidgets('PinKeyboard.appearance overrides the app brightness', (
    tester,
  ) async {
    await tester.pumpApp(
      const Pinput(keyboard: PinKeyboard(appearance: Brightness.dark)),
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).keyboardAppearance,
      Brightness.dark,
    );
  });

  group('PinputFormField', () {
    testWidgets('a shorter length is not a user edit', (tester) async {
      final controller = newController('123456');
      final field = GlobalKey<FormFieldState<String>>();
      for (final length in [6, 4]) {
        await tester.pumpApp(
          PinputFormField(
            key: field,
            length: length,
            controller: controller,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (_) => 'Wrong',
          ),
        );
        await tester.pump();
      }
      await tester.pump();
      expect(controller.text, '1234');
      expect(field.currentState!.value, '1234');
      expect(field.currentState!.hasInteractedByUser, isFalse);
      expect(field.currentState!.hasError, isFalse);
    });

    testWidgets('a shorter length also cuts the reset value', (tester) async {
      final field = GlobalKey<FormFieldState<String>>();
      final changes = <String>[];
      for (final length in [6, 4]) {
        await tester.pumpApp(
          PinputFormField(
            key: field,
            length: length,
            initialValue: '123456',
            onChanged: changes.add,
          ),
        );
        await tester.pump();
      }
      await tester.showKeyboard(find.byType(Pinput));
      tester.testTextInput.enterText('9');
      await tester.pump();
      field.currentState!.reset();
      await tester.pump();
      expect(field.currentState!.value, '1234');
      expect(changes, ['9', '1234']);
    });

    testWidgets('onChanged sees no error on reset', (tester) async {
      final field = GlobalKey<FormFieldState<String>>();
      final changes = <(String, bool)>[];
      await tester.pumpApp(
        PinputFormField(
          key: field,
          length: 4,
          validator: (_) => 'Wrong',
          onChanged: (pin) => changes.add((pin, field.currentState!.hasError)),
        ),
      );
      await tester.showKeyboard(find.byType(Pinput));
      tester.testTextInput.enterText('1234');
      await tester.pump();
      expect(field.currentState!.hasError, isTrue);
      changes.clear();
      field.currentState!.reset();
      expect(changes, [('', false)]);

      // Nothing changes on a second reset.
      field.currentState!.reset();
      expect(changes, hasLength(1));
    });

    testWidgets('didChange clears the error of the old PIN', (tester) async {
      final field = GlobalKey<FormFieldState<String>>();
      await tester.pumpApp(
        PinputFormField(key: field, length: 4, validator: (_) => 'Wrong'),
      );
      field.currentState!.didChange('1111');
      expect(field.currentState!.hasError, isTrue);
      field.currentState!.didChange('1111');
      expect(field.currentState!.hasError, isTrue);
      field.currentState!.didChange('12');
      expect(field.currentState!.hasError, isFalse);
      expect(field.currentState!.value, '12');
    });

    testWidgets('a controller listener edit during reset is reported', (
      tester,
    ) async {
      final controller = newController();
      final field = GlobalKey<FormFieldState<String>>();
      final changes = <String>[];
      await tester.pumpApp(
        PinputFormField(
          key: field,
          length: 4,
          controller: controller,
          onChanged: changes.add,
        ),
      );
      controller.setText('12');
      controller.addListener(() {
        if (controller.text.isEmpty) controller.setText('9');
      });
      changes.clear();
      field.currentState!.reset();
      expect(field.currentState!.value, '9');
      expect(changes, ['9']);
    });

    testWidgets('an edit in onReset is reported once', (tester) async {
      final controller = newController('12');
      final field = GlobalKey<FormFieldState<String>>();
      final changes = <String>[];
      await tester.pumpApp(
        PinputFormField(
          key: field,
          length: 4,
          controller: controller,
          onChanged: changes.add,
          onReset: controller.clear,
        ),
      );
      controller.setText('123');
      await tester.pump();
      changes.clear();
      field.currentState!.reset();
      expect(changes, ['']);
      expect(field.currentState!.value, '');
    });
  });
}
