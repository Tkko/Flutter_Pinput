import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pinput/pinput.dart';

/// A long code, such as a gift card, split into rows.
class MultiRow extends StatefulWidget {
  const MultiRow({super.key});

  @override
  _MultiRowState createState() => _MultiRowState();

  @override
  String toStringShort() => 'Multi Row';
}

class _MultiRowState extends State<MultiRow> {
  final controller = TextEditingController();
  final focusNode = FocusNode();

  @override
  void dispose() {
    controller.dispose();
    focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: const Color.fromRGBO(243, 246, 249, 1),
      borderRadius: BorderRadius.circular(12),
    );

    return Pinput(
      length: 16,
      controller: controller,
      focusNode: focusNode,
      keyboard: const PinKeyboard(
        type: TextInputType.text,
        textCapitalization: TextCapitalization.characters,
        autofillHints: null,
      ),
      // Removes the dashes of a pasted code, such as ABCD-EFGH-IJKL-MNOP.
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
      ],
      layout: const PinLayout(pinsPerRow: 4, rowSpacing: 12),
      theme: PinThemes(
        base: PinTheme(
          width: 56,
          height: 56,
          textStyle: GoogleFonts.poppins(
            fontSize: 20,
            color: const Color.fromRGBO(30, 60, 87, 1),
          ),
          decoration: decoration,
        ),
        focused: PinTheme(
          decoration: decoration.copyWith(
            border: Border.all(color: const Color.fromRGBO(23, 171, 144, 1)),
          ),
        ),
      ),
    );
  }
}
