<div align="center">

# Pinput

**A customizable PIN / OTP code input for Flutter, with SMS autofill.**

[![Pub](https://img.shields.io/pub/v/pinput.svg)](https://pub.dev/packages/pinput)
[![CI](https://github.com/Tkko/Flutter_Pinput/actions/workflows/ci.yml/badge.svg)](https://github.com/Tkko/Flutter_Pinput/actions/workflows/ci.yml)
[![Stars](https://img.shields.io/github/stars/Tkko/Flutter_Pinput.svg?style=flat&logo=github&colorB=deeppink&label=stars)](https://github.com/Tkko/Flutter_Pinput)
[![Style](https://img.shields.io/badge/style-effective_dart-40c4ff.svg)](https://github.com/tenhobi/effective_dart)
[![License: MIT](https://img.shields.io/badge/license-MIT-purple.svg)](LICENSE)

[Live demo](https://tkko.github.io/Flutter_Pinput/) · [Install](#install) · [Usage](#usage) · [SMS autofill](#sms-autofill) · [Migrating](#migrating-to-80) · [Examples](example/lib) · [pub.dev](https://pub.dev/packages/pinput) · [Changelog](CHANGELOG.md)

<b>🚀 Have a project in mind? <a href="https://www.linkedin.com/in/thornike/">Let's work together on LinkedIn</a>.</b>

<b>Enjoying this package? Help keep it maintained.</b>

<a href="https://ko-fi.com/tornike_dev"><img width="100" height="56" src="https://user-images.githubusercontent.com/26390946/161375565-e7d64410-bbcf-4a28-896b-7514e106478e.png" alt="Support on Ko-fi"></a>
<a href="https://www.buymeacoffee.com/tornike.dev"><img width="100" height="56" src="https://user-images.githubusercontent.com/26390946/161375563-69c634fd-89d2-45ac-addd-931b03996b34.png" alt="Buy Me a Coffee"></a>

</div>

<br>

| [Live demo](https://tkko.github.io/Flutter_Pinput/) | Rounded with shadows | Rounded with cursor |
| :---: | :---: | :---: |
| <a href="https://tkko.github.io/Flutter_Pinput/"><img width="180" height="400" src="https://user-images.githubusercontent.com/26390946/155666045-aa93bf48-f8e7-407c-bb19-bc247d9e12bd.png" alt="Live demo"/></a> | <img width="180" height="400" src="https://user-images.githubusercontent.com/26390946/155599527-fe934f2c-5124-4754-bbf6-bb97d55a77c0.gif" alt="Rounded with shadows"/> | <img width="180" height="400" src="https://user-images.githubusercontent.com/26390946/155599870-03387689-7be2-4a30-8e6f-90136a0515be.gif" alt="Rounded with cursor"/> |

<details>
<summary><b>More styles</b></summary>

| Rounded filled | Bottom cursor | Filled |
| :---: | :---: | :---: |
| <img width="180" height="400" src="https://user-images.githubusercontent.com/26390946/155600099-d0a02f55-09e6-4142-92de-066cd71cf211.gif" alt="Rounded filled"/> | <img width="180" height="400" src="https://user-images.githubusercontent.com/26390946/155600276-0380b3b4-3d9c-4ea8-87d0-4f7ebd86e460.gif" alt="Bottom cursor"/> | <img width="180" height="400" src="https://user-images.githubusercontent.com/26390946/155600427-901c1eae-e565-4cf8-a338-8ac40eb1149c.gif" alt="Filled"/> |

</details>

## Features

- Animated decoration switching between pin states
- App-controlled validation feedback, with [`Form` integration](#form-integration) through `PinputFormField`
- SMS autofill on [iOS and Android](#sms-autofill)
- Standard, custom and animated cursor
- Obscuring by character or widget
- Custom keyboard support, paste, haptic feedback
- Closes the keyboard after completion
- Ready-made [templates](example/lib) to pick from

**Platforms:** Android, iOS, web, macOS, Windows and Linux. SMS autofill works out of the box on iOS; on Android the app sets the code on the controller, see [SMS autofill](#sms-autofill).

## Install

```bash
flutter pub add pinput
```

```dart
import 'package:pinput/pinput.dart';
```

## Usage

```dart
Pinput(
  onCompleted: (pin) => print(pin),
)
```

By default Pinput shows 6 pins. Set `length` for another size, for example `Pinput(length: 4)`.

Use `inputMode` to change how it accepts input:

| `PinInputMode` | Behavior |
| :--- | :--- |
| `editable` | Default; the native keyboard edits the PIN |
| `readOnly` | Focusable and selectable, but can't be edited |
| `disabled` | Ignores input and uses the disabled pin state |
| `customKeyboard` | Focusable, but ignores pointer input and never opens the native keyboard. Drive it with your own keys, see [Controller and focus](#controller-and-focus) |

### Theming

A pin has five states: `focused`, `filled`, `empty`, `disabled` and `error`. Each can have its own theme, and the pin animates between them automatically. Set the base look as `base`; the other themes only need what differs, the rest comes from `base`:

```dart
final defaultDecoration = BoxDecoration(
  border: Border.all(color: const Color.fromRGBO(234, 239, 243, 1)),
  borderRadius: BorderRadius.circular(20),
);

final defaultPinTheme = PinTheme(
  width: 56,
  height: 56,
  textStyle: const TextStyle(fontSize: 20, color: Color.fromRGBO(30, 60, 87, 1), fontWeight: FontWeight.w600),
  decoration: defaultDecoration,
);

return Pinput(
  theme: PinThemes(
    base: defaultPinTheme,
    focused: PinTheme(
      decoration: defaultDecoration.copyWith(
        border: Border.all(color: const Color.fromRGBO(114, 178, 238, 1)),
        borderRadius: BorderRadius.circular(8),
      ),
    ),
    filled: PinTheme(
      decoration: defaultDecoration.copyWith(
        color: const Color.fromRGBO(234, 239, 243, 1),
      ),
    ),
  ),
  onCompleted: (pin) => print(pin),
);
```

To make every state look the same, pass `PinThemes.all(defaultPinTheme)`. Without a theme, the built-in look marks the focused, disabled and error states. With a `base`, a state without its own theme looks like the base, so set `error` if the pins should change on invalid input.

| `PinTheme` property | Type / default |
| :--- | :---: |
| `width`, `height` | `double`, 56 and 60 in the built-in look |
| `textStyle` | `TextStyle` |
| `margin`, `padding` | `EdgeInsetsGeometry` |
| `constraints` | `BoxConstraints` |
| `decoration` | any `Decoration` |
| `placeholder` | `Widget` (replaces `preFilledWidget`) |

A `base` replaces the built-in look, including the size. To change only a part of it, start from `PinTheme.defaults.copyWith(…)`.

<details>
<summary><b>PinThemes in depth</b></summary>

`PinThemes` mirrors `WidgetStateProperty`: use `PinThemes(base:, focused:, …)`, `PinThemes.all`, or `PinThemes.resolveWith((item) => ...)` to pick a theme per pin. `item` has the pin's `index`, `value`, `type` (`PinItemStateType`: `focused`, `filled`, `empty`, `disabled`, `error`), `isFilled`, `isFocused`, `showCursor` and `validation`. `isFocused` stays accurate while `type` is `error`, and `showCursor` tells a full PIN's focused last pin from the cursor.

- In the named form, the theme of the state is merged over `base`: text styles are merged, a decoration replaces the whole decoration.
- Set `valid` or `validating` to style the pins while the app supplies `PinValidationState.valid()` or `.validating()`. Otherwise those states don't change the look.
- Wrap part of your app in `DefaultPinThemes(themes: ..., child: ...)` to style every `Pinput` below it that has no `theme`, also in dialogs and bottom sheets. For every page, put it in `MaterialApp.builder`.
- `PinThemes.all` and `resolveWith` use the theme exactly as written. Combine themes yourself with `base.merge(other)`.
- `decoration` accepts any `Decoration`, and states can use different kinds. To change part of one, keep it in a variable as above, or build it in a function, since `ShapeDecoration` has no `copyWith`:

  ```dart
  ShapeDecoration squircle(Color color) => ShapeDecoration(
    shape: ContinuousRectangleBorder(
      side: BorderSide(color: color),
      borderRadius: BorderRadius.circular(32),
    ),
  );

  Pinput(
    theme: PinThemes(
      base: PinTheme(width: 56, height: 56, decoration: squircle(Colors.grey)),
      focused: PinTheme(decoration: squircle(Colors.blue)),
    ),
  );
  ```
- `PinTheme.defaults` is the built-in theme to derive from.

</details>

### Controller and focus

```dart
final pinController = TextEditingController();

pinController.setText('1222');       // set text programmatically
pinController.appendPin('1');        // append a typed character, useful for a custom keyboard
pinController.deleteLastPin();       // delete the last character
// Text longer than Pinput.length is cut to that length, like typed text.

final pinputFocusNode = FocusNode();
pinputFocusNode.requestFocus();
pinputFocusNode.unfocus();

Pinput(
  controller: pinController,
  focusNode: pinputFocusNode,
);
```

A custom keyboard calls `HapticFeedback` itself, since `hapticFeedback` only reacts to the native keyboard.

Pasting a formatted code such as `123-456` works: with the default number keyboard, whitespace and dashes are removed. Pass your own `inputFormatters` to replace this.

Don't call `setText`, `appendPin`, `deleteLastPin`, `requestFocus` or `unfocus` in `build`. The snippet is only an illustration.

### Cursor, masking and animation

```dart
Pinput(
  cursor: PinCursor.blinking(child: MyCursor()), // static() or hidden() are also available
  obscuring: const PinObscuring(character: '*'),  // null shows the original text
  animation: const PinAnimation.slide(
    beginOffset: Offset(0, 0.5),
    duration: Duration(milliseconds: 250),
  ),
)
```

`PinAnimation` supports `none()`, `scale()` (default), `fade()`, `slide()`, `rotation()` and `custom(transitionBuilder: …)`. Every constructor accepts `duration` and `curve`. Cursor blinking is independent of pin-content transitions, and `PinCursor.blinking(blinkDuration: …)` sets its speed. Animations and blinking stop when the platform asks to reduce motion.

<details>
<summary><b>Obscuring, layout and selection details</b></summary>

- `PinObscuring()` uses a bullet by default. A character must be one UTF-16 code unit, matching Flutter's native requirement.
- To keep a typed pin visible for a moment before masking, pass a duration: `PinObscuring(revealDuration: Duration(seconds: 1))` or `PinObscuring.widget(MyDot(), revealDuration: …)`.
- `PinObscuring.widget(MyDot())` supplies custom visible masking and uses a bullet for native obscuring. Masking widgets may be stateful: each slot creates its own `State`. Don't reuse a masking widget containing a shared `GlobalKey` across slots.
- The original text remains available in the controller and callbacks.
- With `itemBuilder`, `obscuring` only enables native masking. The builder must mask visible content itself.
- `PinLayout(spacing: 12)` sets the gap between pins. Use `separatorBuilder` instead for a custom separator, such as a dash.
- `PinLayout(pinsPerRow: 4)` splits a long code, such as a 16-character gift card, into rows. `rowSpacing` sets the gap between them, and the separator between two rows is left out. Choose a number that divides `length` evenly, so the pins of every row have the same size. See [Long codes](#long-codes).
- `PinLayout(textDirection: TextDirection.ltr)` keeps a numeric code left to right in an RTL app.
- Set `enableInteractiveSelection: false` to disable interactive selection. Set `contextMenuBuilder: null` to hide the modern context menu while keeping selection enabled.

</details>

### Long codes

Split a long code, such as a gift card, into rows:

```dart
Pinput(
  length: 16,
  layout: const PinLayout(pinsPerRow: 4, rowSpacing: 12),
  keyboard: const PinKeyboard(
    type: TextInputType.text,
    textCapitalization: TextCapitalization.characters,
    autofillHints: null, // not an SMS code
  ),
  // Only the number keyboard removes dashes by default.
  inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]'))],
)
```

Without `inputFormatters`, the dashes of a pasted `ABCD-EFGH-IJKL-MNOP` would take up pins and cut off the end of the code.

### Editing a pin

Tapping a filled pin moves the cursor to it. `editMode` sets what happens next:

| `PinEditMode` | Behavior |
| :--- | :--- |
| `clearFollowing` | Default; typing replaces the pin and clears the ones after it, so `onCompleted` fires again once the PIN is refilled |
| `overwrite` | Typing replaces only that pin. `onCompleted` doesn't fire until the cursor reaches the end, so add a submit button |
| `none` | The cursor stays at the end |

### Validation

Pinput renders app-owned validation feedback through `validationState`:

| State | Behavior |
| :--- | :--- |
| `PinValidationState.idle()` | Default; no current result or feedback |
| `PinValidationState.validating()` | Pending; normal appearance, no error |
| `PinValidationState.valid()` | Passed; normal appearance, no error |
| `PinValidationState.invalid([message])` | Error pin theme and optional error message, even while focused |

```dart
var validation = const PinValidationState.idle();
var currentPin = '';

Pinput(
  validationState: validation,
  onChanged: (pin) {
    currentPin = pin;
    // Without this the old error stays while the user types.
    setState(() => validation = const PinValidationState.idle());
  },
  onCompleted: (pin) async {
    setState(() => validation = const PinValidationState.validating());
    final isCorrect = await api.verify(pin);
    // Ignore the answer if the user edited the PIN in the meantime.
    if (!mounted || pin != currentPin) return;
    setState(() {
      validation = isCorrect
          ? const PinValidationState.valid()
          : const PinValidationState.invalid('Pin is incorrect');
    });
  },
)
```

Run synchronous or asynchronous validation in your app, using `onChanged`, `onCompleted`, `onSubmitted` or a submit button. `onCompleted` reports a full PIN with the cursor at the end, not successful validation. Clear old results when the PIN changes and ignore async responses for outdated inputs or disposed views.

<details>
<summary><b>Validation details and error widgets</b></summary>

- Pinput does not clear supplied feedback, run checks, or modify text or focus.
- Pending and valid states add no loading or success visuals and don't disable editing. Use `inputMode: PinInputMode.readOnly` or `PinInputMode.disabled` explicitly when needed.
- `errorTextStyle` is merged over the style of the default error text. `errorBuilder(context, message, pin)` replaces the default error widget, so the two can't be combined. Both work in `Pinput`, including with `itemBuilder`.
- The message of `invalid()` is optional: without it, error styling applies with no default text or error padding. An `errorBuilder` still runs with a null message, so it can supply its own localized text.
- The `validating()` factory uses the `PinValidationValidating` subtype for pattern matching. `PinAnimation` and `PinObscuring` support value equality, and custom masking widgets use normal widget equality.
- For a runnable async example, open **Async example** in the default example app, or the **Async validation** tab in the demo gallery. Enter `2222` for success. See [`AsyncValidationExample`](example/lib/demo/async_validation_example.dart).

</details>

### Form integration

Use `PinputFormField`. It takes the same parameters as `Pinput`, plus the ones of `FormField`. It validates when the PIN is complete, also without a `Form`:

```dart
PinputFormField(
  validator: (pin) => pin == '222222' ? null : 'Pin is incorrect',
)
```

In a `Form`:

```dart
final formKey = GlobalKey<FormState>();

Form(
  key: formKey,
  child: PinputFormField(
    validator: (pin) => pin == '222222' ? null : 'Pin is incorrect',
    onSaved: (pin) => code = pin,
  ),
)

formKey.currentState!.validate();
formKey.currentState!.reset(); // also clears the pins
```

- Without an `autovalidateMode`, the PIN is validated when it is completed or submitted, and the error disappears on the next edit. If you clear the pins in `onCompleted`, the error stays until the user types.
- `onCompleted` is called for every completed PIN, also when `validator` returns an error. The validator has already run, so check the result before you submit the PIN: `if (fieldKey.currentState!.isValid) submit(pin);`, where `fieldKey` is a `GlobalKey<FormFieldState<String>>`.
- With an `autovalidateMode` it works as in `TextFormField`. Pass `AutovalidateMode.disabled` to only validate with `validate()`.
- Pass a `controller` or an `initialValue`, not both. Changes to the controller update the form value, and a reset restores the initial value in both without calling `onCompleted`.
- `validator` is synchronous. Show the result of a server check with `forceErrorText`; `validationState` can only be `idle`, `validating` or `valid` here.

## SMS autofill

### iOS

Works out of the box: the user taps the code above the keyboard.

### Android

Pinput doesn't read SMS itself. Your app listens for the code and sets it on the controller, so it also owns starting and stopping the listener.

**With `firebase_auth`**, set the controller in the [`verificationCompleted`](https://firebase.flutter.dev/docs/auth/phone#verificationcompleted) callback:

```dart
Pinput(controller: pinController);

await FirebaseAuth.instance.verifyPhoneNumber(
  verificationCompleted: (PhoneAuthCredential credential) {
    final code = credential.smsCode;
    if (code != null) pinController.setText(code);
  },
  verificationFailed: (FirebaseAuthException e) {},
  codeSent: (String verificationId, int? resendToken) {},
  codeAutoRetrievalTimeout: (String verificationId) {},
);
```

**Without `firebase_auth`**, use the [SMS Retriever API](https://developers.google.com/identity/sms-retriever/overview) or the [SMS User Consent API](https://developers.google.com/identity/sms-retriever/user-consent/overview). [`smart_auth`](https://pub.dev/packages/smart_auth) wraps both:

```dart
class _OtpPageState extends State<OtpPage> {
  final pinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _listenForSmsCode();
  }

  Future<void> _listenForSmsCode() async {
    final res = await SmartAuth.instance.getSmsWithRetrieverApi();
    final code = res.data?.code;
    if (mounted && code != null) pinController.setText(code);
  }

  @override
  void dispose() {
    SmartAuth.instance.removeSmsRetrieverApiListener();
    pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pinput(controller: pinController);
}
```

To keep listening for more messages, call `_listenForSmsCode` again after each result.

| API | App signature | User interaction | Example |
| :--- | :---: | :---: | :--- |
| SMS Retriever | Required | None, the code is applied automatically | [example](example/lib/demo/sms_retriever_api_example.dart) |
| SMS User Consent | Not needed | The user confirms reading the message | [example](example/lib/demo/user_consent_api_example.dart) |

<details>
<summary><b>SMS Retriever: app signature and message format</b></summary>

You need the app signature, see this [guide](https://stackoverflow.com/questions/53849023/android-sms-retriever-api-computing-apps-hash-string-problem). The signature can differ between debug and release builds.

Include it in the SMS your backend sends:

```
Your ExampleApp code is: 123456
kg+TZ3A5qzS
```

</details>

## FAQ

<details>
<summary><b>Autofill isn't working on iOS</b></summary>

- Use a real device, not the simulator.
- Temporarily replace `Pinput` with a `TextField` and check if autofill works. If not, it's probably a problem with the SMS you receive, since autofill doesn't work with most languages.
- On a non-stable Flutter version, something may be broken inside the framework.

</details>

<details>
<summary><b>I'm using firebase_auth</b></summary>

Set the controller's value in the `verificationCompleted` callback, see [SMS autofill](#android).

</details>

## Migrating to 8.0

Let your coding agent do it, with this prompt:

```text
Migrate this project to Pinput 8. Read the whole file at
https://raw.githubusercontent.com/Tkko/Flutter_Pinput/main/doc/migration/8.0.0.agents.md
and follow it step by step.
```

Or follow the [migration guide](https://github.com/Tkko/Flutter_Pinput/blob/main/doc/migration/8.0.0.md). In short:

<details>
<summary><b>Renamed and removed options</b></summary>

| Previous options | Replacement |
| :--- | :--- |
| `defaultPinTheme`, `focusedPinTheme`, `submittedPinTheme`, `followingPinTheme`, `disabledPinTheme`, `errorPinTheme` | `theme: PinThemes(base:, focused:, filled:, empty:, disabled:, error:)` |
| `preFilledWidget` | `PinTheme(placeholder: widget)` |
| `pinContentAlignment` | `PinTheme(alignment: …)` |
| `animationDuration`, `animationCurve`, `pinAnimationType`, `slideTransitionBeginOffset` | `animation: PinAnimation.scale/fade/slide/rotation(duration:, curve:)`, or `PinAnimation.none()` to disable content, decoration and error-layout animation |
| `hapticFeedbackType` | `hapticFeedback` |
| `showCursor: false` | `cursor: const PinCursor.hidden()` |
| `showCursor: true`, `isCursorAnimationEnabled: false` | `cursor: const PinCursor.static()` |
| `cursor: widget` | `cursor: PinCursor.blinking(child: widget)` (or `static`) |
| `enabled: false` | `inputMode: PinInputMode.disabled` |
| `readOnly: true` | `inputMode: PinInputMode.readOnly` |
| `useNativeKeyboard: false` | `inputMode: PinInputMode.customKeyboard` |
| `obscureText`, `obscuringCharacter`, `obscuringWidget` | `obscuring: PinObscuring(character: '*')` or `PinObscuring.widget(widget)`; `null` for none |
| `toolbarEnabled: false` | `enableInteractiveSelection: false`, or `contextMenuBuilder: null` |
| `mainAxisAlignment`, `crossAxisAlignment`, `separatorBuilder` | `layout: PinLayout(…)`; `separatorBuilder` now takes `(context, index)`, and `spacing` sets a plain gap |
| `errorBuilder: (message, pin)` | `errorBuilder: (context, message, pin)` |
| `keyboardType`, `textCapitalization`, `textInputAction`, `keyboardAppearance`, `enableSuggestions`, `autofillHints` | `keyboard: PinKeyboard(…)`; `keyboardType` is now `type`, `keyboardAppearance` is now `appearance` |
| `Pinput.builder(builder:)` | `Pinput(itemBuilder:)` |
| `PinItemStateType.submitted`, `.following`, `.initial` | `.filled`, `.empty`, and `PinThemes(base:)` |
| `controller.length`, `.append(…)`, `.delete()` | `controller.pinLength`, `.appendPin(…)`, `.deleteLastPin()` |
| `PinTheme.apply` | `base.merge(other)`; the receiver is now the base |
| `PinTheme.copyDecorationWith`, `copyBorderWith` | `PinTheme(decoration: decoration.copyWith(…))` |
| `onClipboardFound`, `onAppPrivateCommand`, `enableIMEPersonalizedLearning` | Removed |
| `smsRetriever`, `AndroidSmsAutofillMethod` | Removed, see [SMS autofill](#android) |
| `validator`, `pinputAutovalidateMode`, `errorText`, `forceErrorState`, `showErrorWhenFocused` | `PinputFormField`, or `validationState` on `Pinput`, see [Validation](#validation) |

</details>

<details>
<summary><b>Behavior changes</b></summary>

- **Whitespace and dashes are removed** from typed and pasted text with the number keyboard. Pass `inputFormatters: const []` to keep them.
- **`length` defaults to 6**, not 4. Pass `length: 4` to keep four pins.
- **Pins are editable.** Tapping a filled pin moves the cursor to it, and typing clears the pins after it. Use `editMode: PinEditMode.none` for the old behavior.
- **Themes are merged.** What a state theme leaves out comes from `base`. Themes derived with `copyWith` keep working.
- **The built-in look marks states.** Without a `theme`, focused, disabled and error pins look different. Use `PinThemes.all` to keep one look.
- **Validation is app-owned.** `Pinput` no longer runs validators. `PinputFormField` validates on completion, as before. Use `PinputFormField` in a `Form`, or `validationState`, see [Validation](#validation) and [Form integration](#form-integration).
- **SMS autofill on Android is app-owned.** Listen for the code in your `State` and call `controller.setText`, see [SMS autofill](#android). iOS autofill is unchanged.
- **Over-long programmatic text is cut** to `length`, like typed text, and `onCompleted` fires.
- **Screen readers** get the value once, from the input, instead of each pin.
- **Reduced motion** is respected: animations take no time and the cursor doesn't blink when `MediaQuery.disableAnimations` is set.
- **`disabled` never takes focus**, and `customKeyboard` is focusable but ignores pointer input.
- **With `itemBuilder`,** `theme` is not allowed and `cursor` is not used, and `obscuring` only enables native masking, so the builder masks visible content itself.
- The default error message is announced as a live region. Add your own `Semantics(liveRegion: true)` to a custom `errorBuilder` if needed.

</details>

## Contributing

PRs are welcome. The [example app](example/lib) has multiple templates to choose from.

---

<div align="center">

Made by [Tornike](https://www.linkedin.com/in/thornike/) · [MIT License](LICENSE)

If this package helps you, a ⭐ on GitHub means a lot.

</div>
