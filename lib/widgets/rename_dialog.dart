import 'package:flutter/material.dart';
import '../core/constants.dart';

/// Asks for a favourite's name. Returns the text (empty restores the stop
/// name), or null when cancelled.
Future<String?> showRenameDialog(
  BuildContext context, {
  required String current,
  required String stopName,
}) => showDialog<String>(
  context: context,
  builder: (_) => RenameDialog(current: current, stopName: stopName),
);

class RenameDialog extends StatefulWidget {
  final String current;
  final String stopName;

  const RenameDialog({
    super.key,
    required this.current,
    required this.stopName,
  });

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<RenameDialog> {
  // Owned by the dialog so it lives until the closing animation ends.
  late final TextEditingController _controller = TextEditingController(
    text: widget.current,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: kCustomNameMaxLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: widget.stopName,
          helperText: 'Leave empty to use the stop name.',
        ),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
