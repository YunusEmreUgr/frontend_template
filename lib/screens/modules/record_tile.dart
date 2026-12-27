import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../app_config.dart';
import '../../core/l10n.dart';
import '../../modules.dart';
import '../../widgets/common.dart';

String formatDateTime(Object? v) => v == null ? '-' : DateFormat('dd.MM.yyyy HH:mm').format(DateTime.parse('$v').toLocal());

/// Alan degerini ekranda gorunecek metne cevirir.
String displayValue(FieldSpec field, Object? value, [Map<Object?, String> relations = const {}]) {
  if (value == null || value == '') return '-';
  return switch (field.type) {
    FieldType.money => '${NumberFormat('#,##0.00', isEnglish ? 'en' : 'tr').format(value)} ${AppConfig.currency}',
    FieldType.number => NumberFormat.decimalPattern(isEnglish ? 'en' : 'tr').format(value),
    FieldType.toggle => value == true ? t('Evet') : t('Hayır'),
    FieldType.date => DateFormat('dd.MM.yyyy').format(DateTime.parse('$value')),
    FieldType.select => t(field.options[value] ?? '$value'),
    FieldType.relation => relations[value] ?? '#$value',
    _ => '$value',
  };
}

class RecordTile extends StatelessWidget {
  const RecordTile({super.key, required this.module, required this.record, required this.onTap, this.relations = const {}, this.style = ListStyle.list});
  final ModuleSpec module;
  final Map<String, dynamic> record;
  final VoidCallback onTap;
  final Map<Object?, String> relations;
  final ListStyle style;

  String? _text(String? name) {
    final field = module.field(name);
    if (field == null || record[name] == null) return null;
    if (field.type == FieldType.relation && relations[record[name]] == null) return null;
    return displayValue(field, record[name], relations);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = '${record[module.titleField]}';
    final subtitle = _text(module.subtitleField), trailing = _text(module.trailingField);
    final done = record['done'] == true;
    if (style == ListStyle.list) {
      return ListTile(
        onTap: onTap,
        leading: module.imageField != null ? NetImage(record[module.imageField], size: 48, icon: module.icon) : Icon(done ? Icons.check_circle : module.icon, color: done ? theme.colorScheme.primary : null),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: done ? const TextStyle(decoration: TextDecoration.lineThrough) : null),
        subtitle: subtitle == null ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: trailing == null ? null : Text(trailing, style: theme.textTheme.labelLarge),
      );
    }
    final image = NetImage(record[module.imageField], icon: module.icon);
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          style == ListStyle.grid ? Expanded(child: image) : AspectRatio(aspectRatio: 16 / 9, child: image),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
              if (subtitle != null) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              if (trailing != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(trailing, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary))),
            ]),
          ),
        ]),
      ),
    );
  }
}
