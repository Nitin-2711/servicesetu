import 'package:flutter/material.dart';

class EditorField {
  const EditorField(this.label, {this.initial = '', this.numeric = false});
  final String label, initial;
  final bool numeric;
}

Future<void> editRecord(
  BuildContext context, {
  required String title,
  required List<EditorField> fields,
  required void Function(List<String>) onSave,
  String button = 'Save changes',
}) => showDialog<void>(
  context: context,
  builder: (_) => _EditorDialog(
    title: title,
    fields: fields,
    onSave: onSave,
    button: button,
  ),
);

class _EditorDialog extends StatefulWidget {
  const _EditorDialog({
    required this.title,
    required this.fields,
    required this.onSave,
    required this.button,
  });
  final String title, button;
  final List<EditorField> fields;
  final void Function(List<String>) onSave;
  @override
  State<_EditorDialog> createState() => _EditorDialogState();
}

class _EditorDialogState extends State<_EditorDialog> {
  late final controllers = widget.fields
      .map((f) => TextEditingController(text: f.initial))
      .toList();
  String? error;
  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextField(
                  controller: controllers[i],
                  autofocus: i == 0,
                  keyboardType: widget.fields[i].numeric
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text,
                  decoration: InputDecoration(
                    labelText: widget.fields[i].label,
                  ),
                ),
              ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          try {
            widget.onSave(controllers.map((c) => c.text.trim()).toList());
            Navigator.pop(context);
          } catch (e) {
            setState(
              () => error = e is StateError
                  ? e.message.toString()
                  : 'Please check the entered values.',
            );
          }
        },
        child: Text(widget.button),
      ),
    ],
  );
}
