import 'package:flutter/material.dart';
import '../app_config.dart';
import '../core/api_client.dart';
import '../core/l10n.dart';

void showMessage(BuildContext context, String text) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> confirm(BuildContext context, {required String title, required String body, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(title: Text(title), content: Text(body), actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t('Vazgeç'))),
        TextButton(onPressed: () => Navigator.pop(c, true), style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.error), child: Text(action)),
      ]),
    ) ?? false;

/// Is surerken kilitlenen dugme.
class ActionButton extends StatefulWidget {
  const ActionButton(this.label, {super.key, required this.onPressed, this.icon, this.outlined = false});
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final bool outlined;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;
  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final child = _busy
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 10)],
            Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
          ]);
    return widget.outlined ? OutlinedButton(onPressed: onPressed, child: child) : FilledButton(onPressed: onPressed, child: child);
  }
}

class AppField extends StatefulWidget {
  const AppField(this.controller, this.label, {super.key, this.password = false, this.keyboard, this.validator, this.lines = 1, this.maxLength, this.autofill, this.error, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final bool password;
  final TextInputType? keyboard;
  final String? Function(String)? validator;
  final int lines;
  final int? maxLength;
  final String? autofill;
  final String? error;
  final VoidCallback? onSubmitted;
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late bool _hidden = widget.password;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hidden,
        keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.keyboard,
        maxLines: widget.lines,
        maxLength: widget.maxLength,
        autocorrect: !widget.password && widget.keyboard != TextInputType.emailAddress,
        enableSuggestions: !widget.password,
        autofillHints: widget.autofill == null ? null : [widget.autofill!],
        textInputAction: widget.onSubmitted == null ? null : TextInputAction.done,
        onFieldSubmitted: (_) => widget.onSubmitted?.call(),
        validator: (v) => widget.validator?.call(v ?? ''),
        decoration: InputDecoration(
          labelText: widget.label, counterText: '', errorText: widget.error, alignLabelWithHint: widget.lines > 1,
          suffixIcon: widget.password
              ? IconButton(tooltip: _hidden ? t('Şifreyi göster') : t('Şifreyi gizle'), icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => _hidden = !_hidden))
              : null,
        ),
      );
}

abstract final class Check {
  static String? required(String v) => v.trim().isEmpty ? t('Bu alan gerekli.') : null;
  static String? email(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : t('Geçerli bir e-posta adresi girin.');
  static String? password(String v) {
    if (v.length < 8) return t('Şifre en az 8 karakter olmalı.');
    return RegExp(r'\p{L}', unicode: true).hasMatch(v) && RegExp(r'\d').hasMatch(v) ? null : t('Şifre en az bir harf ve bir rakam içermeli.');
  }
}

/// Bos, hata ve yukleniyor durumlarinin ortak gorunumu.
class StateView extends StatelessWidget {
  const StateView({super.key, required this.icon, required this.text, this.action, this.onAction});
  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
            if (action != null) ...[const SizedBox(height: 20), OutlinedButton(onPressed: onAction, child: Text(action!))],
          ]),
        ),
      );
}

class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(BuildContext, T, VoidCallback reload) builder;
  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();
  void _reload() => setState(() => _future = widget.load());
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, s) {
          if (s.hasError) return StateView(icon: Icons.cloud_off_outlined, text: '${s.error}', action: t('Tekrar dene'), onAction: _reload);
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          return widget.builder(context, s.data as T, _reload);
        },
      );
}

/// Formlar genis ekranda okunur genislikte kalir.
class FormPage extends StatelessWidget {
  const FormPage({super.key, this.title, required this.children, this.formKey});
  final String? title;
  final List<Widget> children;
  final GlobalKey<FormState>? formKey;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: title == null ? null : AppBar(title: Text(title!)),
        body: SafeArea(
          child: Align(
            alignment: title == null ? Alignment.center : Alignment.topCenter,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AutofillGroup(
                  child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final child in children) Padding(padding: const EdgeInsets.only(bottom: 16), child: child),
                  ])),
                ),
              ),
            ),
          ),
        ),
      );
}

class NetImage extends StatelessWidget {
  const NetImage(this.value, {super.key, this.size, this.icon = Icons.image_outlined});
  final Object? value;
  final double? size;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final url = ApiClient.fileUrl(value);
    final placeholder = Container(width: size, height: size, color: Theme.of(context).colorScheme.surfaceContainerHigh, alignment: Alignment.center, child: Icon(icon, color: Theme.of(context).colorScheme.outline));
    final image = url == null ? placeholder : Image.network(url, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder);
    return size == null ? image : ClipRRect(borderRadius: BorderRadius.circular(AppConfig.radius * .7), child: image);
  }
}
