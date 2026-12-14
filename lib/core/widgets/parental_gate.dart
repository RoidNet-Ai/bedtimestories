import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// Asks a simple sum before any link leaves the app. Google Play's Families
/// policy and Apple's kids rules both expect a gate in front of external
/// links in a child-directed app, so every external action goes through here.
/// [bodyKey] is the sentence under the title: the link wording by default,
/// and the purchase wording where the gate stands in front of the store.
Future<bool> parentalGate(
  BuildContext context, {
  String bodyKey = 'gateBody',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => _GateDialog(bodyKey: bodyKey),
  );
  return ok ?? false;
}

class _GateDialog extends StatefulWidget {
  const _GateDialog({this.bodyKey = 'gateBody'});
  final String bodyKey;

  @override
  State<_GateDialog> createState() => _GateDialogState();
}

class _GateDialogState extends State<_GateDialog> {
  late final int _a;
  late final int _b;
  final _controller = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    final r = Random();
    _a = 6 + r.nextInt(7);
    _b = 4 + r.nextInt(8);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The prompt is written in the app's own numerals (٩ + ٧), so a keyboard
  /// that types Arabic-Indic digits has to be understood too. Without this the
  /// gate rejects a correct answer typed the way the app asks the question.
  static int? _parse(String text) {
    final buffer = StringBuffer();
    for (final char in text.trim().characters) {
      final code = char.codeUnitAt(0);
      if (code >= 0x30 && code <= 0x39) {
        buffer.write(char);
      } else if (code >= 0x660 && code <= 0x669) {
        buffer.writeCharCode(0x30 + code - 0x660);
      } else if (code >= 0x6F0 && code <= 0x6F9) {
        buffer.writeCharCode(0x30 + code - 0x6F0);
      }
    }
    return int.tryParse(buffer.toString());
  }

  void _check() {
    final answer = _parse(_controller.text);
    if (answer == _a + _b) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _error = context.tr('gateWrong'));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('gateTitle')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr(widget.bodyKey)),
          const SizedBox(height: 16),
          Text(
            context.tr('gatePrompt', {'a': '$_a', 'b': '$_b'}),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: context.tr('gateHint'),
              errorText: _error,
            ),
            onSubmitted: (_) => _check(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: _check,
          child: Text(context.tr('gateContinue')),
        ),
      ],
    );
  }
}
