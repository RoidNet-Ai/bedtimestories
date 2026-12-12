import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// Asks a simple sum before any link leaves the app. Google Play's Families
/// policy and Apple's kids rules both expect a gate in front of external
/// links in a child-directed app, so every external action goes through here.
Future<bool> parentalGate(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => const _GateDialog(),
  );
  return ok ?? false;
}

class _GateDialog extends StatefulWidget {
  const _GateDialog();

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

  void _check() {
    final answer = int.tryParse(_controller.text.trim());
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
          Text(context.tr('gateBody')),
          const SizedBox(height: 16),
          Text(context.tr('gatePrompt', {'a': '$_a', 'b': '$_b'}),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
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
            child: Text(context.tr('cancel'))),
        FilledButton(
            onPressed: _check, child: Text(context.tr('gateContinue'))),
      ],
    );
  }
}
