import 'package:flutter/services.dart';

final class MoneyAmountInputFormatter extends TextInputFormatter {
  const MoneyAmountInputFormatter();

  static const List<TextInputFormatter> formatters = [MoneyAmountInputFormatter()];

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final out = coerce(newValue.text);
    if (out == newValue.text) return newValue;
    final delta = out.length - newValue.text.length;
    final caret = (newValue.selection.baseOffset + delta).clamp(0, out.length);
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: caret.toInt()),
      composing: TextRange.empty,
    );
  }

  static String coerce(String raw) {
    final noComma = raw.replaceAll(',', '');
    final sb = StringBuffer();
    var dotSeen = false;
    for (var i = 0; i < noComma.length; i++) {
      final code = noComma.codeUnitAt(i);
      if (code == 0x2E) {
        if (dotSeen) continue;
        dotSeen = true;
        sb.write('.');
      } else if (code >= 0x30 && code <= 0x39) {
        sb.writeCharCode(code);
      }
    }
    return sb.toString();
  }
}
