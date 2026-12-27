import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';

import 'helpers/helpers.dart';

void main() {
  late GlobalKey<FormState> form;
  late GlobalKey<FormFieldState<String>> field;

  setUp(() {
    form = GlobalKey();
    field = GlobalKey();
  });

  String? validate(String? pin) => pin == '1234' ? null : 'Incorrect code';

  Pinput pinput(WidgetTester tester) => tester.widget(find.byType(Pinput));

  Future<void> type(WidgetTester tester, String text) async {
    await tester.showKeyboard(find.byType(Pinput));
    tester.testTextInput.enterText(text);
    await tester.pumpAndSettle();
  }

  testWidgets('validates, saves and resets with the Form', (tester) async {
    String? saved;
    final changed = <String>[];
    await tester.pumpApp(
      Form(
        key: form,
        child: PinputFormField(
          key: field,
          length: 4,
          cursor: const PinCursor.hidden(),
          validator: validate,
          onSaved: (pin) => saved = pin,
          onChanged: (pin) {
            // The form value is already up to date in the callback.
            expect(field.currentState!.value, pin);
            changed.add(pin);
          },
        ),
      ),
    );
    await type(tester, '1111');
    expect(form.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Incorrect code'), findsOneWidget);

    await type(tester, '1234');
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved, '1234');

    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(field.currentState!.value, '');
    expect(field.currentState!.hasInteractedByUser, isFalse);
    expect(pinput(tester).controller!.text, '');
    expect(changed, ['1111', '1234', '']);
  });

  testWidgets('reset restores the initial value', (tester) async {
    await tester.pumpApp(
      Form(
        key: form,
        child: PinputFormField(key: field, length: 4, initialValue: '12'),
      ),
    );
    expect(field.currentState!.value, '12');
    pinput(tester).controller!.setText('99');
    expect(field.currentState!.value, '99');
    await tester.pump();
    form.currentState!.reset();
    await tester.pump();
    expect(field.currentState!.value, '12');
    expect(pinput(tester).controller!.text, '12');
  });

  testWidgets('follows and resets an external controller', (tester) async {
    final controller = TextEditingController(text: '12');
    addTearDown(controller.dispose);
    await tester.pumpApp(
      Form(
        key: form,
        child: PinputFormField(key: field, length: 4, controller: controller),
      ),
    );
    expect(field.currentState!.value, '12');

    controller.setText('12345');
    expect(field.currentState!.value, '1234');
    // Rebuilding makes FormField.initialValue follow the controller.
    await tester.pumpApp(
      Form(
        key: form,
        child: PinputFormField(key: field, length: 4, controller: controller),
      ),
    );
    form.currentState!.reset();
    await tester.pump();
    expect(field.currentState!.value, '12');
    expect(controller.text, '12');

    field.currentState!.didChange('34');
    expect(controller.text, '34');
  });

  testWidgets('the form value follows the pins in onReset', (tester) async {
    final controller = TextEditingController(text: '12');
    addTearDown(controller.dispose);
    final inOnReset = <String?>[];
    final inFormChange = <String?>[];
    await tester.pumpApp(
      Form(
        key: form,
        onChanged: () => inFormChange.add(field.currentState!.value),
        child: PinputFormField(
          key: field,
          length: 4,
          controller: controller,
          cursor: const PinCursor.hidden(),
          validator: validate,
          onReset: () {
            inOnReset.add(field.currentState!.value);
            controller.clear();
          },
        ),
      ),
    );
    await type(tester, '1111');
    form.currentState!.validate();
    await tester.pumpAndSettle();
    expect(find.text('Incorrect code'), findsOneWidget);
    inFormChange.clear();

    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(inOnReset, ['12']);
    expect(inFormChange, isNotEmpty);
    expect(inFormChange, isNot(contains('1111')));
    expect(controller.text, '');
    expect(field.currentState!.value, '');
    expect(find.text('Incorrect code'), findsNothing);
  });

  testWidgets('reset does not complete the PIN again', (tester) async {
    final changed = <String>[];
    final completed = <String>[];
    await tester.pumpApp(
      Form(
        key: form,
        child: PinputFormField(
          key: field,
          length: 4,
          initialValue: '1234',
          onChanged: changed.add,
          onCompleted: completed.add,
        ),
      ),
    );
    await type(tester, '5678');
    expect(completed, ['5678']);

    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(field.currentState!.value, '1234');
    expect(changed, ['5678', '1234']);
    expect(completed, ['5678']);

    await type(tester, '5678');
    expect(completed, ['5678', '5678']);
  });

  testWidgets('cuts an over-long initial value', (tester) async {
    final controller = TextEditingController(text: '12345');
    addTearDown(controller.dispose);
    await tester.pumpApp(
      PinputFormField(key: field, length: 4, controller: controller),
    );
    await tester.pump();
    expect(field.currentState!.value, '1234');
    expect(controller.text, '1234');
    expect(field.currentState!.hasInteractedByUser, isFalse);
  });

  testWidgets('supports swapping controllers', (tester) async {
    final a = TextEditingController(text: '1');
    final b = TextEditingController(text: '2');
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    Future<void> pump(TextEditingController? controller) => tester.pumpApp(
      PinputFormField(key: field, length: 4, controller: controller),
    );
    await pump(a);
    await pump(b);
    expect(field.currentState!.value, '2');
    a.text = '9';
    expect(field.currentState!.value, '2');
    await pump(null);
    expect(field.currentState!.value, '2');
    pinput(tester).controller!.text = '3';
    expect(field.currentState!.value, '3');
    b.text = '8';
    expect(field.currentState!.value, '3');
    await pump(a);
    expect(field.currentState!.value, '9');
    expect(tester.takeException(), isNull);
  });

  // https://github.com/Tkko/Flutter_Pinput/issues/232
  testWidgets('autovalidateMode validates while typing', (tester) async {
    await tester.pumpApp(
      PinputFormField(
        length: 4,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        cursor: const PinCursor.hidden(),
        validator: validate,
      ),
    );
    expect(find.text('Incorrect code'), findsNothing);
    await type(tester, '1');
    expect(find.text('Incorrect code'), findsOneWidget);
    await type(tester, '1234');
    expect(find.text('Incorrect code'), findsNothing);
  });

  testWidgets('field errors win over validationState', (tester) async {
    Future<void> pump(String? error) => tester.pumpApp(
      PinputFormField(
        validationState: const PinValidationState.valid(),
        forceErrorText: error,
      ),
    );
    await pump(null);
    expect(pinput(tester).validationState, const PinValidationState.valid());
    await pump('Expired');
    expect(
      pinput(tester).validationState,
      const PinValidationState.invalid('Expired'),
    );
  });

  testWidgets('restores its value', (tester) async {
    await tester.pumpWidget(
      RootRestorationScope(
        restorationId: 'root',
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: PinputFormField(key: field, length: 4, restorationId: 'pin'),
          ),
        ),
      ),
    );
    pinput(tester).controller!.setText('123');
    await tester.pump();
    await tester.restartAndRestore();
    expect(field.currentState!.value, '123');
    expect(pinput(tester).controller!.text, '123');
  });

  // errorBuilder and errorTextStyle can't be combined.
  for (final buildsError in [true, false]) {
    testWidgets(
      'forwards every Pinput parameter, ${buildsError ? 'errorBuilder' : 'errorTextStyle'}',
      (tester) async {
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);
        void onText(String _) {}
        void onVoid() {}
        void onOutside(PointerDownEvent _) {}
        void onUpOutside(PointerUpEvent _) {}
        Widget onError(BuildContext _, String? _, String _) => const SizedBox();
        Widget onMenu(BuildContext _, EditableTextState _) => const SizedBox();
        final expected = Pinput(
          length: 5,
          theme: const PinThemes(base: PinTheme(width: 9)),
          onChanged: onText,
          onCompleted: onText,
          onSubmitted: onText,
          onTap: onVoid,
          onLongPress: onVoid,
          onTapOutside: onOutside,
          onTapUpOutside: onUpOutside,
          focusNode: focusNode,
          layout: const PinLayout(spacing: 1),
          animation: const PinAnimation.fade(),
          inputMode: PinInputMode.readOnly,
          obscuring: const PinObscuring(),
          cursor: const PinCursor.hidden(),
          editMode: PinEditMode.none,
          enableInteractiveSelection: false,
          hapticFeedback: HapticFeedbackType.vibrate,
          closeKeyboardWhenCompleted: false,
          keyboard: const PinKeyboard(type: TextInputType.text),
          mouseCursor: SystemMouseCursors.click,
          validationState: const PinValidationState.valid(),
          errorBuilder: buildsError ? onError : null,
          errorTextStyle: buildsError ? null : const TextStyle(fontSize: 3),
          semanticsLabel: 'Code',
          scrollPadding: EdgeInsets.zero,
          contextMenuBuilder: onMenu,
        );
        await tester.pumpApp(
          PinputFormField(
            length: expected.length,
            theme: expected.theme,
            onChanged: onText,
            onCompleted: onText,
            onSubmitted: onText,
            onTap: onVoid,
            onLongPress: onVoid,
            onTapOutside: onOutside,
            onTapUpOutside: onUpOutside,
            focusNode: focusNode,
            layout: expected.layout,
            animation: expected.animation,
            inputMode: expected.inputMode,
            obscuring: expected.obscuring,
            cursor: expected.cursor,
            editMode: expected.editMode,
            enableInteractiveSelection: expected.enableInteractiveSelection,
            hapticFeedback: expected.hapticFeedback,
            closeKeyboardWhenCompleted: expected.closeKeyboardWhenCompleted,
            keyboard: expected.keyboard,
            mouseCursor: expected.mouseCursor,
            validationState: expected.validationState,
            errorBuilder: expected.errorBuilder,
            errorTextStyle: expected.errorTextStyle,
            semanticsLabel: expected.semanticsLabel,
            scrollPadding: expected.scrollPadding,
            contextMenuBuilder: onMenu,
          ),
        );
        List<String> describe(Pinput widget) => [
          for (final node in widget.toDiagnosticsNode().getProperties())
            if (node.name != 'controller') '${node.name}: ${node.value}',
        ];
        expect(describe(pinput(tester)), describe(expected));
      },
    );
  }

  test('rejects parameters that would be ignored', () {
    Widget item(BuildContext _, PinItemState _) => const SizedBox();
    Widget error(BuildContext _, String? _, String _) => const SizedBox();
    const theme = PinThemes();
    const style = TextStyle(fontSize: 3);
    for (final create in <Widget Function()>[
      () => PinputFormField(length: 0),
      () => PinputFormField(itemBuilder: item, theme: theme),
      () => PinputFormField(errorBuilder: error, errorTextStyle: style),
      () => Pinput(errorBuilder: error, errorTextStyle: style),
    ]) {
      expect(create, throwsAssertionError);
    }
  });

  testWidgets('onCompleted runs after a failed validation', (tester) async {
    final completed = <(String, bool)>[];
    await tester.pumpApp(
      PinputFormField(
        key: field,
        length: 4,
        validator: (_) => 'Wrong',
        onCompleted: (pin) =>
            completed.add((pin, field.currentState!.hasError)),
      ),
    );
    pinput(tester).controller!.setText('1111');
    await tester.pump();
    expect(completed, [('1111', true)]);
  });

  testWidgets('has the same defaults as Pinput', (tester) async {
    await tester.pumpApp(PinputFormField());
    List<String> describe(Pinput widget) => [
      for (final node in widget.toDiagnosticsNode().getProperties())
        if (node.name != 'controller') '${node.name}: ${node.value}',
    ];
    expect(describe(pinput(tester)), describe(const Pinput()));
  });
}
