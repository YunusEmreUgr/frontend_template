import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../modules.dart';
import '../../widgets/common.dart';
import 'module_list_screen.dart';
import 'record_tile.dart';

/// Kullanicinin sectigi gorseli kucultup yukler; vazgecerse null doner.
Future<String?> pickAndUpload(ApiClient api) async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
  return file == null ? null : api.upload(await file.readAsBytes());
}

class ModuleFormScreen extends StatefulWidget {
  const ModuleFormScreen({super.key, required this.module, this.record});
  final ModuleSpec module;
  final Map<String, dynamic>? record;
  @override
  State<ModuleFormScreen> createState() => _ModuleFormScreenState();
}

class _ModuleFormScreenState extends State<ModuleFormScreen> {
  static const _textTypes = {FieldType.text, FieldType.multiline, FieldType.number, FieldType.money, FieldType.url};
  final _form = GlobalKey<FormState>();
  final _texts = <String, TextEditingController>{};
  final _values = <String, Object?>{};
  final _relations = <String, Map<Object?, String>>{};
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    for (final f in widget.module.fields) {
      final value = widget.record == null ? f.initial : widget.record![f.name];
      if (_textTypes.contains(f.type)) {
        _texts[f.name] = TextEditingController(text: value == null ? '' : '$value');
      } else {
        _values[f.name] = value ?? (f.type == FieldType.toggle ? false : null);
      }
      if (f.type == FieldType.relation) {
        loadRelation(context.read<Session>().api, f.to!).then((r) { if (mounted) setState(() => _relations[f.name] = r); }, onError: (_) {});
      }
    }
  }

  @override
  void dispose() {
    for (final c in _texts.values) {
      c.dispose();
    }
    super.dispose();
  }

  num? _number(String v) => num.tryParse(v.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    setState(() => _errors = {});
    if (!_form.currentState!.validate()) return;
    final missing = widget.module.fields.where((f) => f.required && _values.containsKey(f.name) && _values[f.name] == null);
    if (missing.isNotEmpty) {
      setState(() => _errors = {for (final f in missing) f.name: t('Bu alan gerekli.')});
      return;
    }
    final body = {
      ..._values,
      for (final f in widget.module.fields.where((f) => _texts.containsKey(f.name)))
        f.name: _texts[f.name]!.text.trim().isEmpty ? null : f.type == FieldType.number || f.type == FieldType.money ? _number(_texts[f.name]!.text) : _texts[f.name]!.text.trim(),
    };
    final api = context.read<Session>().api;
    try {
      widget.record == null ? await api.post('/${widget.module.key}', body) : await api.put('/${widget.module.key}/${widget.record!['id']}', body);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (e.fields.isEmpty) rethrow;
      if (mounted) setState(() => _errors = e.fields);
    }
  }

  String? _validate(FieldSpec f, String v) {
    if (v.trim().isEmpty) return f.required ? t('Bu alan gerekli.') : null;
    if (f.type != FieldType.number && f.type != FieldType.money) return null;
    final n = _number(v);
    if (n == null || (f.type == FieldType.number && n is! int)) return t('Geçerli bir sayı girin.');
    return f.min != null && n < f.min! ? '${t('En az')} ${f.min}' : null;
  }

  Widget _input(FieldSpec f) {
    final label = f.required ? t(f.label) : '${t(f.label)} (${t('isteğe bağlı')})';
    final error = _errors[f.name];
    void set(Object? v) => setState(() => _values[f.name] = v);
    switch (f.type) {
      case FieldType.toggle:
        return SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(t(f.label)), value: _values[f.name] == true, onChanged: set);
      case FieldType.date:
        final value = _values[f.name];
        return InkWell(
          onTap: () async {
            final picked = await showDatePicker(context: context, firstDate: DateTime(1900), lastDate: DateTime(2100), initialDate: value == null ? DateTime.now() : DateTime.parse('$value'));
            if (picked != null) set('${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
          },
          child: InputDecorator(
            isEmpty: value == null,
            decoration: InputDecoration(labelText: label, errorText: error, suffixIcon: value == null ? const Icon(Icons.calendar_today_outlined) : IconButton(tooltip: t('Temizle'), icon: const Icon(Icons.clear), onPressed: () => set(null))),
            child: value == null ? null : Text(displayValue(f, value)),
          ),
        );
      case FieldType.select:
      case FieldType.relation:
        final options = f.type == FieldType.select ? Map<Object?, String>.from(f.options) : _relations[f.name] ?? const {};
        return DropdownButtonFormField<Object?>(
          key: ValueKey('${f.name}-${options.length}'),
          isExpanded: true,
          initialValue: options.containsKey(_values[f.name]) ? _values[f.name] : null,
          decoration: InputDecoration(labelText: label, errorText: error),
          items: [for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(t(o.value)))],
          onChanged: set,
        );
      case FieldType.image:
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label),
          const SizedBox(height: 8),
          if (_values[f.name] != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: NetImage(_values[f.name], size: 140)),
          ActionButton(t('Görsel seç'), icon: Icons.add_photo_alternate_outlined, outlined: true, onPressed: () async {
            final url = await pickAndUpload(context.read<Session>().api);
            if (url != null && mounted) set(url);
          }),
        ]);
      default:
        return AppField(_texts[f.name]!, label,
            lines: f.type == FieldType.multiline ? 5 : 1, maxLength: f.max, error: error, validator: (v) => _validate(f, v),
            keyboard: f.type == FieldType.number || f.type == FieldType.money ? const TextInputType.numberWithOptions(decimal: true) : f.type == FieldType.url ? TextInputType.url : null);
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: '${t(widget.module.singular)} ${widget.record == null ? t('ekle') : t('düzenle')}',
        formKey: _form,
        children: [for (final f in widget.module.fields) _input(f), ActionButton(t('Kaydet'), onPressed: _save)],
      );
}
