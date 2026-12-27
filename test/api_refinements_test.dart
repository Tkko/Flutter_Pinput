import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinput/pinput.dart';

import 'helpers/helpers.dart';

Decoration? _decoration(WidgetTester tester, [int index = 0]) => tester
    .widget<AnimatedContainer>(find.byType(AnimatedContainer).at(index))
    .decoration;

/// [find.text] also matches the hidden EditableText.
Finder _pinText(String text) => find.descendant(
  of: find.byType(AnimatedContainer),
  matching: find.text(text),
);

void main() {
  group('Default themes', () {
    testWidgets('invalid is visible without a theme', (tester) async {
      await tester.pumpApp(const Pinput());
      final idle = _decoration(tester);
      await tester.pumpApp(
        const Pinput(validationState: PinValidationState.invalid()),
      );
      await tester.pumpAndSettle();
      expect(_decoration(tester), isNot(idle));
    });

    testWidgets('disabled is visible without a theme', (tester) async {
      await tester.pumpApp(const Pinput());
      final idle = _decoration(tester);
      await tester.pumpApp(const Pinput(inputMode: PinInputMode.disabled));
      await tester.pumpAndSettle();
      expect(_decoration(tester), isNot(idle));
    });

    testWidgets('a fallback replaces the built-in state looks', (tester) async {
      const base = PinTheme(width: 10, height: 10);
      await tester.pumpApp(
        const Pinput(
          theme: PinThemes(fallback: base),
          validationState: PinValidationState.invalid(),
        ),
      );
      await tester.pumpAndSettle();
      expect(_decoration(tester), isNull);
    });

    testWidgets('DefaultPinThemes applies unless theme is set', (tester) async {
      const inherited = PinTheme(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: Color(0xFF112233)),
      );
      const own = PinTheme(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: Color(0xFF445566)),
      );
      await tester.pumpApp(
        const DefaultPinThemes(
          themes: PinThemes.all(inherited),
          child: Column(
            children: [
              Pinput(length: 1),
              Pinput(length: 1, theme: PinThemes.all(own)),
            ],
          ),
        ),
      );
      expect(_decoration(tester), inherited.decoration);
      expect(_decoration(tester, 1), own.decoration);
    });
  });

  group('PinTheme', () {
    test('has value equality', () {
      const a = PinTheme(width: 10, textStyle: TextStyle(fontSize: 12));
      const b = PinTheme(width: 10, textStyle: TextStyle(fontSize: 12));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(a.copyWith(width: 11)));
    });

    test('lerp interpolates values and switches the placeholder', () {
      const a = PinTheme(width: 10, placeholder: Text('a'));
      const b = PinTheme(width: 20, placeholder: Text('b'));
      expect(PinTheme.lerp(a, b, 0.5)!.width, 15);
      expect(PinTheme.lerp(a, b, 0.25)!.placeholder, a.placeholder);
      expect(PinTheme.lerp(a, b, 0.75)!.placeholder, b.placeholder);
      expect(PinTheme.lerp(null, null, 0.5), isNull);
    });

    test('merge keeps what the other theme leaves out', () {
      const base = PinTheme(
        width: 10,
        height: 12,
        textStyle: TextStyle(fontSize: 20),
        placeholder: Text('-'),
      );
      final merged = base.merge(
        const PinTheme(
          height: 14,
          textStyle: TextStyle(color: Color(0xFFFF0000)),
        ),
      );
      expect(merged.width, 10);
      expect(merged.height, 14);
      expect(merged.placeholder, base.placeholder);
      expect(merged.textStyle!.fontSize, 20);
      expect(merged.textStyle!.color, const Color(0xFFFF0000));
      expect(base.merge(null), base);
    });

    test('a shared theme can switch to another decoration type', () {
      PinTheme rounded(PinTheme base) => base.copyWith(
        decoration: const ShapeDecoration(shape: StadiumBorder()),
      );
      expect(rounded(PinTheme.defaults).decoration, isA<ShapeDecoration>());
    });
  });

  group('Programmatic text', () {
    testWidgets('over-long text is cut to length and completes', (
      tester,
    ) async {
      final controller = TextEditingController();
      final changed = <String>[];
      final completed = <String>[];
      await tester.pumpApp(
        Pinput(
          length: 4,
          controller: controller,
          onChanged: changed.add,
          onCompleted: completed.add,
        ),
      );
      controller.setText('12345');
      await tester.pump();

      expect(controller.text, '1234');
      expect(controller.selection.baseOffset, 4);
      expect(changed, ['1234']);
      expect(completed, ['1234']);
      controller.dispose();
    });

    testWidgets('initial over-long text is cut without callbacks', (
      tester,
    ) async {
      final controller = TextEditingController(text: '123456');
      final changed = <String>[];
      await tester.pumpApp(
        Pinput(length: 4, controller: controller, onChanged: changed.add),
      );
      await tester.pump();

      expect(controller.text, '1234');
      expect(changed, isEmpty);
      controller.dispose();
    });

    testWidgets('shrinking length cuts the text', (tester) async {
      final controller = TextEditingController(text: '1234');
      await tester.pumpApp(Pinput(controller: controller));
      await tester.pumpApp(Pinput(controller: controller, length: 2));
      await tester.pump();

      expect(controller.text, '12');
      controller.dispose();
    });
  });

  group('Controller helpers', () {
    test('count user-perceived characters', () {
      final controller = TextEditingController(text: '1😀');
      expect(controller.pinLength, 2);
      controller.deleteLastPin();
      expect(controller.text, '1');
      controller.dispose();
    });

    testWidgets('appendPin never exceeds the length of the Pinput', (
      tester,
    ) async {
      final controller = TextEditingController(text: '12');
      addTearDown(controller.dispose);
      final completed = <String>[];
      await tester.pumpApp(
        Pinput(length: 4, controller: controller, onCompleted: completed.add),
      );
      controller.appendPin('345');
      expect(controller.text, '1234');
      controller.appendPin('5');
      expect(controller.text, '1234');
      expect(completed, ['1234']);
    });
  });

  group('Accessibility', () {
    testWidgets('pin content is only exposed as the value', (tester) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController(text: '12');
      await tester.pumpApp(
        Pinput(controller: controller, semanticsLabel: 'Code'),
      );
      final data = tester
          .getSemantics(find.byType(EditableText))
          .getSemanticsData();

      expect(data.label, 'Code');
      expect(data.value, '12');
      controller.dispose();
      handle.dispose();
    });

    testWidgets('validation is exposed and the error stays a live region', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpApp(
        const Pinput(validationState: PinValidationState.invalid('Bad')),
      );
      await tester.pump();

      final field = tester
          .getSemantics(find.byType(EditableText))
          .getSemanticsData();
      expect(field.validationResult, SemanticsValidationResult.invalid);
      expect(
        tester.getSemantics(find.text('Bad')).flagsCollection.isLiveRegion,
        isTrue,
      );
      handle.dispose();
    });

    testWidgets('reduced motion removes animations and blinking', (
      tester,
    ) async {
      final focusNode = FocusNode();
      await tester.pumpApp(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Pinput(focusNode: focusNode, autofocus: true),
        ),
      );
      await tester.pump();

      final container = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      expect(container.duration, Duration.zero);
      expect(
        find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == '_PinputAnimatedCursor',
        ),
        findsNothing,
      );
      expect(_pinText('|'), findsOneWidget);
      await tester.pumpApp(const SizedBox.shrink());
      focusNode.dispose();
    });
  });

  // https://github.com/Tkko/Flutter_Pinput/issues/206
  group('Errors without animations', () {
    for (final reduceMotion in [false, true]) {
      testWidgets(reduceMotion ? 'reduced motion' : 'PinAnimation.none', (
        tester,
      ) async {
        for (final state in const [
          PinValidationState.idle(),
          PinValidationState.invalid('Wrong'),
          PinValidationState.idle(),
          PinValidationState.invalid('Wrong again'),
        ]) {
          await tester.pumpApp(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: Center(
                child: Pinput(
                  validationState: state,
                  animation: reduceMotion
                      ? const PinAnimation.scale()
                      : const PinAnimation.none(),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        expect(find.text('Wrong again'), findsOneWidget);
      });
    }
  });

  group('PinItemState', () {
    testWidgets('keeps focus and cursor apart from the type', (tester) async {
      final controller = TextEditingController(text: '12');
      final focusNode = FocusNode();
      final items = <int, PinItemState>{};
      Widget input() => Pinput(
        length: 4,
        controller: controller,
        focusNode: focusNode,
        closeKeyboardWhenCompleted: false,
        validationState: const PinValidationState.invalid(),
        itemBuilder: (_, item) {
          items[item.index] = item;
          return const SizedBox(width: 10, height: 10);
        },
      );
      await tester.pumpApp(input());
      focusNode.requestFocus();
      await tester.pump();

      expect(items[2]!.type, PinItemStateType.error);
      expect(items[2]!.isFocused, isTrue);
      expect(items[2]!.showCursor, isTrue);
      expect(items[0]!.isFocused, isFalse);
      expect(items[0]!.isFilled, isTrue);

      controller.setText('1234');
      await tester.pump();
      expect(items[3]!.isFocused, isTrue);
      expect(items[3]!.showCursor, isFalse);
      await tester.pumpApp(const SizedBox.shrink());
      controller.dispose();
      focusNode.dispose();
    });

    test('has value equality', () {
      const a = PinItemState(
        value: '1',
        index: 0,
        type: PinItemStateType.filled,
      );
      const b = PinItemState(
        value: '1',
        index: 0,
        type: PinItemStateType.filled,
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('PinKeyboard', () {
    test('compares autofillHints by content', () {
      final a = PinKeyboard(autofillHints: ['one']);
      final b = PinKeyboard(autofillHints: ['one']);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(const PinKeyboard(autofillHints: null)));
    });
  });

  group('Small additions', () {
    testWidgets('PinAnimation.custom uses the transition builder', (
      tester,
    ) async {
      final controller = TextEditingController();
      await tester.pumpApp(
        Pinput(
          controller: controller,
          animation: PinAnimation.custom(
            transitionBuilder: (child, animation) =>
                SizedBox(key: const ValueKey('custom'), child: child),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('custom')), findsWidgets);
      controller.dispose();
    });

    test('PinCursor compares the blink duration', () {
      expect(const PinCursor.blinking(), const PinCursor.blinking());
      expect(
        const PinCursor.blinking(),
        isNot(const PinCursor.blinking(blinkDuration: Duration(seconds: 1))),
      );
    });

    testWidgets('revealDuration masks a typed pin afterwards', (tester) async {
      final controller = TextEditingController();
      await tester.pumpApp(
        Pinput(
          controller: controller,
          animation: const PinAnimation.none(),
          obscuring: const PinObscuring(
            character: '*',
            revealDuration: Duration(milliseconds: 500),
          ),
        ),
      );
      controller.setText('1');
      await tester.pump();
      expect(_pinText('1'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(_pinText('1'), findsNothing);
      expect(_pinText('*'), findsOneWidget);

      // Several pins at once, like a paste, are never revealed.
      controller.setText('123');
      await tester.pump();
      expect(_pinText('3'), findsNothing);
      controller.dispose();
    });

    testWidgets('PinLayout.textDirection overrides the ambient direction', (
      tester,
    ) async {
      await tester.pumpApp(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: Pinput(layout: PinLayout(textDirection: TextDirection.ltr)),
        ),
      );
      final first = tester.getCenter(find.byType(AnimatedContainer).first);
      final last = tester.getCenter(find.byType(AnimatedContainer).last);
      expect(first.dx, lessThan(last.dx));
    });

    testWidgets('builders receive a context', (tester) async {
      BuildContext? separator;
      BuildContext? error;
      await tester.pumpApp(
        Pinput(
          length: 2,
          layout: PinLayout(
            separatorBuilder: (context, _) {
              separator = context;
              return const SizedBox(width: 4);
            },
          ),
          validationState: const PinValidationState.invalid(),
          errorBuilder: (context, _, _) {
            error = context;
            return const SizedBox.shrink();
          },
        ),
      );
      expect(separator, isNotNull);
      expect(error, isNotNull);
    });

    test('PinThemes has value equality and toString', () {
      const a = PinThemes(fallback: PinTheme(width: 10));
      const b = PinThemes(fallback: PinTheme(width: 10));
      const c = PinThemes(fallback: PinTheme(width: 12));
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));

      expect(a.toString(), contains('PinThemes(fallback:'));

      const allA = PinThemes.all(PinTheme(width: 10));
      const allB = PinThemes.all(PinTheme(width: 10));
      expect(allA, allB);
      expect(allA.hashCode, allB.hashCode);
      expect(
        allA.toString(),
        'PinThemes.all(PinTheme(width: 10.0, height: null, textStyle: null, margin: null, padding: null, constraints: null, decoration: null, placeholder: null, alignment: null))',
      );

      final resolver = PinThemes.resolveWith((item, _) => PinTheme.defaults);
      expect(resolver.toString(), 'PinThemes.resolveWith(...)');
    });

    test('PinTheme toString', () {
      expect(PinTheme.defaults.toString(), contains('PinTheme(width:'));
    });

    test('PinValidationState toString', () {
      const idle = PinValidationState.idle();
      const validating = PinValidationState.validating();
      const valid = PinValidationState.valid();
      const invalid = PinValidationState.invalid('Failed');
      const invalidNoMsg = PinValidationState.invalid();

      expect(idle.toString(), 'PinValidationState.idle()');
      expect(validating.toString(), 'PinValidationState.validating()');
      expect(valid.toString(), 'PinValidationState.valid()');
      expect(invalid.toString(), 'PinValidationState.invalid(Failed)');
      expect(invalidNoMsg.toString(), 'PinValidationState.invalid()');
    });

    test('PinItemState getters and toString', () {
      const filled = PinItemState(
        value: '1',
        index: 0,
        type: PinItemStateType.filled,
      );
      const empty = PinItemState(
        value: '',
        index: 1,
        type: PinItemStateType.empty,
      );

      expect(filled.isFilled, isTrue);
      expect(empty.isFilled, isFalse);
      expect(filled.toString(), contains('PinItemState(value: 1, index: 0'));
    });

    testWidgets('PinLayout.spacing sets the gap between pins', (tester) async {
      Future<double> gap(PinLayout layout) async {
        await tester.pumpApp(Center(child: Pinput(length: 2, layout: layout)));
        final pins = find.byType(AnimatedContainer);
        return tester.getRect(pins.at(1)).left -
            tester.getRect(pins.at(0)).right;
      }

      expect(await gap(const PinLayout()), 8);
      expect(await gap(const PinLayout(spacing: 20)), 20);
      expect(
        () => PinLayout(spacing: 1, separatorBuilder: (_, _) => const Text('')),
        throwsAssertionError,
      );
    });

    test('theme and itemBuilder are exclusive', () {
      expect(
        () => Pinput(
          theme: const PinThemes(),
          itemBuilder: (_, item) => Text(item.value),
        ),
        throwsAssertionError,
      );
    });

    testWidgets('autocorrect is only on for numeric keyboards', (tester) async {
      for (final (type, expected) in [
        (TextInputType.number, true),
        (const TextInputType.numberWithOptions(decimal: true), true),
        (TextInputType.phone, true),
        (TextInputType.text, false),
        (TextInputType.visiblePassword, false),
      ]) {
        await tester.pumpApp(Pinput(keyboard: PinKeyboard(type: type)));
        expect(
          tester.widget<EditableText>(find.byType(EditableText)).autocorrect,
          expected,
          reason: '$type',
        );
      }
    });

    test('PinLayout toString', () {
      const layout = PinLayout(mainAxisAlignment: MainAxisAlignment.start);
      expect(layout.toString(), contains('PinLayout(mainAxisAlignment:'));
    });

    test('PinKeyboard toString', () {
      const kb = PinKeyboard(type: TextInputType.phone);
      expect(kb.toString(), contains('PinKeyboard(type:'));
    });

    test('PinAnimation getters and toString', () {
      const scale = PinAnimation.scale();
      expect(scale.toString(), contains('PinAnimation.scale'));

      const slide = PinAnimation.slide(beginOffset: Offset(0.5, 0.5));
      expect(slide.toString(), contains('PinAnimation.slide'));
    });

    test('PinCursor toString', () {
      const blinking = PinCursor.blinking(
        blinkDuration: Duration(milliseconds: 300),
      );
      expect(blinking.toString(), contains('PinCursor.blinking'));

      const staticCursor = PinCursor.static(child: SizedBox());
      expect(staticCursor.toString(), contains('PinCursor.static'));

      const hidden = PinCursor.hidden();
      expect(hidden.toString(), 'PinCursor.hidden()');
    });

    test('PinObscuring revealDuration and toString', () {
      const char = PinObscuring(
        character: '*',
        revealDuration: Duration(milliseconds: 200),
      );
      expect(char.revealDuration, const Duration(milliseconds: 200));
      expect(char.toString(), contains('PinObscuring(character: *'));

      const widgetObs = PinObscuring.widget(
        SizedBox(),
        revealDuration: Duration(milliseconds: 100),
      );
      expect(widgetObs.toString(), contains('PinObscuring.widget'));

      expect(widgetObs.revealDuration, const Duration(milliseconds: 100));
    });
  });
}
