import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'admin_repository.dart';

/// Runs an admin action, shows its error (or [done]) in a snackbar and
/// returns whether it succeeded.
Future<bool> runAction(BuildContext context, Future<void> Function() action, {String? done}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(
      content: Text(e is AdminException ? e.message : 'Не получилось: $e'),
      backgroundColor: AppColors.warmText,
    ));
    return false;
  }
}

Future<bool> confirm(BuildContext context, String title, String text, {String action = 'Удалить'}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: appText(18, weight: FontWeight.w700)),
      content: Text(text, style: appText(14)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.warmText),
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

class FieldSpec {
  const FieldSpec(this.key, this.label, {this.initial = '', this.required = false, this.hint, this.number = false});

  final String key;
  final String label;
  final String initial;
  final bool required;
  final String? hint;
  final bool number;
}

/// A dialog with text fields; returns the values by key, or null if cancelled.
Future<Map<String, String>?> showFormDialog(
  BuildContext context, {
  required String title,
  required List<FieldSpec> fields,
  String submit = 'Сохранить',
}) {
  return showDialog<Map<String, String>>(
    context: context,
    builder: (_) => _FormDialog(title: title, fields: fields, submit: submit),
  );
}

class _FormDialog extends StatefulWidget {
  const _FormDialog({required this.title, required this.fields, required this.submit});

  final String title;
  final List<FieldSpec> fields;
  final String submit;

  @override
  State<_FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<_FormDialog> {
  late final _controllers = {
    for (final f in widget.fields) f.key: TextEditingController(text: f.initial),
  };
  String? _error;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    for (final f in widget.fields) {
      final v = _controllers[f.key]!.text.trim();
      if (f.required && v.isEmpty) {
        setState(() => _error = 'Заполните поле «${f.label}»');
        return;
      }
      if (f.number && v.isNotEmpty && int.tryParse(v) == null) {
        setState(() => _error = '«${f.label}» — нужно число');
        return;
      }
    }
    Navigator.pop(context, {for (final e in _controllers.entries) e.key: e.value.text.trim()});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title, style: appText(18, weight: FontWeight.w700)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in widget.fields) ...[
                TextField(
                  controller: _controllers[f.key],
                  autofocus: f == widget.fields.first,
                  keyboardType: f.number ? TextInputType.number : null,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: f.required ? '${f.label} *' : f.label,
                    hintText: f.hint,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (_error != null) Text(_error!, style: appText(13, color: AppColors.warmText)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        FilledButton(onPressed: _submit, child: Text(widget.submit)),
      ],
    );
  }
}

/// Loads [load] and rebuilds with [builder]; `reload` fetches again.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, VoidCallback reload) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();

  void _reload() {
    final next = widget.load();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasData) return widget.builder(context, snap.data as T, _reload);
        if (snap.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Не удалось загрузить: ${snap.error}', style: appText(14)),
                const SizedBox(height: 12),
                FilledButton(onPressed: _reload, child: const Text('Повторить')),
              ],
            ),
          );
        }
        return const Center(child: CircularProgressIndicator());
      },
    );
  }
}

String lastActivityLabel(DateTime? at, DateTime now) {
  if (at == null) return 'ещё не занимался';
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(at.year, at.month, at.day))
      .inDays;
  return switch (days) {
    <= 0 => 'сегодня',
    1 => 'вчера',
    _ => '$days дн. назад',
  };
}
