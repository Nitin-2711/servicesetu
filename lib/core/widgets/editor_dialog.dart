import 'package:flutter/material.dart';

class EditorField {
  const EditorField(
    this.label, {
    this.initial = '',
    this.numeric = false,
    this.obscure = false,
  });
  final String label, initial;
  final bool numeric;
  final bool obscure;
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
  late final hidden = widget.fields.map((f) => f.obscure).toList();
  bool submitting = false;
  String? error;

  @override
  void dispose() {
    for (final c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (submitting) return;
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      widget.onSave(controllers.map((c) => c.text.trim()).toList());
      Navigator.pop(context);
    } catch (e) {
      setState(() {
        submitting = false;
        error = e is StateError
            ? e.message.toString()
            : 'Please check the entered values.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TextField(
                  controller: controllers[i],
                  autofocus: i == 0,
                  enabled: !submitting,
                  obscureText: hidden[i],
                  textInputAction: i == widget.fields.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  onSubmitted: i == widget.fields.length - 1
                      ? (_) => _submit()
                      : null,
                  keyboardType: widget.fields[i].numeric
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text,
                  decoration: InputDecoration(
                    labelText: widget.fields[i].label,
                    suffixIcon: widget.fields[i].obscure
                        ? IconButton(
                            tooltip: hidden[i] ? 'Show value' : 'Hide value',
                            onPressed: () =>
                                setState(() => hidden[i] = !hidden[i]),
                            icon: Icon(
                              hidden[i]
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            if (error != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error
                      .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 16,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: submitting ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: submitting ? null : _submit,
        child: Text(widget.button),
      ),
    ],
  );
}
