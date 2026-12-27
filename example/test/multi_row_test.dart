import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pinput/pinput.dart';
import 'package:pinput_example/demo/pinput_templates/multi_row.dart';

void main() {
  testWidgets('A pasted gift card code fills the pins without its dashes', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? {'text': 'ABCD-EFGH-IJKL-MNOP'}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MultiRow())),
    );
    await tester.tap(find.byType(Pinput));
    await tester.pump();

    final editable = tester.state<EditableTextState>(find.byType(EditableText));
    await editable.pasteText(SelectionChangedCause.toolbar);
    await tester.pump();

    expect(editable.textEditingValue.text, 'ABCDEFGHIJKLMNOP');
  });
}
