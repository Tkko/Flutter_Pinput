import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';

import 'helpers/helpers.dart';

extension on WidgetTester {
  /// The blinking cursor never settles, so [pumpAndSettle] would time out.
  Future<void> settle() async {
    await pump();
    await pump(const Duration(seconds: 1));
  }
}

/// Regression tests for reports on GitHub.
void main() {
  // https://github.com/Tkko/Flutter_Pinput/issues/228
  testWidgets('Clearing an error while typing keeps the focus and keyboard', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var state = const PinValidationState.invalid('Invalid OTP');
    await tester.pumpApp(
      StatefulBuilder(
        builder: (context, setState) => Pinput(
          length: 4,
          focusNode: focusNode,
          validationState: state,
          onChanged: (_) =>
              setState(() => state = const PinValidationState.idle()),
        ),
      ),
    );
    await tester.tap(find.byType(Pinput));
    await tester.settle();
    expect(find.text('Invalid OTP'), findsOneWidget);

    tester.testTextInput.enterText('1');
    await tester.settle();
    expect(find.text('Invalid OTP'), findsNothing);
    expect(focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    tester.testTextInput.enterText('12');
    await tester.settle();
    expect(focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  // https://github.com/Tkko/Flutter_Pinput/issues/167
  testWidgets('A form validates a field with a custom keyboard', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpApp(
      Form(
        key: formKey,
        child: PinputFormField(
          length: 4,
          inputMode: PinInputMode.customKeyboard,
          validator: (pin) => pin == '2222' ? null : 'Pin is incorrect',
        ),
      ),
    );
    expect(formKey.currentState!.validate(), isFalse);
    await tester.settle();
    expect(find.text('Pin is incorrect'), findsOneWidget);
  });

  // https://github.com/Tkko/Flutter_Pinput/issues/163
  // https://github.com/Tkko/Flutter_Pinput/issues/204
  testWidgets('The first wrong PIN shows the error while focused', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpApp(
      PinputFormField(
        length: 4,
        focusNode: focusNode,
        closeKeyboardWhenCompleted: false,
        validator: (pin) => pin == '2222' ? null : 'Pin is incorrect',
      ),
    );
    await tester.tap(find.byType(Pinput));
    await tester.pump();
    tester.testTextInput.enterText('1234');
    await tester.settle();
    expect(focusNode.hasFocus, isTrue);
    expect(find.text('Pin is incorrect'), findsOneWidget);
  }, variant: TargetPlatformVariant.mobile());

  // https://github.com/Tkko/Flutter_Pinput/pull/159
  testWidgets('A resolver can style a filled pin that has the focus', (
    tester,
  ) async {
    const filled = BoxDecoration(color: Color(0xFF00FF00));
    const other = BoxDecoration(color: Color(0xFFFF0000));
    await tester.pumpApp(
      Pinput(
        length: 4,
        closeKeyboardWhenCompleted: false,
        theme: PinThemes.resolveWith(
          (item) => PinTheme(
            width: 40,
            height: 40,
            decoration: item.isFilled ? filled : other,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(Pinput));
    await tester.pump();
    tester.testTextInput.enterText('1234');
    await tester.settle();
    final decorations = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((pin) => pin.decoration);
    expect(decorations, everyElement(filled));
  });

  // https://github.com/Tkko/Flutter_Pinput/issues/231
  for (final text in ['', '1', '1234']) {
    for (final interactive in [null, false]) {
      testWidgets(
        'Long presses never throw with "$text", interactive: $interactive',
        (tester) async {
          final controller = TextEditingController(text: text);
          addTearDown(controller.dispose);
          // Leaves room for the context menu, so it doesn't cover the pins.
          await tester.pumpApp(
            Padding(
              padding: const EdgeInsets.only(top: 200),
              child: Pinput(
                length: 4,
                controller: controller,
                closeKeyboardWhenCompleted: false,
                enableInteractiveSelection: interactive,
              ),
            ),
          );
          for (var round = 0; round < 2; round++) {
            for (var pin = 0; pin < 4; pin++) {
              await tester.longPress(find.byType(AnimatedContainer).at(pin));
              await tester.settle();
              expect(tester.takeException(), isNull);
            }
          }
          expect(controller.text, text);
        },
        variant: TargetPlatformVariant.all(),
      );
    }
  }
}
