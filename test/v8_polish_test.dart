import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';

import 'helpers/helpers.dart';

const _light = Color(0xFFDC2626);
const _dark = Color(0xFFF87171);

void main() {
  String? validate(String? pin) => pin == '1234' ? null : 'Wrong';

  Widget material(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme,
    home: Scaffold(body: Center(child: child)),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.showKeyboard(find.byType(Pinput));
    tester.testTextInput.enterText(text);
    await tester.pumpAndSettle();
  }

  group('PinputFormField validates on completion', () {
    PinputFormField field({
      Key? key,
      AutovalidateMode? mode,
      TextEditingController? controller,
      ValueChanged<String>? onCompleted,
      String? forceErrorText,
    }) => PinputFormField(
      key: key,
      length: 4,
      cursor: const PinCursor.hidden(),
      autovalidateMode: mode,
      controller: controller,
      onCompleted: onCompleted,
      forceErrorText: forceErrorText,
      validator: validate,
    );

    testWidgets('without a Form, and clears on edit', (tester) async {
      await tester.pumpApp(field());
      await type(tester, '111');
      expect(find.text('Wrong'), findsNothing);
      await type(tester, '1111');
      expect(find.text('Wrong'), findsOneWidget);
      await type(tester, '111');
      expect(find.text('Wrong'), findsNothing);
      await type(tester, '1234');
      expect(find.text('Wrong'), findsNothing);
    });

    testWidgets('before onCompleted, also for a code set by the app', (
      tester,
    ) async {
      final key = GlobalKey<FormFieldState<String>>();
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final hadError = <bool>[];
      await tester.pumpApp(
        field(
          key: key,
          controller: controller,
          onCompleted: (_) => hadError.add(key.currentState!.hasError),
        ),
      );
      controller.setText('1111');
      controller.setText('1234');
      expect(hadError, [true, false]);
    });

    testWidgets('keeps the error when the app clears the pins', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpApp(
        field(controller: controller, onCompleted: (_) => controller.clear()),
      );
      await type(tester, '1111');
      expect(controller.text, '');
      expect(find.text('Wrong'), findsOneWidget);
      await type(tester, '1');
      expect(find.text('Wrong'), findsNothing);
    });

    testWidgets('on submit', (tester) async {
      await tester.pumpApp(field());
      await type(tester, '12');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Wrong'), findsOneWidget);
    });

    testWidgets('not with an explicit disabled mode', (tester) async {
      await tester.pumpApp(field(mode: AutovalidateMode.disabled));
      await type(tester, '1111');
      expect(find.text('Wrong'), findsNothing);
    });

    testWidgets('not after a reset to a full initial value', (tester) async {
      final form = GlobalKey<FormState>();
      await tester.pumpApp(
        Form(
          key: form,
          child: PinputFormField(
            length: 4,
            initialValue: '1111',
            cursor: const PinCursor.hidden(),
            validator: validate,
          ),
        ),
      );
      await type(tester, '2222');
      expect(find.text('Wrong'), findsOneWidget);
      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(find.text('Wrong'), findsNothing);
    });

    testWidgets('and Form.onChanged only sees new values', (tester) async {
      final key = GlobalKey<FormFieldState<String>>();
      final seen = <String?>[];
      await tester.pumpApp(
        Form(
          onChanged: () => seen.add(key.currentState!.value),
          child: field(key: key),
        ),
      );
      await type(tester, '1111');
      seen.clear();
      await type(tester, '111');
      expect(seen.toSet(), {'111'});
      expect(key.currentState!.hasInteractedByUser, isTrue);
    });

    testWidgets('a Form that validates while typing keeps the error', (
      tester,
    ) async {
      await tester.pumpApp(
        Form(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: field(),
        ),
      );
      await type(tester, '1111');
      await type(tester, '111');
      expect(find.text('Wrong'), findsOneWidget);
    });

    testWidgets('an edit does not clear forceErrorText', (tester) async {
      await tester.pumpApp(field(forceErrorText: 'Expired'));
      await type(tester, '1');
      expect(find.text('Expired'), findsOneWidget);
    });
  });

  test('PinputFormField rejects an invalid validationState', () {
    expect(
      () =>
          PinputFormField(validationState: const PinValidationState.invalid()),
      throwsAssertionError,
    );
  });

  group('pasted separators', () {
    Future<String?> paste(
      WidgetTester tester,
      String text,
      Pinput Function(ValueChanged<String>) build,
    ) async {
      String? completed;
      await tester.pumpApp(build((pin) => completed = pin));
      await type(tester, text);
      return completed;
    }

    for (final mode in PinEditMode.values) {
      testWidgets('are removed with ${mode.name}', (tester) async {
        for (final text in ['123-456', '123 456', ' 1–2–3 4\u00A056\n']) {
          expect(
            await paste(
              tester,
              text,
              (done) =>
                  Pinput(key: UniqueKey(), editMode: mode, onCompleted: done),
            ),
            '123456',
          );
        }
      });
    }

    // PinEditMode.none can't select a single pin at the start.
    for (final mode in [PinEditMode.clearFollowing, PinEditMode.overwrite]) {
      testWidgets('typed over a selected pin change nothing, ${mode.name}', (
        tester,
      ) async {
        final controller = TextEditingController(text: '123456');
        addTearDown(controller.dispose);
        await tester.pumpApp(Pinput(controller: controller, editMode: mode));
        await tester.tap(find.byType(AnimatedContainer).first);
        await tester.pump();
        const selection = TextSelection(baseOffset: 0, extentOffset: 1);
        expect(controller.selection, selection);
        for (final separator in [' ', '-']) {
          tester.testTextInput.updateEditingValue(
            TextEditingValue(
              text: '${separator}23456',
              selection: const TextSelection.collapsed(offset: 1),
            ),
          );
          await tester.pump();
          expect(controller.text, '123456');
        }
        expect(controller.selection, selection);
        tester.testTextInput.updateEditingValue(
          const TextEditingValue(
            text: '923456',
            selection: TextSelection.collapsed(offset: 1),
          ),
        );
        await tester.pump();
        expect(controller.text, mode == PinEditMode.overwrite ? '923456' : '9');
      });
    }

    testWidgets('keep digits of other scripts', (tester) async {
      expect(
        await paste(tester, '١٢٣-٤٥٦', (done) => Pinput(onCompleted: done)),
        '١٢٣٤٥٦',
      );
    });

    testWidgets('are kept with own formatters or a text keyboard', (
      tester,
    ) async {
      expect(
        await paste(
          tester,
          'ab-cd',
          (done) =>
              Pinput(length: 5, inputFormatters: const [], onCompleted: done),
        ),
        'ab-cd',
      );
      expect(
        await paste(
          tester,
          'ab-cd',
          (done) => Pinput(
            key: UniqueKey(),
            length: 5,
            keyboard: const PinKeyboard(type: TextInputType.text),
            onCompleted: done,
          ),
        ),
        'ab-cd',
      );
    });
  });

  testWidgets('itemBuilder gets the validation state', (tester) async {
    final seen = <PinValidationState>{};
    await tester.pumpApp(
      Pinput(
        validationState: const PinValidationState.validating(),
        itemBuilder: (_, item) {
          seen.add(item.validation);
          return Text(item.value);
        },
      ),
    );
    expect(seen, {const PinValidationState.validating()});
  });

  testWidgets('DefaultPinThemes reaches dialogs', (tester) async {
    await tester.pumpWidget(
      material(
        DefaultPinThemes(
          themes: const PinThemes.all(PinTheme(width: 33, height: 33)),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const Dialog(child: Pinput(length: 2)),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(AnimatedContainer).last),
      const Size(33, 33),
    );
  });

  testWidgets('errorTextStyle keeps what it does not set', (tester) async {
    await tester.pumpWidget(
      material(
        const Pinput(
          validationState: PinValidationState.invalid('Wrong'),
          errorTextStyle: TextStyle(fontSize: 15),
        ),
      ),
    );
    final style = tester.widget<Text>(find.text('Wrong')).style!;
    expect(style.fontSize, 15);
    expect(style.color, _light);
  });

  for (final os in Brightness.values) {
    for (final app in Brightness.values) {
      testWidgets('${app.name} app on ${os.name} OS uses app colors', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = os;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final controller = TextEditingController(text: '12');
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          material(
            Pinput(
              controller: controller,
              validationState: const PinValidationState.invalid('Wrong'),
            ),
            theme: ThemeData(brightness: app),
          ),
        );
        final isDark = app == Brightness.dark;
        expect(
          tester.widget<Text>(find.text('Wrong')).style!.color,
          isDark ? _dark : _light,
        );
        final editable = find.byType(EditableText);
        expect(tester.widget<EditableText>(editable).keyboardAppearance, app);

        await tester.longPress(find.byType(Pinput));
        await tester.pump(const Duration(milliseconds: 300));
        final label = tester.widget<Text>(find.text('Copy'));
        expect(
          label.style!.color,
          isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1C1C1E),
        );
      });
    }
  }

  for (final os in Brightness.values) {
    testWidgets('without a Material the ${os.name} OS decides', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = os;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(
        const MaterialApp(
          home: Pinput(validationState: PinValidationState.invalid('Wrong')),
        ),
      );
      expect(
        tester.widget<Text>(find.text('Wrong')).style!.color,
        os == Brightness.dark ? _dark : _light,
      );
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .keyboardAppearance,
        os,
      );
    });
  }

  testWidgets('a new blinkDuration applies to a running cursor', (
    tester,
  ) async {
    Widget pinput(int ms) => Pinput(
      length: 1,
      autofocus: true,
      cursor: PinCursor.blinking(blinkDuration: Duration(milliseconds: ms)),
    );
    double opacity() => tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.byType(AnimatedContainer),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    await tester.pumpApp(pinput(100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpApp(pinput(10000));
    await tester.pump();
    final before = opacity();
    await tester.pump(const Duration(milliseconds: 50));
    expect((opacity() - before).abs(), lessThan(0.02));
  });

  testWidgets('warns once when invalid() changes nothing', (tester) async {
    final messages = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => messages.add(message);
    try {
      Future<void> pump(PinThemes themes) => tester.pumpApp(
        Pinput(
          theme: themes,
          validationState: const PinValidationState.invalid(),
        ),
      );
      await pump(const PinThemes(base: PinTheme.defaults, error: PinTheme()));
      await pump(const PinThemes());
      expect(messages, isEmpty);
      await pump(const PinThemes(base: PinTheme.defaults));
      await pump(const PinThemes(base: PinTheme.defaults, valid: PinTheme()));
      expect(messages.single, contains('PinThemes(error:'));
    } finally {
      debugPrint = original;
    }
  });

  testWidgets('built-in pins fit scaled digits', (tester) async {
    final controller = TextEditingController(text: '12');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: material(Pinput(length: 2, controller: controller)),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(PinTheme.defaults.textStyle!.fontSize, 20);
  });

  test('PinLayout rejects a baseline alignment', () {
    for (final alignment in CrossAxisAlignment.values) {
      PinLayout build() => PinLayout(crossAxisAlignment: alignment);
      expect(
        build,
        alignment == CrossAxisAlignment.baseline
            ? throwsAssertionError
            : returnsNormally,
      );
    }
  });
}
